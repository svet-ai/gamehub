-- Integration test for RLS and RPCs on plain PostgreSQL (with supabase_stub.sql).
-- Run: psql -v ON_ERROR_STOP=1 -f supabase/tests/supabase_stub.sql -f supabase/migrations/*.sql -f supabase/seed.sql -f supabase/tests/rls_test.sql
\set QUIET on
-- Users (in production the admin-users Edge Function creates these).
insert into auth.users(id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'admin@users.elanplair.invalid'),
  ('00000000-0000-0000-0000-00000000000b', 'student1@users.elanplair.invalid'),
  ('00000000-0000-0000-0000-00000000000c', 'student2@users.elanplair.invalid');
insert into public.profiles(id, username, role, must_change_password) values
  ('00000000-0000-0000-0000-00000000000a', 'Admin_One', 'admin', true),
  ('00000000-0000-0000-0000-00000000000b', 'student1', 'student', false),
  ('00000000-0000-0000-0000-00000000000c', 'student2', 'student', false);

create or replace function pg_temp.expect(ok boolean, label text) returns void language plpgsql as $$
begin
  if not ok then raise exception 'TEST FAILED: %', label; end if;
  raise notice 'ok - %', label;
end $$;

-- ---------- anonymous ----------
set role anon;
do $$ begin
  perform 1 from public.questions limit 1;
  raise exception 'TEST FAILED: anon could read questions';
exception when insufficient_privilege then raise notice 'ok - anon cannot read questions';
end $$;
reset role;

-- ---------- admin with temporary password has NO admin power ----------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select pg_temp.expect(not public.is_admin(), 'admin with must_change_password is not admin yet');
do $$ begin
  perform public.admin_overview();
  raise exception 'TEST FAILED: admin_overview allowed before password change';
exception when insufficient_privilege then raise notice 'ok - admin RPC blocked until password change';
end $$;
reset role;
update public.profiles set must_change_password = false where username = 'Admin_One';

-- ---------- student ----------
select count(*) as bank_size from public.questions \gset
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select pg_temp.expect((select count(*) from public.questions) = :bank_size, 'student reads the question bank');
select pg_temp.expect((select count(*) from public.profiles) = 1, 'student sees only own profile');
do $$ begin
  update public.profiles set role = 'admin' where id = auth.uid();
  if exists (select 1 from public.profiles where id = auth.uid() and role = 'admin') then
    raise exception 'TEST FAILED: student escalated to admin';
  end if;
  raise notice 'ok - student cannot change own role';
exception when insufficient_privilege then raise notice 'ok - student cannot change own role';
end $$;
do $$ begin
  insert into public.questions(subject_id, lang, text, options, correct, explanation, content_hash)
  values ('physics', 'en', 'Hacked question?', '["a","b"]', '{0}', 'nope nope nope', '');
  raise exception 'TEST FAILED: student inserted a question';
exception when insufficient_privilege then raise notice 'ok - student cannot write questions';
end $$;
do $$ begin
  perform public.admin_bank_progress();
  raise exception 'TEST FAILED: student read bank progress';
exception when insufficient_privilege then raise notice 'ok - bank progress is admin only';
end $$;
do $$ begin
  perform public.admin_list_users();
  raise exception 'TEST FAILED: student called admin RPC';
exception when insufficient_privilege then raise notice 'ok - student cannot call admin RPCs';
end $$;
do $$ begin
  insert into public.admin_audit_log(action) values ('forged');
  raise exception 'TEST FAILED: student wrote audit log';
exception when insufficient_privilege then raise notice 'ok - student cannot write audit log';
end $$;

select public.session_start('Pixel 8', 'android', '1.0.0') as sid \gset
select pg_temp.expect((public.session_heartbeat(:'sid'::uuid) ->> 'status') = 'active', 'heartbeat reports active');

-- Submit a simulation: one right single answer, one wrong, one multi with one error.
with q as (
  select (select id from public.questions where subject_id = 'physics' and lang = 'en' and kind = 'single' order by id limit 1) a,
         (select id from public.questions where subject_id = 'physics' and lang = 'en' and kind = 'single' order by id offset 1 limit 1) b,
         (select id from public.questions where subject_id = 'physics' and lang = 'en' and kind = 'multiple' order by id limit 1) m
)
select public.submit_attempt(jsonb_build_object(
  'id', '11111111-1111-1111-1111-111111111111', 'mode', 'simulation', 'lang', 'en',
  'subject_ids', jsonb_build_array('physics'),
  'started_at', now() - interval '10 minutes', 'finished_at', now(), 'duration_seconds', 600,
  'answers', jsonb_build_array(
     jsonb_build_object('question_id', q.a, 'selected', (select to_jsonb(correct) from public.questions where id = q.a)),
     jsonb_build_object('question_id', q.b, 'selected', jsonb_build_array(((select correct[1] from public.questions where id = q.b) + 1) % 4)),
     jsonb_build_object('question_id', q.m, 'selected', jsonb_build_array((select correct[1] from public.questions where id = q.m)))
  ))) ->> 'score' as score from q \gset
select pg_temp.expect(:score = 2, 'server-side scoring: 1 + 0 + (2 - 1 missed) = 2');
select pg_temp.expect((select count(*) from public.mistakes where user_id = auth.uid()) = 2, 'mistakes notebook filled');
select pg_temp.expect((public.my_stats() ->> 'tests')::int = 1, 'my_stats counts attempt');
select pg_temp.expect((select count(*) from public.get_leaderboard(10)) = 1, 'leaderboard lists student');
-- Question rotation history
select pg_temp.expect((select count(*) from public.question_history where user_id = auth.uid()) = 3,
  'answered questions recorded in history (server side)');
select pg_temp.expect(public.record_question_views(jsonb_build_array(
  jsonb_build_object('question_id', (select id from public.questions where subject_id = 'chemistry' and lang = 'ru' order by id limit 1)),
  jsonb_build_object('question_id', (select e.id from public.questions e where e.lang = 'en' and e.translation_group =
                       (select translation_group from public.questions where subject_id = 'chemistry' and lang = 'ru' order by id limit 1)),
                     'seen_at', now() + interval '3 days'))) = 2, 'record_question_views accepts viewed questions');
select pg_temp.expect((select count(*) from public.question_history where user_id = auth.uid() and subject_id = 'chemistry') = 1,
  'same question in two languages counts once (translation group)');
select pg_temp.expect((select max(last_seen_at) <= now() from public.question_history where user_id = auth.uid()),
  'future view times are clamped');
do $$ begin
  insert into public.question_history(user_id, question_key, subject_id) values (auth.uid(), gen_random_uuid(), 'physics');
  raise exception 'TEST FAILED: student wrote history directly';
exception when insufficient_privilege then raise notice 'ok - history is written only through the server';
end $$;
select public.session_end(:'sid'::uuid, 'logout');
reset role;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select pg_temp.expect((select count(*) from public.question_history) = 0, 'students cannot read other students history');
reset role;

-- ---------- blocked student loses access ----------
update public.profiles set status = 'blocked' where username = 'student2';
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select pg_temp.expect((select count(*) from public.questions) = 0, 'blocked user reads nothing');
do $$ begin
  perform public.session_start('x', 'ios', '1');
  raise exception 'TEST FAILED: blocked user started a session';
exception when insufficient_privilege then raise notice 'ok - blocked user cannot start session';
end $$;
reset role;

-- ---------- admin ----------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select pg_temp.expect(public.is_admin(), 'admin is admin after password change');
select pg_temp.expect((public.admin_overview() ->> 'total_accounts')::int = 3, 'overview counts accounts');
select pg_temp.expect((public.admin_overview() ->> 'blocked_accounts')::int = 1, 'overview counts blocked');
select pg_temp.expect((select count(*) from public.admin_list_users('stud')) = 2, 'user search');
select pg_temp.expect((public.admin_user_detail('00000000-0000-0000-0000-00000000000b') -> 'learning' ->> 'tests')::int = 1, 'user detail analytics');
select pg_temp.expect((select count(*) from public.admin_auth_events('student1')) = 2, 'login + logout history');

-- Import: one valid, one duplicate of the seed, one invalid, one duplicate inside the file.
select public.admin_validate_questions(jsonb_build_array(
  jsonb_build_object('subject_id','physics','lang','en','difficulty','easy','kind','single','text','Which planet is known as the Red Planet?','options',jsonb_build_array('Mars','Venus','Jupiter','Mercury'),'correct',jsonb_build_array(0),'explanation','Iron oxide dust gives Mars its red colour.')
)) ->> 'inserted' as dry \gset
select pg_temp.expect(:dry = 1 and (select count(*) from public.questions where text like 'Which planet%') = 0, 'dry run validates without inserting');

select public.admin_import_questions(jsonb_build_array(
  jsonb_build_object('subject_id','physics','lang','en','difficulty','easy','kind','single','text','Which planet is known as the Red Planet?','options',jsonb_build_array('Mars','Venus','Jupiter','Mercury'),'correct',jsonb_build_array(0),'explanation','Iron oxide dust gives Mars its red colour.'),
  (select jsonb_build_object('subject_id',subject_id,'lang',lang,'text',text,'options',options,'correct',to_jsonb(correct),'explanation',explanation) from public.questions where subject_id='physics' and lang='en' limit 1),
  jsonb_build_object('subject_id','physics','lang','en','text','Broken?','options',jsonb_build_array('a'),'correct',jsonb_build_array(3),'explanation','x'),
  jsonb_build_object('subject_id','physics','lang','en','difficulty','easy','kind','single','text','which planet is known as the red planet','options',jsonb_build_array('Venus','Mars','Jupiter','Mercury'),'correct',jsonb_build_array(1),'explanation','Same question with options shuffled.')
)) as report \gset
select pg_temp.expect((:'report'::jsonb ->> 'inserted')::int = 1, 'import inserts valid question');
select pg_temp.expect(jsonb_array_length(:'report'::jsonb -> 'duplicates') = 2, 'import detects duplicates (bank + inside file, option order ignored)');
select pg_temp.expect(jsonb_array_length(:'report'::jsonb -> 'invalid') = 1, 'import reports invalid rows');
select pg_temp.expect((select count(*) from public.admin_similar_questions('Which planet is called the Red Planet?', 'physics', 'en')) >= 1, 'similarity search');

select pg_temp.expect((select count(*) from public.admin_bank_progress()) = 16, 'bank progress lists all 16 subjects');
select pg_temp.expect((select unique_questions from public.admin_bank_progress() where subject_id = 'chemistry')
  = (select count(distinct coalesce(translation_group, id)) from public.questions where subject_id = 'chemistry'),
  'bank progress counts unique questions (translation groups)');
select pg_temp.expect((select missing_translation from public.admin_bank_progress() where subject_id = 'physics') = 1,
  'bank progress flags a question missing translations');
update public.questions set difficulty = 'medium' where text = 'Which planet is known as the Red Planet?';
select pg_temp.expect((select count(*) from public.admin_audit(null, 'question_updated')) = 1, 'question edit audited');
select pg_temp.expect((select count(*) from public.admin_audit(null, 'questions_imported')) = 1, 'import audited');
reset role;
\echo ALL TESTS PASSED

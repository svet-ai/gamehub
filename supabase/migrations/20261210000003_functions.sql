-- ELANPLAIR-UP: server-side RPCs (sessions, attempts, statistics, leaderboard, admin analytics, import).

-- ---------------------------------------------------------------------------
-- Session tracking
-- ---------------------------------------------------------------------------
create or replace function public.session_start(p_device text default null, p_platform text default null, p_app_version text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_id uuid;
  v_profile public.profiles;
begin
  select * into v_profile from public.profiles where id = auth.uid();
  if v_profile.id is null or v_profile.status <> 'active' then
    raise exception 'ACCOUNT_INACTIVE' using errcode = '42501';
  end if;

  -- Close sessions that were left open (app killed, device offline).
  update public.app_sessions
     set ended_at = last_heartbeat_at, end_reason = 'superseded'
   where user_id = auth.uid() and ended_at is null;

  insert into public.app_sessions(user_id, device, platform, app_version)
  values (auth.uid(), left(p_device, 200), left(p_platform, 50), left(p_app_version, 30))
  returning id into v_id;

  update public.profiles
     set last_login_at = now(), last_seen_at = now(), login_count = login_count + 1
   where id = auth.uid();

  insert into public.auth_events(user_id, event, session_id, device, platform)
  values (auth.uid(), 'login', v_id, left(p_device, 200), left(p_platform, 50));

  if v_profile.role = 'admin' then
    insert into public.admin_audit_log(admin_id, admin_username, action, details)
    values (auth.uid(), v_profile.username, 'admin_login',
            jsonb_build_object('session_id', v_id, 'platform', p_platform, 'device', p_device));
  end if;
  return v_id;
end $$;

-- Called every ~60 s while the app is in the foreground. Time is credited in capped increments so
-- a device that slept does not inflate usage. Returns the account state so the client can react
-- immediately to blocking or forced password changes.
create or replace function public.session_heartbeat(p_session uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_session public.app_sessions;
  v_delta int;
  v_profile public.profiles;
begin
  select * into v_profile from public.profiles where id = auth.uid();
  if v_profile.id is null then
    raise exception 'NO_PROFILE' using errcode = '42501';
  end if;

  select * into v_session from public.app_sessions where id = p_session and user_id = auth.uid();
  if v_session.id is not null and v_session.ended_at is null then
    v_delta := least(greatest(extract(epoch from now() - v_session.last_heartbeat_at)::int, 0), 120);
    update public.app_sessions
       set last_heartbeat_at = now(), duration_seconds = duration_seconds + v_delta
     where id = p_session;
    update public.profiles
       set total_seconds = total_seconds + v_delta, last_seen_at = now()
     where id = auth.uid();
  end if;

  return jsonb_build_object(
    'status', v_profile.status,
    'role', v_profile.role,
    'must_change_password', v_profile.must_change_password,
    'permissions', v_profile.permissions,
    'session_open', v_session.id is not null and v_session.ended_at is null
  );
end $$;

create or replace function public.session_end(p_session uuid, p_reason text default 'logout')
returns void language plpgsql security definer set search_path = public as $$
declare
  v_session public.app_sessions;
  v_delta int;
begin
  select * into v_session from public.app_sessions
   where id = p_session and user_id = auth.uid() and ended_at is null;
  if v_session.id is null then
    return;
  end if;
  v_delta := least(greatest(extract(epoch from now() - v_session.last_heartbeat_at)::int, 0), 120);
  update public.app_sessions
     set ended_at = now(), end_reason = left(coalesce(p_reason, 'logout'), 40),
         duration_seconds = duration_seconds + v_delta, last_heartbeat_at = now()
   where id = p_session;
  update public.profiles set total_seconds = total_seconds + v_delta, last_seen_at = now()
   where id = auth.uid();
  insert into public.auth_events(user_id, event, session_id, device, platform)
  values (auth.uid(), 'logout', p_session, v_session.device, v_session.platform);
end $$;

create or replace function public.set_my_language(p_lang text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_lang not in ('kk','ru','en') then
    raise exception 'INVALID_LANGUAGE';
  end if;
  update public.profiles set preferred_lang = p_lang, updated_at = now()
   where id = auth.uid() and status = 'active';
end $$;

-- ---------------------------------------------------------------------------
-- Attempt submission: scores are recomputed on the server from the question bank.
-- payload = {id, mode, lang, subject_ids[], combination_id, started_at, finished_at,
--            duration_seconds, answers: [{question_id, selected[], time_seconds}]}
-- ---------------------------------------------------------------------------
create or replace function public.submit_attempt(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_id uuid := (p ->> 'id')::uuid;
  v_mode text := p ->> 'mode';
  v_answer jsonb;
  v_q public.questions;
  v_selected int[];
  v_wrong int;
  v_right int;
  v_points int;
  v_correct boolean;
  v_total int := 0;
  v_correct_count int := 0;
  v_score int := 0;
  v_max int := 0;
  v_per jsonb := '{}'::jsonb;
  v_subj jsonb;
begin
  if not public.is_ready_user() then
    raise exception 'ACCOUNT_NOT_READY' using errcode = '42501';
  end if;
  if v_mode = 'simulation' and not public.has_permission('simulation') then
    raise exception 'NO_PERMISSION' using errcode = '42501';
  end if;
  if exists (select 1 from public.test_attempts where id = v_id) then
    -- Idempotent re-sync from an offline device.
    return (select to_jsonb(a) from public.test_attempts a where a.id = v_id and a.user_id = auth.uid());
  end if;
  if jsonb_array_length(coalesce(p -> 'answers', '[]'::jsonb)) > 400 then
    raise exception 'TOO_MANY_ANSWERS';
  end if;

  insert into public.test_attempts(id, user_id, mode, lang, subject_ids, combination_id, started_at,
                                   finished_at, duration_seconds, total_questions, correct_count, score, max_score)
  values (v_id, auth.uid(), v_mode, coalesce(p ->> 'lang', 'kk'),
          coalesce((select array_agg(x) from jsonb_array_elements_text(p -> 'subject_ids') x), '{}'),
          nullif(p ->> 'combination_id', ''),
          coalesce((p ->> 'started_at')::timestamptz, now()),
          least(coalesce((p ->> 'finished_at')::timestamptz, now()), now()),
          greatest(coalesce((p ->> 'duration_seconds')::int, 0), 0), 0, 0, 0, 0);

  for v_answer in select * from jsonb_array_elements(coalesce(p -> 'answers', '[]'::jsonb)) loop
    select * into v_q from public.questions where id = (v_answer ->> 'question_id')::uuid;
    continue when v_q.id is null;
    v_selected := coalesce((select array_agg(x::int order by x::int)
                              from jsonb_array_elements_text(v_answer -> 'selected') x), '{}');
    v_right := (select count(*) from unnest(v_selected) s where s = any(v_q.correct));
    v_wrong := cardinality(v_selected) - v_right
               + (cardinality(v_q.correct) - v_right);           -- wrong picks + missed picks
    if v_q.kind = 'single' then
      v_correct := cardinality(v_selected) = 1 and v_selected[1] = v_q.correct[1];
      v_points := case when v_correct then v_q.points else 0 end;
    else
      v_correct := v_wrong = 0;
      -- UNT rule for multiple-answer items: full points with no errors, one point less per error.
      v_points := greatest(v_q.points - v_wrong, 0);
      if cardinality(v_selected) = 0 then v_points := 0; end if;
    end if;

    insert into public.attempt_answers(attempt_id, question_id, subject_id, selected, is_correct, points_earned, time_seconds)
    values (v_id, v_q.id, v_q.subject_id, v_selected, v_correct, v_points,
            greatest(coalesce((v_answer ->> 'time_seconds')::int, 0), 0))
    on conflict do nothing;

    v_total := v_total + 1;
    v_max := v_max + v_q.points;
    v_score := v_score + v_points;
    if v_correct then v_correct_count := v_correct_count + 1; end if;

    v_subj := coalesce(v_per -> v_q.subject_id, '{"total":0,"correct":0,"score":0,"max":0}'::jsonb);
    v_per := jsonb_set(v_per, array[v_q.subject_id], jsonb_build_object(
      'total', (v_subj ->> 'total')::int + 1,
      'correct', (v_subj ->> 'correct')::int + case when v_correct then 1 else 0 end,
      'score', (v_subj ->> 'score')::int + v_points,
      'max', (v_subj ->> 'max')::int + v_q.points));

    if v_correct then
      update public.mistakes set resolved = true where user_id = auth.uid() and question_id = v_q.id;
    else
      insert into public.mistakes(user_id, question_id, subject_id)
      values (auth.uid(), v_q.id, v_q.subject_id)
      on conflict (user_id, question_id) do update
        set wrong_count = public.mistakes.wrong_count + 1, last_wrong_at = now(), resolved = false;
    end if;
  end loop;

  update public.test_attempts
     set total_questions = v_total, correct_count = v_correct_count, score = v_score,
         max_score = v_max, per_subject = v_per
   where id = v_id;

  return (select to_jsonb(a) from public.test_attempts a where a.id = v_id);
end $$;

-- ---------------------------------------------------------------------------
-- Student statistics and leaderboard
-- ---------------------------------------------------------------------------
-- Best full-simulation score per student (only students who allow being shown).
create or replace function public.leaderboard_ranks()
returns table(user_id uuid, best_score int, tests int, rank bigint)
language sql stable security definer set search_path = public as $$
  with best as (
    select a.user_id, max(a.score) as best_score, count(*)::int as tests, max(a.finished_at) as last_at
      from test_attempts a
      join profiles p on p.id = a.user_id
     where a.mode = 'simulation' and p.status = 'active' and p.role = 'student'
       and coalesce((p.permissions ->> 'show_on_leaderboard')::boolean, true)
     group by a.user_id
  )
  select user_id, best_score, tests, rank() over (order by best_score desc, last_at asc)
    from best;
$$;
revoke all on function public.leaderboard_ranks() from public, anon, authenticated;

create or replace function public.my_stats()
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'tests', (select count(*) from test_attempts where user_id = auth.uid()),
    'answered', (select coalesce(sum(total_questions), 0) from test_attempts where user_id = auth.uid()),
    'correct', (select coalesce(sum(correct_count), 0) from test_attempts where user_id = auth.uid()),
    'study_seconds', (select coalesce(sum(duration_seconds), 0) from test_attempts where user_id = auth.uid()),
    'best_simulation', (select max(score) from test_attempts where user_id = auth.uid() and mode = 'simulation'),
    'avg_simulation', (select round(avg(score)::numeric, 1) from test_attempts where user_id = auth.uid() and mode = 'simulation'),
    'rank', (select r.rank from public.leaderboard_ranks() r where r.user_id = auth.uid())
  );
$$;


create or replace function public.get_leaderboard(p_limit int default 100)
returns table(rank bigint, username text, full_name text, best_score int, tests int, is_me boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.has_permission('leaderboard') then
    raise exception 'NO_PERMISSION' using errcode = '42501';
  end if;
  return query
    select r.rank, p.username, p.full_name, r.best_score, r.tests, r.user_id = auth.uid()
      from public.leaderboard_ranks() r join public.profiles p on p.id = r.user_id
     order by r.rank
     limit least(greatest(p_limit, 1), 500);
end $$;

-- ---------------------------------------------------------------------------
-- Admin analytics (each function re-checks is_admin(); never returns credentials or tokens)
-- ---------------------------------------------------------------------------
create or replace function public.assert_admin()
returns void language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'ADMIN_ONLY' using errcode = '42501';
  end if;
end $$;

create or replace function public.admin_overview()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return jsonb_build_object(
    'total_accounts', (select count(*) from profiles),
    'students', (select count(*) from profiles where role = 'student'),
    'admins', (select count(*) from profiles where role = 'admin'),
    'active_accounts', (select count(*) from profiles where status = 'active'),
    'blocked_accounts', (select count(*) from profiles where status = 'blocked'),
    'new_accounts_7d', (select count(*) from profiles where created_at > now() - interval '7 days'),
    'online_now', (select count(distinct user_id) from app_sessions
                    where ended_at is null and last_heartbeat_at > now() - interval '3 minutes'),
    'active_today', (select count(*) from profiles where last_seen_at > date_trunc('day', now())),
    'tests_total', (select count(*) from test_attempts),
    'answers_total', (select coalesce(sum(total_questions), 0) from test_attempts),
    'correct_total', (select coalesce(sum(correct_count), 0) from test_attempts),
    'avg_simulation', (select round(avg(score)::numeric, 1) from test_attempts where mode = 'simulation'),
    'questions_total', (select count(*) from questions where is_active),
    'questions_by_subject', (select coalesce(jsonb_object_agg(subject_id, c), '{}'::jsonb)
                               from (select subject_id, count(*) c from questions where is_active group by 1) q),
    'logins_by_day', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'count', c) order by d), '[]'::jsonb)
                        from (select date_trunc('day', at)::date d, count(*) c from auth_events
                               where event = 'login' and at > now() - interval '30 days' group by 1) x),
    'tests_by_day', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'count', c) order by d), '[]'::jsonb)
                       from (select date_trunc('day', finished_at)::date d, count(*) c from test_attempts
                              where finished_at > now() - interval '30 days' group by 1) x),
    'popular_subjects', (select coalesce(jsonb_agg(jsonb_build_object('subject_id', subject_id, 'answers', c) order by c desc), '[]'::jsonb)
                           from (select subject_id, count(*) c from attempt_answers group by 1 order by 2 desc limit 8) x)
  );
end $$;

create or replace function public.admin_list_users(
  p_search text default null, p_status text default null, p_role text default null,
  p_from timestamptz default null, p_to timestamptz default null)
returns table(
  id uuid, username text, full_name text, school text, grade text, role public.app_role,
  status public.account_status, must_change_password boolean, permissions jsonb,
  created_at timestamptz, created_by_username text, last_login_at timestamptz, last_seen_at timestamptz,
  login_count int, total_seconds bigint, current_session_start timestamptz, current_session_seconds int,
  online boolean, tests_completed bigint, avg_simulation numeric)
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return query
  select p.id, p.username, p.full_name, p.school, p.grade, p.role, p.status, p.must_change_password,
         p.permissions, p.created_at, c.username, p.last_login_at, p.last_seen_at, p.login_count,
         p.total_seconds, s.started_at,
         case when s.id is null then null else extract(epoch from now() - s.started_at)::int end,
         coalesce(s.last_heartbeat_at > now() - interval '3 minutes', false),
         (select count(*) from test_attempts a where a.user_id = p.id),
         (select round(avg(a.score)::numeric, 1) from test_attempts a where a.user_id = p.id and a.mode = 'simulation')
    from profiles p
    left join profiles c on c.id = p.created_by
    left join lateral (select * from app_sessions x where x.user_id = p.id and x.ended_at is null
                       order by x.started_at desc limit 1) s on true
   where (p_search is null or p_search = '' or p.username ilike '%' || p_search || '%'
          or coalesce(p.full_name, '') ilike '%' || p_search || '%'
          or coalesce(p.school, '') ilike '%' || p_search || '%')
     and (p_status is null or p_status = '' or p.status::text = p_status)
     and (p_role is null or p_role = '' or p.role::text = p_role)
     and (p_from is null or p.created_at >= p_from)
     and (p_to is null or p.created_at < p_to)
   order by p.created_at desc
   limit 1000;
end $$;

create or replace function public.admin_user_detail(p_user uuid)
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return jsonb_build_object(
    'sessions', (select coalesce(jsonb_agg(to_jsonb(s) order by s.started_at desc), '[]'::jsonb)
                   from (select id, started_at, ended_at, end_reason, duration_seconds, device, platform,
                                app_version, last_heartbeat_at
                           from app_sessions where user_id = p_user order by started_at desc limit 200) s),
    'events', (select coalesce(jsonb_agg(to_jsonb(e) order by e.at desc), '[]'::jsonb)
                 from (select event, at, device, platform from auth_events
                        where user_id = p_user order by at desc limit 300) e),
    'learning', jsonb_build_object(
       'tests', (select count(*) from test_attempts where user_id = p_user),
       'simulations', (select count(*) from test_attempts where user_id = p_user and mode = 'simulation'),
       'answered', (select coalesce(sum(total_questions), 0) from test_attempts where user_id = p_user),
       'correct', (select coalesce(sum(correct_count), 0) from test_attempts where user_id = p_user),
       'avg_simulation', (select round(avg(score)::numeric, 1) from test_attempts where user_id = p_user and mode = 'simulation'),
       'best_simulation', (select max(score) from test_attempts where user_id = p_user and mode = 'simulation'),
       'study_seconds', (select coalesce(sum(duration_seconds), 0) from test_attempts where user_id = p_user),
       'subjects', (select coalesce(jsonb_agg(jsonb_build_object('subject_id', subject_id, 'answers', c, 'correct', k) order by c desc), '[]'::jsonb)
                      from (select aa.subject_id, count(*) c, count(*) filter (where aa.is_correct) k
                              from attempt_answers aa join test_attempts a on a.id = aa.attempt_id
                             where a.user_id = p_user group by 1) x),
       'progress', (select coalesce(jsonb_agg(jsonb_build_object('at', finished_at, 'mode', mode, 'score', score,
                                                                 'max', max_score, 'correct', correct_count,
                                                                 'total', total_questions) order by finished_at), '[]'::jsonb)
                      from (select * from test_attempts where user_id = p_user order by finished_at desc limit 100) t)
    )
  );
end $$;

create or replace function public.admin_auth_events(
  p_search text default null, p_event text default null,
  p_from timestamptz default null, p_to timestamptz default null, p_admins_only boolean default false)
returns table(at timestamptz, username text, role public.app_role, event text, device text, platform text)
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return query
  select e.at, p.username, p.role, e.event, e.device, e.platform
    from auth_events e join profiles p on p.id = e.user_id
   where (p_search is null or p_search = '' or p.username ilike '%' || p_search || '%')
     and (p_event is null or p_event = '' or e.event = p_event)
     and (p_from is null or e.at >= p_from)
     and (p_to is null or e.at < p_to)
     and (not p_admins_only or p.role = 'admin')
   order by e.at desc
   limit 1000;
end $$;

create or replace function public.admin_audit(
  p_search text default null, p_action text default null,
  p_from timestamptz default null, p_to timestamptz default null)
returns setof public.admin_audit_log
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return query
  select * from admin_audit_log l
   where (p_search is null or p_search = '' or l.admin_username ilike '%' || p_search || '%'
          or coalesce(l.target_username, '') ilike '%' || p_search || '%'
          or l.action ilike '%' || p_search || '%')
     and (p_action is null or p_action = '' or l.action = p_action)
     and (p_from is null or l.at >= p_from)
     and (p_to is null or l.at < p_to)
   order by l.at desc
   limit 1000;
end $$;

-- ---------------------------------------------------------------------------
-- Question bank management
-- ---------------------------------------------------------------------------
create or replace function public.admin_similar_questions(p_text text, p_subject text, p_lang text, p_threshold real default 0.55)
returns table(id uuid, text text, similarity real)
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return query
  select q.id, q.text, similarity(q.text, p_text)
    from questions q
   where q.subject_id = p_subject and q.lang = p_lang and similarity(q.text, p_text) >= p_threshold
   order by 3 desc limit 10;
end $$;

-- Bulk import with validation and duplicate detection.
-- p_items: [{subject_id, topic_id, lang, difficulty, kind, text, options[], correct[], explanation, points}]
-- Returns {inserted, duplicates:[{index, reason}], invalid:[{index, error}], dry_run}.
create or replace function public.admin_import_questions(p_items jsonb, p_dry_run boolean default false)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_item jsonb;
  v_idx int := 0;
  v_inserted int := 0;
  v_dups jsonb := '[]'::jsonb;
  v_invalid jsonb := '[]'::jsonb;
  v_hash text;
  v_seen text[] := '{}';
  v_key text;
  v_admin text;
begin
  perform public.assert_admin();
  if jsonb_typeof(p_items) <> 'array' then
    raise exception 'VALIDATION: payload must be an array';
  end if;
  if jsonb_array_length(p_items) > 5000 then
    raise exception 'VALIDATION: at most 5000 questions per import';
  end if;
  perform set_config('app.skip_question_audit', 'on', true);

  for v_item in select * from jsonb_array_elements(p_items) loop
    begin
      v_hash := public.question_hash(v_item ->> 'text', v_item -> 'options');
      v_key := (v_item ->> 'subject_id') || ':' || (v_item ->> 'lang') || ':' || v_hash;
      if v_key = any(v_seen) then
        v_dups := v_dups || jsonb_build_object('index', v_idx, 'reason', 'duplicate inside file');
      elsif exists (select 1 from questions where subject_id = v_item ->> 'subject_id'
                     and lang = v_item ->> 'lang' and content_hash = v_hash) then
        v_dups := v_dups || jsonb_build_object('index', v_idx, 'reason', 'already in bank');
      else
        v_seen := v_seen || v_key;
        insert into questions(subject_id, topic_id, lang, difficulty, kind, text, options, correct,
                              explanation, points, source, translation_group, content_hash)
        values (v_item ->> 'subject_id', nullif(v_item ->> 'topic_id', ''), v_item ->> 'lang',
                coalesce(v_item ->> 'difficulty', 'medium')::difficulty_level,
                coalesce(v_item ->> 'kind', 'single')::question_kind,
                v_item ->> 'text', v_item -> 'options',
                (select array_agg(x::int) from jsonb_array_elements_text(v_item -> 'correct') x),
                v_item ->> 'explanation',
                coalesce((v_item ->> 'points')::int, case when v_item ->> 'kind' = 'multiple' then 2 else 1 end),
                coalesce(v_item ->> 'source', 'import'),
                nullif(v_item ->> 'translation_group', '')::uuid, v_hash);
        v_inserted := v_inserted + 1;
      end if;
    exception when others then
      v_invalid := v_invalid || jsonb_build_object('index', v_idx, 'error', sqlerrm);
    end;
    v_idx := v_idx + 1;
  end loop;

  if p_dry_run then
    raise exception using errcode = 'P0001', message = 'DRY_RUN',
      detail = jsonb_build_object('inserted', v_inserted, 'duplicates', v_dups, 'invalid', v_invalid, 'dry_run', true)::text;
  end if;

  select username into v_admin from profiles where id = auth.uid();
  insert into admin_audit_log(admin_id, admin_username, action, details)
  values (auth.uid(), v_admin, 'questions_imported',
          jsonb_build_object('inserted', v_inserted, 'duplicates', jsonb_array_length(v_dups),
                             'invalid', jsonb_array_length(v_invalid)));
  return jsonb_build_object('inserted', v_inserted, 'duplicates', v_dups, 'invalid', v_invalid, 'dry_run', false);
end $$;

-- Dry run wrapper: performs the import inside a sub-transaction and rolls it back, returning the report.
create or replace function public.admin_validate_questions(p_items jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_detail text;
begin
  perform public.assert_admin();
  begin
    perform public.admin_import_questions(p_items, true);
  exception when others then
    get stacked diagnostics v_detail = pg_exception_detail;
    if sqlerrm = 'DRY_RUN' then
      return v_detail::jsonb;
    end if;
    raise;
  end;
  return null;
end $$;

-- ---------------------------------------------------------------------------
-- Grants: only authenticated users may call RPCs; each RPC checks roles itself.
-- ---------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'session_start(text,text,text)', 'session_heartbeat(uuid)', 'session_end(uuid,text)',
    'set_my_language(text)', 'submit_attempt(jsonb)', 'my_stats()', 'get_leaderboard(int)',
    'assert_admin()', 'admin_overview()',
    'admin_list_users(text,text,text,timestamptz,timestamptz)', 'admin_user_detail(uuid)',
    'admin_auth_events(text,text,timestamptz,timestamptz,boolean)',
    'admin_audit(text,text,timestamptz,timestamptz)',
    'admin_similar_questions(text,text,text,real)', 'admin_import_questions(jsonb,boolean)',
    'admin_validate_questions(jsonb)'
  ] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;

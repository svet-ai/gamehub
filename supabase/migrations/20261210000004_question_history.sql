-- Question rotation: remembers when each student last saw each question, so the app can avoid
-- showing the same question to the same user again within 7 days and can prefer unseen questions.
-- History is keyed by the translation group (the same question in kk/ru/en counts as one question)
-- and is kept across logout, reinstall and app updates. It is deleted only with the account.

create table public.question_history (
  user_id       uuid not null references public.profiles(id) on delete cascade,
  question_key  uuid not null,                 -- questions.translation_group, or questions.id
  question_id   uuid references public.questions(id) on delete set null,
  subject_id    text not null references public.subjects(id) on delete cascade,
  topic_id      text,
  first_seen_at timestamptz not null default now(),
  last_seen_at  timestamptz not null default now(),
  seen_count    int not null default 1 check (seen_count > 0),
  primary key (user_id, question_key)
);
create index question_history_recent_idx on public.question_history(user_id, subject_id, last_seen_at desc);

alter table public.question_history enable row level security;
revoke all on public.question_history from anon;
grant select on public.question_history to authenticated;

-- Students read only their own history; admins may read everything (analytics). Writes go through
-- the SECURITY DEFINER function and trigger below, never directly from the client.
create policy question_history_read on public.question_history
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

create or replace function public.question_key(p_question uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select coalesce(translation_group, id) from public.questions where id = p_question
$$;

create or replace function public._touch_question_history(p_user uuid, p_question uuid, p_seen timestamptz)
returns void language plpgsql security definer set search_path = public as $$
declare v_q public.questions;
begin
  select * into v_q from public.questions where id = p_question;
  if v_q.id is null then return; end if;
  insert into public.question_history(user_id, question_key, question_id, subject_id, topic_id,
                                      first_seen_at, last_seen_at)
  values (p_user, coalesce(v_q.translation_group, v_q.id), v_q.id, v_q.subject_id, v_q.topic_id, p_seen, p_seen)
  on conflict (user_id, question_key) do update
    set question_id  = excluded.question_id,
        seen_count   = public.question_history.seen_count
                       + case when excluded.last_seen_at > public.question_history.last_seen_at
                              + interval '1 minute' then 1 else 0 end,
        last_seen_at = greatest(public.question_history.last_seen_at, excluded.last_seen_at),
        first_seen_at = least(public.question_history.first_seen_at, excluded.first_seen_at);
end $$;
revoke all on function public._touch_question_history(uuid, uuid, timestamptz) from public, anon, authenticated;

-- Called by the app with the questions it displayed (works for questions skipped without an answer).
-- p_items: [{"question_id": uuid, "seen_at": timestamptz}]. Times in the future are clamped to now().
create or replace function public.record_question_views(p_items jsonb)
returns int language plpgsql security definer set search_path = public as $$
declare v_item jsonb; v_n int := 0;
begin
  if not public.is_ready_user() then raise exception 'ACCOUNT_NOT_READY'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 1000 then
    raise exception 'VALIDATION: expected an array of at most 1000 items';
  end if;
  for v_item in select * from jsonb_array_elements(p_items) loop
    perform public._touch_question_history(
      auth.uid(),
      (v_item ->> 'question_id')::uuid,
      least(coalesce((v_item ->> 'seen_at')::timestamptz, now()), now()));
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;
revoke all on function public.record_question_views(jsonb) from public, anon;
grant execute on function public.record_question_views(jsonb) to authenticated;

-- Every answered question of a submitted test is also recorded server-side.
create or replace function public._attempt_answer_history()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_user uuid; v_at timestamptz;
begin
  select user_id, coalesce(started_at, now()) into v_user, v_at from public.test_attempts where id = new.attempt_id;
  if v_user is not null then
    perform public._touch_question_history(v_user, new.question_id, least(v_at, now()));
  end if;
  return new;
end $$;

create trigger attempt_answers_history after insert on public.attempt_answers
  for each row execute function public._attempt_answer_history();

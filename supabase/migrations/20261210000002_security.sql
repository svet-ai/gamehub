-- ELANPLAIR-UP: role checks and row level security.
-- Every table has RLS enabled. Writes to accounts, sessions, attempts and audit logs happen only
-- through SECURITY DEFINER functions that validate the caller server-side.

-- ---------------------------------------------------------------------------
-- Helper predicates (SECURITY DEFINER so they can read profiles regardless of RLS)
-- ---------------------------------------------------------------------------
create or replace function public.is_active_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.status = 'active'
  );
$$;

-- Active user who has already replaced the temporary password.
create or replace function public.is_ready_user()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.status = 'active' and not p.must_change_password
  );
$$;

-- Administrator check used by every policy and admin RPC.
-- An admin who still has the bootstrap/temporary password gets NO admin power until it is changed.
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and p.role = 'admin'
      and p.status = 'active'
      and not p.must_change_password
  );
$$;

create or replace function public.has_permission(p_key text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.status = 'active'
      and (p.role = 'admin' or coalesce((p.permissions ->> p_key)::boolean, true))
  );
$$;

revoke all on function public.is_active_user() from public, anon;
revoke all on function public.is_ready_user() from public, anon;
revoke all on function public.is_admin() from public, anon;
revoke all on function public.has_permission(text) from public, anon;
grant execute on function public.is_active_user() to authenticated;
grant execute on function public.is_ready_user() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.has_permission(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Enable RLS everywhere
-- ---------------------------------------------------------------------------
alter table public.subjects             enable row level security;
alter table public.topics               enable row level security;
alter table public.subject_combinations enable row level security;
alter table public.career_directions    enable row level security;
alter table public.lessons              enable row level security;
alter table public.profiles             enable row level security;
alter table public.app_sessions         enable row level security;
alter table public.auth_events          enable row level security;
alter table public.admin_audit_log      enable row level security;
alter table public.questions            enable row level security;
alter table public.test_attempts        enable row level security;
alter table public.attempt_answers      enable row level security;
alter table public.bookmarks            enable row level security;
alter table public.mistakes             enable row level security;
alter table public.notifications        enable row level security;
alter table public.notification_reads   enable row level security;

-- Anonymous visitors get nothing at all.
revoke all on all tables in schema public from anon;

-- ---------------------------------------------------------------------------
-- Catalog: readable by active users, writable by admins
-- ---------------------------------------------------------------------------
create policy catalog_read on public.subjects for select to authenticated using (public.is_active_user());
create policy catalog_admin on public.subjects for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy topics_read on public.topics for select to authenticated using (public.is_active_user());
create policy topics_admin on public.topics for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy combos_read on public.subject_combinations for select to authenticated using (public.is_active_user());
create policy combos_admin on public.subject_combinations for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy careers_read on public.career_directions for select to authenticated using (public.is_active_user());
create policy careers_admin on public.career_directions for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy lessons_read on public.lessons for select to authenticated using (public.has_permission('lessons'));
create policy lessons_admin on public.lessons for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- ---------------------------------------------------------------------------
-- Questions
-- ---------------------------------------------------------------------------
create policy questions_read on public.questions for select to authenticated
  using ((is_active and public.is_active_user()) or public.is_admin());
create policy questions_admin_insert on public.questions for insert to authenticated
  with check (public.is_admin());
create policy questions_admin_update on public.questions for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy questions_admin_delete on public.questions for delete to authenticated
  using (public.is_admin());

-- Stamp the author and audit question changes server-side (client cannot forge these).
create or replace function public.question_audit()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_admin text;
begin
  if tg_op = 'INSERT' then
    new.created_by := coalesce(auth.uid(), new.created_by);
    new.updated_by := new.created_by;
  elsif tg_op = 'UPDATE' then
    new.created_by := old.created_by;
    new.created_at := old.created_at;
    new.updated_by := coalesce(auth.uid(), new.updated_by);
  end if;
  if auth.uid() is not null and coalesce(current_setting('app.skip_question_audit', true), '') <> 'on' then
    select username into v_admin from public.profiles where id = auth.uid();
    insert into public.admin_audit_log(admin_id, admin_username, action, details)
    values (auth.uid(), v_admin,
            case tg_op when 'INSERT' then 'question_created' else 'question_updated' end,
            jsonb_build_object('question_id', new.id, 'subject_id', new.subject_id, 'lang', new.lang));
  end if;
  return new;
end $$;

create trigger questions_audit
  before insert or update on public.questions
  for each row execute function public.question_audit();

create or replace function public.question_delete_audit()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null then
    insert into public.admin_audit_log(admin_id, admin_username, action, details)
    select auth.uid(), p.username, 'question_deleted',
           jsonb_build_object('question_id', old.id, 'subject_id', old.subject_id, 'lang', old.lang)
    from public.profiles p where p.id = auth.uid();
  end if;
  return old;
end $$;

create trigger questions_delete_audit
  after delete on public.questions
  for each row execute function public.question_delete_audit();

-- ---------------------------------------------------------------------------
-- Accounts: users read their own profile, admins read all. NO direct writes from clients:
-- profile changes go through the admin-users Edge Function (service role) or narrow RPCs below.
-- ---------------------------------------------------------------------------
create policy profiles_self_read on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());

create policy sessions_read on public.app_sessions for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy auth_events_read on public.auth_events for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy audit_read on public.admin_audit_log for select to authenticated
  using (public.is_admin());

-- ---------------------------------------------------------------------------
-- Learning data
-- ---------------------------------------------------------------------------
create policy attempts_read on public.test_attempts for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy answers_read on public.attempt_answers for select to authenticated
  using (exists (select 1 from public.test_attempts a
                 where a.id = attempt_id and (a.user_id = auth.uid() or public.is_admin())));

create policy bookmarks_own on public.bookmarks for all to authenticated
  using (user_id = auth.uid() and public.is_active_user())
  with check (user_id = auth.uid() and public.is_active_user());

create policy mistakes_read on public.mistakes for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy mistakes_resolve on public.mistakes for update to authenticated
  using (user_id = auth.uid() and public.is_active_user())
  with check (user_id = auth.uid());

create policy notifications_read on public.notifications for select to authenticated
  using ((target_user_id is null or target_user_id = auth.uid()) and public.is_active_user() or public.is_admin());
create policy notifications_admin on public.notifications for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy notification_reads_own on public.notification_reads for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid() and public.is_active_user());

-- Students may only flip `resolved` on their own mistakes.
revoke update on public.mistakes from authenticated;
grant update (resolved) on public.mistakes to authenticated;

-- Audit notifications sent by admins.
create or replace function public.notification_audit()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  new.created_by := auth.uid();
  insert into public.admin_audit_log(admin_id, admin_username, action, target_user_id, details)
  select auth.uid(), p.username, 'notification_sent', new.target_user_id,
         jsonb_build_object('title', new.title)
  from public.profiles p where p.id = auth.uid();
  return new;
end $$;
create trigger notifications_audit before insert on public.notifications
  for each row execute function public.notification_audit();

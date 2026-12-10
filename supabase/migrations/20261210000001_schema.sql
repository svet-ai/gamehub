-- ELANPLAIR-UP core schema
-- Accounts are created ONLY by administrators through the `admin-users` Edge Function.
-- Passwords live exclusively in Supabase Auth (bcrypt hashed); no password column exists here.

create extension if not exists pg_trgm;
create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.app_role as enum ('admin', 'student');
create type public.account_status as enum ('active', 'blocked');
create type public.difficulty_level as enum ('easy', 'medium', 'advanced');
create type public.question_kind as enum ('single', 'multiple');
create type public.subject_kind as enum ('compulsory', 'profile');

-- ---------------------------------------------------------------------------
-- Catalog: subjects, topics, combinations, career directions, lessons
-- ---------------------------------------------------------------------------
create table public.subjects (
  id              text primary key check (id ~ '^[a-z0-9_]{2,40}$'),
  kind            public.subject_kind not null,
  name            jsonb not null,               -- {"kk": "...", "ru": "...", "en": "..."}
  icon            text not null,
  color           text not null,
  unt_questions   int  not null check (unt_questions > 0),
  unt_max_points  int  not null check (unt_max_points > 0),
  languages       text[] not null default array['kk','ru','en'],
  sort_order      int  not null default 0
);

create table public.topics (
  id          text primary key check (id ~ '^[a-z0-9_]{2,60}$'),
  subject_id  text not null references public.subjects(id) on delete cascade,
  name        jsonb not null,
  sort_order  int not null default 0
);
create index topics_subject_idx on public.topics(subject_id);

create table public.subject_combinations (
  id          text primary key,
  subject_a   text not null references public.subjects(id),
  subject_b   text not null references public.subjects(id),
  note        jsonb,
  active      boolean not null default true,
  sort_order  int not null default 0,
  check (subject_a <> subject_b)
);

create table public.career_directions (
  id              text primary key,
  combination_id  text not null references public.subject_combinations(id) on delete cascade,
  name            jsonb not null,
  description     jsonb not null,
  professions     jsonb not null,               -- {"kk": [..], "ru": [..], "en": [..]}
  sort_order      int not null default 0
);

create table public.lessons (
  id          uuid primary key default gen_random_uuid(),
  subject_id  text not null references public.subjects(id) on delete cascade,
  topic_id    text references public.topics(id) on delete set null,
  lang        text not null check (lang in ('kk','ru','en')),
  title       text not null check (length(trim(title)) >= 3),
  body        text not null check (length(trim(body)) >= 20),
  sort_order  int not null default 0,
  updated_at  timestamptz not null default now()
);
create index lessons_subject_lang_idx on public.lessons(subject_id, lang);

-- ---------------------------------------------------------------------------
-- Accounts (profile data only; credentials stay in auth.users)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users(id) on delete cascade,
  username              text not null check (username ~ '^[A-Za-z0-9_.-]{3,32}$'),
  full_name             text,
  school                text,
  grade                 text,
  role                  public.app_role not null default 'student',
  status                public.account_status not null default 'active',
  must_change_password  boolean not null default true,
  permissions           jsonb not null default
                          '{"simulation": true, "lessons": true, "leaderboard": true, "show_on_leaderboard": true}'::jsonb,
  preferred_lang        text not null default 'kk' check (preferred_lang in ('kk','ru','en')),
  created_by            uuid references public.profiles(id) on delete set null,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  last_login_at         timestamptz,
  last_seen_at          timestamptz,
  login_count           int not null default 0,
  total_seconds         bigint not null default 0
);
create unique index profiles_username_lower_idx on public.profiles (lower(username));

create table public.app_sessions (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null references public.profiles(id) on delete cascade,
  started_at         timestamptz not null default now(),
  last_heartbeat_at  timestamptz not null default now(),
  ended_at           timestamptz,
  end_reason         text,
  duration_seconds   int not null default 0,
  device             text,
  platform           text,
  app_version        text
);
create index app_sessions_user_idx on public.app_sessions(user_id, started_at desc);
create index app_sessions_open_idx on public.app_sessions(last_heartbeat_at) where ended_at is null;

create table public.auth_events (
  id          bigserial primary key,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  event       text not null check (event in ('login','logout','password_changed','session_expired')),
  at          timestamptz not null default now(),
  session_id  uuid references public.app_sessions(id) on delete set null,
  device      text,
  platform    text
);
create index auth_events_user_idx on public.auth_events(user_id, at desc);
create index auth_events_at_idx on public.auth_events(at desc);

create table public.admin_audit_log (
  id               bigserial primary key,
  admin_id         uuid references public.profiles(id) on delete set null,
  admin_username   text,
  action           text not null,
  target_user_id   uuid,
  target_username  text,
  details          jsonb not null default '{}'::jsonb,
  at               timestamptz not null default now()
);
create index admin_audit_at_idx on public.admin_audit_log(at desc);

-- ---------------------------------------------------------------------------
-- Question bank
-- ---------------------------------------------------------------------------
create or replace function public.normalize_text(p text)
returns text language sql immutable as $$
  select trim(regexp_replace(regexp_replace(lower(coalesce(p, '')), '[[:punct:]«»“”„]+', ' ', 'g'), '\s+', ' ', 'g'));
$$;

-- Hash of question text + sorted options: used for duplicate detection independent of option order.
create or replace function public.question_hash(p_text text, p_options jsonb)
returns text language sql immutable as $$
  select md5(public.normalize_text(p_text) || '||' ||
             coalesce((select string_agg(public.normalize_text(v), '|' order by public.normalize_text(v))
                       from jsonb_array_elements_text(p_options) as v), ''));
$$;

create table public.questions (
  id                 uuid primary key default gen_random_uuid(),
  subject_id         text not null references public.subjects(id) on delete cascade,
  topic_id           text references public.topics(id) on delete set null,
  lang               text not null check (lang in ('kk','ru','en')),
  difficulty         public.difficulty_level not null default 'medium',
  kind               public.question_kind not null default 'single',
  text               text not null,
  options            jsonb not null,
  correct            int[] not null,
  explanation        text not null,
  points             int not null default 1 check (points between 1 and 5),
  translation_group  uuid,
  content_hash       text not null,
  source             text,
  is_active          boolean not null default true,
  created_by         uuid references public.profiles(id) on delete set null,
  created_at         timestamptz not null default now(),
  updated_by         uuid references public.profiles(id) on delete set null,
  updated_at         timestamptz not null default now(),
  constraint questions_unique_content unique (subject_id, lang, content_hash)
);
create index questions_filter_idx on public.questions(subject_id, lang, difficulty, topic_id) where is_active;
create index questions_text_trgm_idx on public.questions using gin (text gin_trgm_ops);
create index questions_group_idx on public.questions(translation_group);

-- Content validation (runs for every insert/update, including imports).
create or replace function public.validate_question()
returns trigger language plpgsql as $$
declare
  n_opts int;
  distinct_opts int;
  idx int;
begin
  new.text := trim(new.text);
  new.explanation := trim(new.explanation);
  if length(new.text) < 5 then
    raise exception 'VALIDATION: question text is too short';
  end if;
  if length(new.explanation) < 10 then
    raise exception 'VALIDATION: explanation is too short';
  end if;
  if jsonb_typeof(new.options) <> 'array' then
    raise exception 'VALIDATION: options must be an array';
  end if;
  n_opts := jsonb_array_length(new.options);
  if n_opts < 2 or n_opts > 6 then
    raise exception 'VALIDATION: a question needs 2-6 options (got %)', n_opts;
  end if;
  select count(distinct regexp_replace(trim(v), '\s+', ' ', 'g')) into distinct_opts
    from jsonb_array_elements_text(new.options) v;
  if distinct_opts <> n_opts then
    raise exception 'VALIDATION: options must be unique';
  end if;
  if exists (select 1 from jsonb_array_elements_text(new.options) v where length(trim(v)) = 0) then
    raise exception 'VALIDATION: empty option';
  end if;
  if new.correct is null or cardinality(new.correct) = 0 then
    raise exception 'VALIDATION: at least one correct answer is required';
  end if;
  foreach idx in array new.correct loop
    if idx < 0 or idx >= n_opts then
      raise exception 'VALIDATION: correct index % out of range', idx;
    end if;
  end loop;
  if new.kind = 'single' and cardinality(new.correct) <> 1 then
    raise exception 'VALIDATION: single-answer question must have exactly one correct option';
  end if;
  if new.kind = 'multiple' and cardinality(new.correct) < 2 then
    raise exception 'VALIDATION: multiple-answer question must have at least two correct options';
  end if;
  if new.topic_id is not null and not exists (
      select 1 from public.topics t where t.id = new.topic_id and t.subject_id = new.subject_id) then
    raise exception 'VALIDATION: topic % does not belong to subject %', new.topic_id, new.subject_id;
  end if;
  new.content_hash := public.question_hash(new.text, new.options);
  new.updated_at := now();
  return new;
end $$;

create trigger questions_validate
  before insert or update on public.questions
  for each row execute function public.validate_question();

-- ---------------------------------------------------------------------------
-- Learning data
-- ---------------------------------------------------------------------------
create table public.test_attempts (
  id                uuid primary key,              -- generated on device so offline sync is idempotent
  user_id           uuid not null references public.profiles(id) on delete cascade,
  mode              text not null check (mode in ('practice','simulation','mistakes')),
  lang              text not null check (lang in ('kk','ru','en')),
  subject_ids       text[] not null,
  combination_id    text references public.subject_combinations(id) on delete set null,
  started_at        timestamptz not null,
  finished_at       timestamptz not null,
  duration_seconds  int not null check (duration_seconds >= 0),
  total_questions   int not null,
  correct_count     int not null,
  score             int not null,
  max_score         int not null,
  per_subject       jsonb not null default '{}'::jsonb,
  synced_at         timestamptz not null default now()
);
create index test_attempts_user_idx on public.test_attempts(user_id, finished_at desc);
create index test_attempts_mode_idx on public.test_attempts(mode, finished_at desc);

create table public.attempt_answers (
  attempt_id     uuid not null references public.test_attempts(id) on delete cascade,
  question_id    uuid not null references public.questions(id) on delete cascade,
  subject_id     text not null,
  selected       int[] not null default '{}',
  is_correct     boolean not null,
  points_earned  int not null default 0,
  time_seconds   int not null default 0,
  primary key (attempt_id, question_id)
);
create index attempt_answers_question_idx on public.attempt_answers(question_id);

create table public.bookmarks (
  user_id      uuid not null references public.profiles(id) on delete cascade,
  question_id  uuid not null references public.questions(id) on delete cascade,
  created_at   timestamptz not null default now(),
  primary key (user_id, question_id)
);

create table public.mistakes (
  user_id        uuid not null references public.profiles(id) on delete cascade,
  question_id    uuid not null references public.questions(id) on delete cascade,
  subject_id     text not null,
  wrong_count    int not null default 1,
  last_wrong_at  timestamptz not null default now(),
  resolved       boolean not null default false,
  primary key (user_id, question_id)
);

create table public.notifications (
  id              uuid primary key default gen_random_uuid(),
  target_user_id  uuid references public.profiles(id) on delete cascade,   -- null = everyone
  title           jsonb not null,     -- {"kk": "...", "ru": "...", "en": "..."}
  body            jsonb not null,
  kind            text not null default 'info',
  created_by      uuid references public.profiles(id) on delete set null,
  created_at      timestamptz not null default now()
);
create index notifications_target_idx on public.notifications(target_user_id, created_at desc);

create table public.notification_reads (
  user_id          uuid not null references public.profiles(id) on delete cascade,
  notification_id  uuid not null references public.notifications(id) on delete cascade,
  read_at          timestamptz not null default now(),
  primary key (user_id, notification_id)
);

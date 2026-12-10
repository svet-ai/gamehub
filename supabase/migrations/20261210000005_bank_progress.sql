-- Question bank progress towards the target of 3,000 unique Advanced questions per subject.
-- A "unique question" is one translation group (the kk/ru/en versions of a question count once).
-- "Complete" means the question exists in every language the subject is taught in.

create or replace function public.admin_bank_progress()
returns table (
  subject_id          text,
  target              int,
  unique_questions    bigint,
  advanced_unique     bigint,
  advanced_complete   bigint,
  missing_translation bigint,
  rows_kk             bigint,
  rows_ru             bigint,
  rows_en             bigint
) language plpgsql stable security definer set search_path = public as $$
begin
  perform public.assert_admin();
  return query
  with g as (
    select q.subject_id, coalesce(q.translation_group, q.id) as grp,
           bool_and(q.difficulty = 'advanced') as advanced,
           array_agg(distinct q.lang) as langs
      from public.questions q
     where q.is_active
     group by 1, 2
  )
  select s.id, 3000,
         count(g.grp),
         count(g.grp) filter (where g.advanced),
         count(g.grp) filter (where g.advanced and g.langs @> s.languages),
         count(g.grp) filter (where not g.langs @> s.languages),
         (select count(*) from public.questions x where x.subject_id = s.id and x.is_active and x.lang = 'kk'),
         (select count(*) from public.questions x where x.subject_id = s.id and x.is_active and x.lang = 'ru'),
         (select count(*) from public.questions x where x.subject_id = s.id and x.is_active and x.lang = 'en')
    from public.subjects s
    left join g on g.subject_id = s.id
   group by s.id, s.languages, s.sort_order
   order by s.sort_order;
end $$;
revoke all on function public.admin_bank_progress() from public, anon;
grant execute on function public.admin_bank_progress() to authenticated;

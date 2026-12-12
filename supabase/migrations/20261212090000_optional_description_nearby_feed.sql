-- 1. A post's description is optional (user, 2026-12-12): empty or up to
--    1000 characters, still without contact details (safe_text).
do $$
declare c text;
begin
  for c in
    select conname from pg_constraint
     where conrelid = 'public.posts'::regclass and contype = 'c'
       and pg_get_constraintdef(oid) like '%description%'
  loop
    execute format('alter table public.posts drop constraint %I', c);
  end loop;
end
$$;
alter table public.posts alter column description set default '';
alter table public.posts
  add constraint posts_description_length check (char_length(description) <= 1000);

-- 2. The feed and its search only show a student posts within 30 km of
--    their commune (user, 2026-12-12: a student in Annaba sees nothing in
--    Batna). Same value as `feedMaxKm` in lib/core/matching/match.dart.
--    Without a profile (no commune) nothing is filtered; one post asked by
--    id (B7, an application's post) is always returned.
create or replace function public.feed(
  p_kind text default null,
  p_for_you boolean default false,
  p_category text default null,
  p_search text default null,
  p_communes integer[] default null,
  p_id uuid default null,
  p_limit integer default 50,
  p_offset integer default 0)
returns table (
  id uuid, employer_id uuid, employer_name text, employer_verified boolean,
  kind text, title text, category text, paid boolean, pay_amount integer,
  pay_unit text, schedule text, date_start date, date_end date, days smallint,
  start_time time, end_time time, commune_id integer, address text,
  places smallint, accepted_count smallint, skills text[], languages text[],
  description text, status text, created_at timestamptz, is_past boolean,
  distance_km double precision, match integer, matching_cells integer,
  applied boolean)
language sql
stable
set search_path = ''
as $$
  with me as (
    select s.availability, s.skills, c.lat, c.lng
      from public.student_profiles s
      join public.communes c on c.id = s.commune_id
     where s.id = (select auth.uid())
  ),
  base as (
    select p.*, e.name::text as employer_name, e.verified as employer_verified,
           pc.lat as plat, pc.lng as plng,
           (p.schedule = 'once'
             and coalesce(p.date_end, p.date_start) < private.today()) as past,
           private.post_weekdays(p.schedule, p.date_start, p.date_end, p.days) as wd
      from public.posts p
      join public.employer_profiles e on e.id = p.employer_id
      join public.communes pc on pc.id = p.commune_id
     where (p_id is not null and p.id = p_id)
        or (p_id is null
            and p.status = 'open'
            and not (p.schedule = 'once'
                     and coalesce(p.date_end, p.date_start) < private.today())
            and (p_kind is null or p.kind = p_kind)
            and (p_category is null or p.category = p_category)
            and (coalesce(p_search, '') = ''
                 or position(private.fold(p_search) in
                      private.fold(concat_ws(' ', p.title, p.description, e.name))) > 0
                 or p.commune_id = any (coalesce(p_communes, '{}'))))
  ),
  scored as (
    select b.*,
           case when m.lat is null then null
                else private.km(m.lat, m.lng, b.plat, b.plng) end as km,
           av.fit, av.cells,
           private.skills_fit(b.skills, coalesce(m.skills, '{}')) as sk,
           exists (select 1 from public.applications a
                    where a.post_id = b.id and a.student_id = (select auth.uid())) as applied_
      from base b
      left join me m on true
      cross join lateral private.availability(
        b.wd, b.start_time, b.end_time, coalesce(m.availability, 0)) av
  )
  select id, employer_id, employer_name, employer_verified, kind, title::text,
         category, paid, pay_amount, pay_unit, schedule, date_start, date_end,
         days, start_time, end_time, commune_id, address::text, places,
         accepted_count, skills, languages, description::text, status,
         created_at, past, km,
         case when km is null then null else private.match_score(fit, sk, km) end,
         cells, applied_
    from scored
   where (not p_for_you or fit > 0)
     and (p_id is not null or km is null or km <= 30)
   order by case when p_for_you then private.match_score(fit, sk, coalesce(km, 99)) end
              desc nulls last,
            created_at desc
   limit least(greatest(p_limit, 1), 100)
  offset greatest(p_offset, 0)
$$;

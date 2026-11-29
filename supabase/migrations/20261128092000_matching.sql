-- Match % (spec §3), application flow and the functions the app calls.
-- The algorithm mirrors lib/core/matching/match.dart; the parity vectors of
-- test/unit/matching_test.dart are checked against it in supabase/tests/rules.sql.

-- Weekdays a post happens on (bit 0 = Monday).
create or replace function private.post_weekdays(
  p_schedule text, p_start date, p_end date, p_days smallint)
returns integer
language plpgsql
immutable
set search_path = ''
as $$
declare
  n integer;
  bits integer := 0;
begin
  if p_schedule = 'recurring' then
    return p_days;
  end if;
  n := coalesce(p_end, p_start) - p_start + 1;
  if n >= 7 then
    return 127;
  end if;
  for i in 0 .. n - 1 loop
    bits := bits | (1 << (extract(isodow from p_start + i)::integer - 1));
  end loop;
  return bits;
end;
$$;

-- Share of the post's minutes inside the student's free slots, and the grid
-- cells used. Slots: matin 8–12, après-midi 12–17, soir 17–22, nuit 22–6.
create or replace function private.availability(
  p_weekdays integer, p_start time, p_end time, p_grid integer,
  out fit double precision, out cells integer)
language plpgsql
immutable
set search_path = ''
as $$
declare
  s integer := extract(epoch from p_start)::integer / 60;
  e integer := extract(epoch from p_end)::integer / 60;
  slot_a integer[] := array[480, 720, 1020, 1320];
  slot_b integer[] := array[720, 1020, 1320, 1800];
  total integer := 0;
  free integer := 0;
  dd integer;
  ov integer;
  bit integer;
begin
  if e <= s then
    e := e + 1440;
  end if;
  cells := 0;
  for d in 0 .. 6 loop
    continue when p_weekdays & (1 << d) = 0;
    total := total + (e - s);
    for o in -1 .. 1 loop
      dd := ((d + o) % 7 + 7) % 7;
      for sl in 0 .. 3 loop
        ov := least(e, o * 1440 + slot_b[sl + 1]) - greatest(s, o * 1440 + slot_a[sl + 1]);
        bit := 1 << (dd * 4 + sl);
        if ov > 0 and p_grid & bit <> 0 then
          free := free + ov;
          cells := cells | bit;
        end if;
      end loop;
    end loop;
  end loop;
  fit := case when total = 0 then 0 else free::double precision / total end;
end;
$$;

create or replace function private.km(
  a_lat double precision, a_lng double precision,
  b_lat double precision, b_lng double precision)
returns double precision
language sql
immutable
set search_path = ''
as $$
  select 2 * 6371 * asin(sqrt(
    power(sin(radians(b_lat - a_lat) / 2), 2)
    + cos(radians(a_lat)) * cos(radians(b_lat))
      * power(sin(radians(b_lng - a_lng) / 2), 2)))
$$;

create or replace function private.skills_fit(p_required text[], p_owned text[])
returns double precision
language sql
immutable
set search_path = ''
as $$
  select case
    when coalesce(cardinality(p_required), 0) = 0 then 1.0
    else (select count(*) from unnest(p_required) r
           where lower(r) in (select lower(o) from unnest(p_owned) o))::double precision
         / cardinality(p_required)
  end
$$;

create or replace function private.match_score(
  p_fit double precision, p_skills double precision, p_km double precision)
returns integer
language sql
immutable
set search_path = ''
as $$
  select round((100 * (0.5 * p_fit + 0.3 * p_skills
                       + 0.2 * greatest(0, 1 - p_km / 15)))::numeric)::integer
$$;

revoke execute on function private.today(), private.my_role(),
  private.owns_post(uuid), private.applied_to(uuid),
  private.applied_to_my_post(uuid), private.accepted_counterpart(uuid),
  private.post_weekdays(text, date, date, smallint),
  private.availability(integer, time, time, integer),
  private.km(double precision, double precision, double precision, double precision),
  private.skills_fit(text[], text[]),
  private.match_score(double precision, double precision, double precision),
  private.check_new_post(), private.guard_post_update()
  from public, anon;
grant execute on function private.today(), private.my_role(),
  private.owns_post(uuid), private.applied_to(uuid),
  private.applied_to_my_post(uuid), private.accepted_counterpart(uuid),
  private.post_weekdays(text, date, date, smallint),
  private.availability(integer, time, time, integer),
  private.km(double precision, double precision, double precision, double precision),
  private.skills_fit(text[], text[]),
  private.match_score(double precision, double precision, double precision)
  to authenticated;

-- ── Applications: checks on apply, status flow, places ──────────────────
create or replace function private.check_new_application()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.posts;
  s public.student_profiles;
  pc public.communes;
  sc public.communes;
  av record;
begin
  select * into p from public.posts where id = new.post_id for update;
  if not found or p.status <> 'open'
     or (p.schedule = 'once' and coalesce(p.date_end, p.date_start) < private.today()) then
    raise exception 'post_not_open' using errcode = 'P0001';
  end if;
  if p.accepted_count >= p.places then
    raise exception 'post_full' using errcode = 'P0001';
  end if;
  select * into s from public.student_profiles where id = new.student_id;
  if not found or not s.onboarded
     or not exists (select 1 from public.profiles
                     where id = new.student_id and phone is not null) then
    raise exception 'profile_incomplete' using errcode = 'P0001';
  end if;
  select * into pc from public.communes where id = p.commune_id;
  select * into sc from public.communes where id = s.commune_id;
  av := private.availability(
    private.post_weekdays(p.schedule, p.date_start, p.date_end, p.days),
    p.start_time, p.end_time, s.availability);
  new.status := 'sent';
  new.created_at := now();
  new.viewed_at := null;
  new.decided_at := null;
  new.match := private.match_score(
    av.fit, private.skills_fit(p.skills, s.skills),
    private.km(sc.lat, sc.lng, pc.lat, pc.lng));
  return new;
end;
$$;

create trigger applications_check_new
  before insert on public.applications
  for each row execute function private.check_new_application();

-- Employer side: sent → viewed → accepted / declined (sent → decided too).
-- Accepting takes a place; the last place marks the post « Pourvue ».
create or replace function private.on_application_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.posts;
begin
  if new.status = old.status then
    return new;
  end if;
  if not ((old.status = 'sent' and new.status in ('viewed', 'accepted', 'declined'))
       or (old.status = 'viewed' and new.status in ('accepted', 'declined'))) then
    raise exception 'invalid_transition' using errcode = 'P0001';
  end if;
  if new.status = 'viewed' then
    new.viewed_at := now();
  else
    new.decided_at := now();
    new.viewed_at := coalesce(old.viewed_at, now());
  end if;
  if new.status = 'accepted' then
    select * into p from public.posts where id = new.post_id for update;
    if p.status <> 'open' then
      raise exception 'post_not_open' using errcode = 'P0001';
    end if;
    if p.accepted_count >= p.places then
      raise exception 'post_full' using errcode = 'P0001';
    end if;
    update public.posts
       set accepted_count = accepted_count + 1,
           status = case when accepted_count + 1 >= places then 'filled' else status end
     where id = p.id;
  end if;
  return new;
end;
$$;

create trigger applications_on_update
  before update on public.applications
  for each row execute function private.on_application_update();

revoke execute on function private.check_new_application(),
  private.on_application_update() from public, anon, authenticated;

-- ── Functions called by the app (SECURITY INVOKER: RLS applies) ─────────

-- Feed (B4) and post details (B7/B8, p_id set: any post the caller may see).
-- p_search matches title, description and employer name; commune names live
-- in the app, which passes the ids of the communes matching the search.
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
                 or concat_ws(' ', p.title, p.description, e.name) ilike
                    '%' || replace(replace(replace(p_search, '\', '\\'), '%', '\%'), '_', '\_') || '%'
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
   where not p_for_you or fit > 0
   order by case when p_for_you then private.match_score(fit, sk, coalesce(km, 99)) end
              desc nulls last,
            created_at desc
   limit least(greatest(p_limit, 1), 100)
  offset greatest(p_offset, 0)
$$;

-- The student's applications (B10), with what the cards show.
create or replace function public.my_applications()
returns table (
  id uuid, post_id uuid, status text, message text, match smallint,
  created_at timestamptz, decided_at timestamptz, title text, kind text,
  employer_id uuid, employer_name text, employer_verified boolean, paid boolean,
  pay_amount integer, pay_unit text, schedule text, date_start date,
  date_end date, days smallint, start_time time, end_time time,
  commune_id integer, address text, post_status text, is_past boolean)
language sql
stable
set search_path = ''
as $$
  select a.id, a.post_id, a.status, a.message::text, a.match, a.created_at,
         a.decided_at, p.title::text, p.kind, p.employer_id, e.name::text,
         e.verified, p.paid, p.pay_amount, p.pay_unit, p.schedule, p.date_start,
         p.date_end, p.days, p.start_time, p.end_time, p.commune_id,
         p.address::text, p.status,
         (p.schedule = 'once' and coalesce(p.date_end, p.date_start) < private.today())
    from public.applications a
    join public.posts p on p.id = a.post_id
    join public.employer_profiles e on e.id = p.employer_id
   where a.student_id = (select auth.uid())
   order by a.created_at desc
$$;

-- The employer's posts (C4) with applicant counts.
create or replace function public.employer_posts()
returns table (
  id uuid, kind text, title text, category text, paid boolean,
  pay_amount integer, pay_unit text, schedule text, date_start date,
  date_end date, days smallint, start_time time, end_time time,
  commune_id integer, address text, places smallint, accepted_count smallint,
  skills text[], languages text[], description text, status text,
  created_at timestamptz, is_past boolean, applicants integer,
  new_applicants integer)
language sql
stable
set search_path = ''
as $$
  select p.id, p.kind, p.title::text, p.category, p.paid, p.pay_amount,
         p.pay_unit, p.schedule, p.date_start, p.date_end, p.days, p.start_time,
         p.end_time, p.commune_id, p.address::text, p.places, p.accepted_count,
         p.skills, p.languages, p.description::text, p.status, p.created_at,
         (p.schedule = 'once' and coalesce(p.date_end, p.date_start) < private.today()),
         (select count(*) from public.applications a where a.post_id = p.id)::integer,
         (select count(*) from public.applications a
           where a.post_id = p.id and a.status = 'sent')::integer
    from public.posts p
   where p.employer_id = (select auth.uid())
   order by p.created_at desc
$$;

-- Applicants of one of my posts, or of all of them (p_post null).
create or replace function public.post_applicants(p_post uuid default null)
returns table (
  id uuid, post_id uuid, post_title text, student_id uuid, full_name text,
  university text, field_of_study text, study_year text, commune_id integer,
  languages text[], skills text[], bio text, message text, status text,
  match smallint, created_at timestamptz, matching_cells integer, post_skills text[])
language sql
stable
set search_path = ''
as $$
  select a.id, a.post_id, p.title::text, a.student_id, s.full_name::text,
         s.university::text, s.field_of_study::text, s.study_year, s.commune_id,
         s.languages, s.skills, s.bio::text, a.message::text, a.status, a.match,
         a.created_at,
         (private.availability(
            private.post_weekdays(p.schedule, p.date_start, p.date_end, p.days),
            p.start_time, p.end_time, s.availability)).cells,
         p.skills
    from public.applications a
    join public.posts p on p.id = a.post_id
    join public.student_profiles s on s.id = a.student_id
   where p.employer_id = (select auth.uid())
     and (p_post is null or a.post_id = p_post)
   order by a.created_at desc
$$;

-- Name and phone of the other side of an accepted application (D3).
-- Returns nothing before acceptance: RLS hides the phone until then.
create or replace function public.application_contact(p_application uuid)
returns table (name text, phone text)
language sql
stable
set search_path = ''
as $$
  select case when p.employer_id = (select auth.uid())
              then s.full_name::text else e.name::text end,
         pr.phone
    from public.applications a
    join public.posts p on p.id = a.post_id
    join public.employer_profiles e on e.id = p.employer_id
    join public.student_profiles s on s.id = a.student_id
    join public.profiles pr on pr.id = case when p.employer_id = (select auth.uid())
                                            then a.student_id else p.employer_id end
   where a.id = p_application and a.status = 'accepted'
$$;

-- C3 Aperçu: how many students within 10 km are free on these slots.
-- Only a count leaves the function (it reads every student, so it is a
-- definer helper behind an invoker wrapper).
create or replace function private.count_available_students(
  p_commune integer, p_schedule text, p_date_start date, p_date_end date,
  p_days smallint, p_start time, p_end time)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case when (select private.my_role()) is distinct from 'employer' then 0 else (
    select count(*)::integer
      from public.student_profiles s
      join public.communes c on c.id = s.commune_id
      join public.communes pc on pc.id = p_commune
     where s.onboarded
       and private.km(c.lat, c.lng, pc.lat, pc.lng) <= 10
       and (private.availability(
              private.post_weekdays(p_schedule, p_date_start, p_date_end, p_days),
              p_start, p_end, s.availability)).fit > 0) end
$$;

create or replace function public.available_students(
  p_commune integer, p_schedule text, p_date_start date, p_date_end date,
  p_days smallint, p_start time, p_end time)
returns integer
language sql
stable
set search_path = ''
as $$
  select private.count_available_students(
    p_commune, p_schedule, p_date_start, p_date_end, p_days, p_start, p_end)
$$;

-- Account deletion (D2, law 18-07): removes the auth user; everything else
-- follows by cascade (profile, posts, applications).
create or replace function private.delete_user()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  delete from auth.users where id = (select auth.uid());
end;
$$;

create or replace function public.delete_my_account()
returns void
language sql
set search_path = ''
as $$ select private.delete_user() $$;

revoke execute on function private.count_available_students(integer, text, date, date, smallint, time, time),
  private.delete_user() from public, anon;
grant execute on function private.count_available_students(integer, text, date, date, smallint, time, time),
  private.delete_user() to authenticated;

revoke execute on function
  public.feed(text, boolean, text, text, integer[], uuid, integer, integer),
  public.my_applications(), public.employer_posts(), public.post_applicants(uuid),
  public.application_contact(uuid),
  public.available_students(integer, text, date, date, smallint, time, time),
  public.delete_my_account()
  from public, anon;
grant execute on function
  public.feed(text, boolean, text, text, integer[], uuid, integer, integer),
  public.my_applications(), public.employer_posts(), public.post_applicants(uuid),
  public.application_contact(uuid),
  public.available_students(integer, text, date, date, smallint, time, time),
  public.delete_my_account()
  to authenticated;

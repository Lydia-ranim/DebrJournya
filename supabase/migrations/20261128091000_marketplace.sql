-- Student and employer profiles, posts and applications, with the business
-- rules of the spec enforced here (the app only mirrors them):
-- contact details blocked in free text, phone revealed only after
-- acceptance (both ways), pay required on paid posts, unpaid = events by
-- verified employers, 3 open posts per free employer, status flows.

-- ── Free text without contact details (spec F7) ─────────────────────────
-- Same patterns as lib/core/text/contact_guard.dart.
create or replace function public.has_contact_info(t text)
returns boolean
language sql
immutable
parallel safe
set search_path = ''
as $$
  select coalesce(
    translate(t, '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789') ~*
      ('(\+|00)\s*213([\s.-]*[0-9]){8,9}'
       || '|\m0[5-7]([\s.-]*[0-9]){8}(?![0-9])'
       || '|\m0[2-49]([\s.-]*[0-9]){7}(?![0-9])'
       || '|[0-9]{9,}'
       || '|[[:alnum:]._%+-]+@[[:alnum:]-]+\.[[:alpha:]]{2,}'
       || '|https?://|www\.'
       || '|\m[[:alnum:]_-]+\.(com|dz|net|org|fr|io|me|info|biz|co|app|link|ly)\M'
       || '|@[[:alnum:]_.]{2,}'),
    false)
$$;

revoke execute on function public.has_contact_info(text) from public, anon;
grant execute on function public.has_contact_info(text) to authenticated, service_role;

create domain public.safe_text as text
  constraint safe_text_no_contact check (not public.has_contact_info(value));

-- ── Helpers (schema private: not exposed by the API) ────────────────────
create schema if not exists private;
grant usage on schema private to authenticated;

-- "Today" in Algeria, for posts whose date is over.
create or replace function private.today()
returns date
language sql
stable
set search_path = ''
as $$ select (now() at time zone 'Africa/Algiers')::date $$;

create or replace function private.my_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$ select role from public.profiles where id = (select auth.uid()) $$;

-- ── Profiles ────────────────────────────────────────────────────────────
create table public.student_profiles (
  id uuid primary key references public.profiles (id) on delete cascade,
  full_name public.safe_text not null
    check (char_length(btrim(full_name)) between 2 and 60),
  university public.safe_text not null
    check (char_length(btrim(university)) between 1 and 120),
  field_of_study public.safe_text not null
    check (char_length(btrim(field_of_study)) between 1 and 80),
  study_year text not null
    check (study_year in ('l1', 'l2', 'l3', 'm1', 'm2', 'phd', 'other')),
  commune_id integer not null references public.communes (id),
  languages text[] not null default '{}'
    check (languages <@ array['ar', 'fr', 'en', 'ber']),
  bio public.safe_text not null default '' check (char_length(bio) <= 160),
  skills text[] not null default '{}'
    check (cardinality(skills) <= 10
      and char_length(array_to_string(skills, '')) <= 400
      and not public.has_contact_info(array_to_string(skills, ' | '))),
  work_types text[] not null default '{}'
    check (work_types <@ array['part_time', 'full_time', 'contract']),
  -- 7 days × 4 slots: bit = day * 4 + slot (day 0 = Monday; slots matin,
  -- après-midi, soir, nuit). Same layout as lib/core/matching/week_grid.dart.
  availability integer not null default 0
    check (availability between 0 and 268435455),
  onboarded boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index student_profiles_commune_idx on public.student_profiles (commune_id);

create table public.employer_profiles (
  id uuid primary key references public.profiles (id) on delete cascade,
  name public.safe_text not null check (char_length(btrim(name)) between 2 and 60),
  activity text not null
    check (activity in ('food', 'shop', 'association', 'events', 'individual', 'other')),
  commune_id integer not null references public.communes (id),
  address public.safe_text not null
    check (char_length(btrim(address)) between 3 and 120),
  description public.safe_text not null default ''
    check (char_length(description) <= 300),
  -- Set by the team (dashboard) until the C2 verification screen exists.
  verified boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index employer_profiles_commune_idx on public.employer_profiles (commune_id);

-- ── Posts ───────────────────────────────────────────────────────────────
create table public.posts (
  id uuid primary key default gen_random_uuid(),
  employer_id uuid not null references public.employer_profiles (id) on delete cascade,
  kind text not null check (kind in ('job', 'mission', 'event')),
  title public.safe_text not null check (char_length(btrim(title)) between 3 and 80),
  category text not null
    check (category in ('service', 'events', 'tutoring', 'sales', 'other')),
  paid boolean not null,
  pay_amount integer check (pay_amount between 1 and 10000000),
  pay_unit text check (pay_unit in ('hour', 'day', 'service', 'month')),
  schedule text not null check (schedule in ('once', 'recurring')),
  date_start date,
  date_end date,
  -- Recurring days, bit 0 = Monday … bit 6 = Sunday.
  days smallint not null default 0 check (days between 0 and 127),
  start_time time not null,
  end_time time not null, -- before start_time = runs past midnight
  commune_id integer not null references public.communes (id),
  address public.safe_text not null
    check (char_length(btrim(address)) between 3 and 120),
  places smallint not null check (places between 1 and 50),
  skills text[] not null default '{}'
    check (cardinality(skills) <= 10
      and char_length(array_to_string(skills, '')) <= 400
      and not public.has_contact_info(array_to_string(skills, ' | '))),
  languages text[] not null default '{}'
    check (languages <@ array['ar', 'fr', 'en', 'ber']),
  description public.safe_text not null
    check (char_length(btrim(description)) between 10 and 1000),
  status text not null default 'open' check (status in ('open', 'filled', 'closed')),
  accepted_count smallint not null default 0 check (accepted_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint posts_pay check (
    (paid and pay_amount is not null and pay_unit is not null)
    or (not paid and pay_amount is null and pay_unit is null)),
  constraint posts_unpaid_events_only check (paid or kind = 'event'),
  constraint posts_schedule check (
    (schedule = 'once' and date_start is not null and days = 0
      and (date_end is null or date_end between date_start and date_start + 60))
    or (schedule = 'recurring' and days > 0 and date_start is null and date_end is null)),
  constraint posts_times check (start_time <> end_time)
);
create index posts_employer_idx on public.posts (employer_id);
create index posts_commune_idx on public.posts (commune_id);
create index posts_open_idx on public.posts (created_at desc) where status = 'open';

-- ── Applications ────────────────────────────────────────────────────────
create table public.applications (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts (id) on delete cascade,
  student_id uuid not null references public.student_profiles (id) on delete cascade,
  message public.safe_text not null default '' check (char_length(message) <= 300),
  status text not null default 'sent'
    check (status in ('sent', 'viewed', 'accepted', 'declined')),
  -- Match % when the student applied (C6 sorts by it).
  match smallint not null default 0 check (match between 0 and 100),
  created_at timestamptz not null default now(),
  viewed_at timestamptz,
  decided_at timestamptz,
  constraint applications_once unique (post_id, student_id)
);
create index applications_student_idx on public.applications (student_id);

-- ── Visibility helpers (definer: they read across RLS, avoiding policy loops)
create or replace function private.owns_post(p_post uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.posts
                  where id = p_post and employer_id = (select auth.uid()))
$$;

create or replace function private.applied_to(p_post uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.applications
                  where post_id = p_post and student_id = (select auth.uid()))
$$;

create or replace function private.applied_to_my_post(p_student uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.applications a
      join public.posts p on p.id = a.post_id
     where a.student_id = p_student and p.employer_id = (select auth.uid()))
$$;

-- True when an accepted application links the caller and [p_user] (either
-- side): that is when phone numbers become visible (spec F7, D3).
create or replace function private.accepted_counterpart(p_user uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.applications a
      join public.posts p on p.id = a.post_id
     where a.status = 'accepted'
       and ((a.student_id = (select auth.uid()) and p.employer_id = p_user)
         or (p.employer_id = (select auth.uid()) and a.student_id = p_user)))
$$;

-- ── Row level security ──────────────────────────────────────────────────
alter table public.student_profiles enable row level security;
alter table public.employer_profiles enable row level security;
alter table public.posts enable row level security;
alter table public.applications enable row level security;

create policy student_profiles_select on public.student_profiles
  for select to authenticated
  using (id = (select auth.uid()) or private.applied_to_my_post(id));
create policy student_profiles_insert on public.student_profiles
  for insert to authenticated
  with check (id = (select auth.uid()) and (select private.my_role()) = 'student');
create policy student_profiles_update on public.student_profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy employer_profiles_select on public.employer_profiles
  for select to authenticated using (true);
create policy employer_profiles_insert on public.employer_profiles
  for insert to authenticated
  with check (id = (select auth.uid()) and (select private.my_role()) = 'employer');
create policy employer_profiles_update on public.employer_profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy posts_select on public.posts
  for select to authenticated
  using (status = 'open' or employer_id = (select auth.uid()) or private.applied_to(id));
create policy posts_insert on public.posts
  for insert to authenticated
  with check (employer_id = (select auth.uid()));
create policy posts_update on public.posts
  for update to authenticated
  using (employer_id = (select auth.uid()))
  with check (employer_id = (select auth.uid()));

create policy applications_select on public.applications
  for select to authenticated
  using (student_id = (select auth.uid()) or private.owns_post(post_id));
create policy applications_insert on public.applications
  for insert to authenticated
  with check (student_id = (select auth.uid()));
create policy applications_update on public.applications
  for update to authenticated
  using (private.owns_post(post_id)) with check (private.owns_post(post_id));

-- Phones: own row, or the other side of an accepted application.
drop policy profiles_select_own on public.profiles;
create policy profiles_select on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id or private.accepted_counterpart(id));

-- ── Privileges (column level: system columns stay out of reach) ─────────
revoke all on public.student_profiles, public.employer_profiles,
  public.posts, public.applications from anon, authenticated;

grant select on public.student_profiles to authenticated;
grant insert (id, full_name, university, field_of_study, study_year, commune_id,
  languages, bio, skills, work_types, availability, onboarded)
  on public.student_profiles to authenticated;
grant update (full_name, university, field_of_study, study_year, commune_id,
  languages, bio, skills, work_types, availability, onboarded)
  on public.student_profiles to authenticated;

grant select on public.employer_profiles to authenticated;
grant insert (id, name, activity, commune_id, address, description)
  on public.employer_profiles to authenticated;
grant update (name, activity, commune_id, address, description)
  on public.employer_profiles to authenticated;

grant select on public.posts to authenticated;
grant insert (employer_id, kind, title, category, paid, pay_amount, pay_unit,
  schedule, date_start, date_end, days, start_time, end_time, commune_id,
  address, places, skills, languages, description)
  on public.posts to authenticated;
grant update (status) on public.posts to authenticated;

grant select on public.applications to authenticated;
grant insert (post_id, student_id, message) on public.applications to authenticated;
grant update (status) on public.applications to authenticated;

-- ── Triggers ────────────────────────────────────────────────────────────
create trigger student_profiles_touch_updated_at
  before update on public.student_profiles
  for each row execute function public.touch_updated_at();
create trigger employer_profiles_touch_updated_at
  before update on public.employer_profiles
  for each row execute function public.touch_updated_at();

-- New post: unpaid needs a verified employer; at most 3 open, current posts.
create or replace function private.check_new_post()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_verified boolean;
  v_open integer;
begin
  select verified into v_verified
    from public.employer_profiles where id = new.employer_id;
  if not found then
    raise exception 'employer_profile_missing' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.profiles
                  where id = new.employer_id and phone is not null) then
    raise exception 'profile_incomplete' using errcode = 'P0001';
  end if;
  if not new.paid and not v_verified then
    raise exception 'unpaid_needs_verification' using errcode = 'P0001';
  end if;
  if new.schedule = 'once'
     and coalesce(new.date_end, new.date_start) < private.today() then
    raise exception 'post_in_past' using errcode = 'P0001';
  end if;
  perform pg_advisory_xact_lock(hashtext(new.employer_id::text));
  select count(*) into v_open
    from public.posts
   where employer_id = new.employer_id
     and status = 'open'
     and not (schedule = 'once'
              and coalesce(date_end, date_start) < private.today());
  if v_open >= 3 then
    raise exception 'post_limit_reached' using errcode = 'P0001';
  end if;
  new.status := 'open';
  new.accepted_count := 0;
  return new;
end;
$$;

create trigger posts_check_new
  before insert on public.posts
  for each row execute function private.check_new_post();

-- Users may only close a post; « filled » is set when the last place is taken.
create or replace function private.guard_post_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if pg_trigger_depth() = 1 and new.status is distinct from old.status
     and not (new.status = 'closed' and old.status in ('open', 'filled')) then
    raise exception 'invalid_transition' using errcode = 'P0001';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger posts_guard_update
  before update on public.posts
  for each row execute function private.guard_post_update();

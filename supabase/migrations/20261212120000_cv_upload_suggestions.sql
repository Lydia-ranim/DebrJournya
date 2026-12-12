-- (user, 2026-12-12) Two features, see CLAUDE.md §9:
--
-- 1. « CV importé »: besides the CV drawn on the phone (F6), a student may
--    upload their own PDF and join it to an application. It lives in the
--    private Storage bucket `cvs` at `<student id>/cv.pdf`; the student
--    reads and writes only their own, and an employer may read it only while
--    an application to one of their posts joined it (`applications.cv_file`).
--    The file is shared as the student made it (the app warns them that any
--    contact details in it go with it).
--
-- 2. C8 « Candidats suggérés »: for one of their open posts, an employer
--    sees onboarded students within 30 km (`feedMaxKm`) who are free on the
--    post's slots and have not applied yet, best match first, and may invite
--    them (`invitations`). Students can leave the list (« Visible par les
--    employeurs », on by default). The list shows a first name + initial,
--    studies, commune and match: never the full name, phone or exact place.

-- ── Student profile: uploaded CV + visibility ───────────────────────────
alter table public.student_profiles
  add column cv_file_name text
    constraint student_profiles_cv_file_name
    check (cv_file_name is null or char_length(cv_file_name) between 1 and 120),
  add column visible_to_employers boolean not null default true;

grant insert (cv_file_name, visible_to_employers),
      update (cv_file_name, visible_to_employers)
  on public.student_profiles to authenticated;

-- ── Applications: the uploaded CV joined (instead of the drawn one) ──────
alter table public.applications
  add column cv_file boolean not null default false,
  add constraint applications_cv_one check (not (cv_file and cv_language is not null));

grant insert (post_id, student_id, message, cv_language, cv_file)
  on public.applications to authenticated;

-- A CV file can only be joined by a student who uploaded one.
create or replace function private.check_application_cv_file()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.cv_file and not exists (
       select 1 from public.student_profiles
        where id = new.student_id and cv_file_name is not null) then
    raise exception 'cv_file_missing' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

create trigger applications_check_cv_file
  before insert on public.applications
  for each row execute function private.check_application_cv_file();

-- ── Storage bucket and its rules ────────────────────────────────────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cvs', 'cvs', false, 5242880, '{application/pdf}')
on conflict (id) do nothing;

-- True when the caller is an employer who received an application from
-- [p_student] (a folder name) with the CV file joined.
create or replace function private.cv_file_joined(p_student text)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.applications a
      join public.posts p on p.id = a.post_id
     where a.student_id::text = p_student
       and a.cv_file
       and p.employer_id = (select auth.uid()))
$$;

create policy cvs_select on storage.objects
  for select to authenticated
  using (bucket_id = 'cvs'
         and ((storage.foldername(name))[1] = (select auth.uid())::text
              or private.cv_file_joined((storage.foldername(name))[1])));
create policy cvs_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'cvs'
              and (storage.foldername(name))[1] = (select auth.uid())::text
              and (select private.my_role()) = 'student');
create policy cvs_update on storage.objects
  for update to authenticated
  using (bucket_id = 'cvs' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'cvs' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy cvs_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'cvs' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- ── C6 / C7: the same rows as before, plus whether the CV file is joined ─
drop function public.post_applicants(uuid);
create function public.post_applicants(p_post uuid default null)
returns table (
  id uuid, post_id uuid, post_title text, student_id uuid, full_name text,
  university text, field_of_study text, study_year text, commune_id integer,
  languages text[], skills text[], bio text, message text, status text,
  match smallint, created_at timestamptz, matching_cells integer, post_skills text[],
  cv_language text, cv_file boolean)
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
         p.skills,
         a.cv_language,
         a.cv_file
    from public.applications a
    join public.posts p on p.id = a.post_id
    join public.student_profiles s on s.id = a.student_id
   where p.employer_id = (select auth.uid())
     and (p_post is null or a.post_id = p_post)
   order by a.created_at desc
$$;

revoke execute on function public.post_applicants(uuid) from public, anon;
grant execute on function public.post_applicants(uuid) to authenticated;

-- ── C8: suggestions and invitations ─────────────────────────────────────
create table public.invitations (
  post_id uuid not null references public.posts (id) on delete cascade,
  student_id uuid not null references public.student_profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, student_id)
);
create index invitations_student_idx on public.invitations (student_id);

-- Students the caller may see in C8 for [p_post] (their own open post):
-- visible, onboarded, ≤ 30 km, free on some of its slots, not applied yet.
create or replace function private.post_suggestions(p_post uuid)
returns table (
  student_id uuid, short_name text, field_of_study text, study_year text,
  commune_id integer, match integer, matching_cells integer, invited boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with p as (
    select p.*, c.lat, c.lng,
           private.post_weekdays(p.schedule, p.date_start, p.date_end, p.days) as wd
      from public.posts p
      join public.communes c on c.id = p.commune_id
     where p.id = p_post
       and p.employer_id = (select auth.uid())
       and p.status = 'open'
       and not (p.schedule = 'once'
                and coalesce(p.date_end, p.date_start) < private.today())
  ),
  s as (
    select s.id, s.full_name, s.field_of_study, s.study_year, s.commune_id,
           private.availability(p.wd, p.start_time, p.end_time, s.availability) as av,
           private.skills_fit(p.skills, s.skills) as sk,
           private.km(c.lat, c.lng, p.lat, p.lng) as km
      from p
      join public.student_profiles s on s.onboarded and s.visible_to_employers
      join public.communes c on c.id = s.commune_id
     where not exists (select 1 from public.applications a
                        where a.post_id = p.id and a.student_id = s.id)
  )
  select s.id,
         -- « Lina B. »: first name + the last word's initial (C6's shortName).
         case when trim(s.full_name::text) ~ '\s'
              then split_part(trim(s.full_name::text), ' ', 1) || ' '
                   || upper(left(regexp_replace(trim(s.full_name::text), '^.*\s+', ''), 1)) || '.'
              else trim(s.full_name::text) end,
         s.field_of_study::text, s.study_year, s.commune_id,
         private.match_score((s.av).fit, s.sk, s.km),
         (s.av).cells,
         exists (select 1 from public.invitations i
                  where i.post_id = p_post and i.student_id = s.id)
    from s
   where s.km <= 30 and (s.av).fit > 0
   order by 6 desc, s.km
   limit 30
$$;

create or replace function public.post_suggestions(p_post uuid)
returns table (
  student_id uuid, short_name text, field_of_study text, study_year text,
  commune_id integer, match integer, matching_cells integer, invited boolean)
language sql
stable
set search_path = ''
as $$ select * from private.post_suggestions(p_post) $$;

-- An invitation is allowed only for a student C8 shows for that post.
create or replace function private.can_invite(p_post uuid, p_student uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from private.post_suggestions(p_post) x
                  where x.student_id = p_student)
$$;

alter table public.invitations enable row level security;
create policy invitations_select on public.invitations
  for select to authenticated
  using (student_id = (select auth.uid()) or private.owns_post(post_id));
create policy invitations_insert on public.invitations
  for insert to authenticated
  with check (private.owns_post(post_id) and private.can_invite(post_id, student_id));

revoke all on public.invitations from anon, authenticated;
grant select on public.invitations to authenticated;
grant insert (post_id, student_id) on public.invitations to authenticated;

-- B10 « Invitations »: the open posts the student was invited to and has
-- not applied to yet, newest first.
create or replace function public.my_invitations()
returns table (
  post_id uuid, title text, kind text, employer_name text,
  employer_verified boolean, commune_id integer, created_at timestamptz)
language sql
stable
set search_path = ''
as $$
  select p.id, p.title::text, p.kind, e.name::text, e.verified, p.commune_id, i.created_at
    from public.invitations i
    join public.posts p on p.id = i.post_id
    join public.employer_profiles e on e.id = p.employer_id
   where i.student_id = (select auth.uid())
     and p.status = 'open'
     and not (p.schedule = 'once' and coalesce(p.date_end, p.date_start) < private.today())
     and not exists (select 1 from public.applications a
                      where a.post_id = p.id and a.student_id = i.student_id)
   order by i.created_at desc
$$;

revoke execute on function private.check_application_cv_file(),
  private.cv_file_joined(text), private.post_suggestions(uuid),
  private.can_invite(uuid, uuid)
  from public, anon;
grant execute on function private.cv_file_joined(text), private.post_suggestions(uuid),
  private.can_invite(uuid, uuid)
  to authenticated;
revoke execute on function public.post_suggestions(uuid), public.my_invitations()
  from public, anon;
grant execute on function public.post_suggestions(uuid), public.my_invitations()
  to authenticated;

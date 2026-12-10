-- F6: « CV joint ». An application records the language of the CV the
-- student joined (null = no CV). The CV itself is never stored: each phone
-- draws it from data its user can already read (CLAUDE.md §3: the CV is made
-- on the phone). The employer's copy has no phone or e-mail.

alter table public.applications
  add column cv_language text
  constraint applications_cv_language check (cv_language in ('fr', 'ar'));

-- Set when applying, never changed afterwards (update stays status only).
grant insert (post_id, student_id, message, cv_language)
  on public.applications to authenticated;

-- C6 / C7: the same rows as before, plus the CV language.
drop function public.post_applicants(uuid);
create function public.post_applicants(p_post uuid default null)
returns table (
  id uuid, post_id uuid, post_title text, student_id uuid, full_name text,
  university text, field_of_study text, study_year text, commune_id integer,
  languages text[], skills text[], bio text, message text, status text,
  match smallint, created_at timestamptz, matching_cells integer, post_skills text[],
  cv_language text)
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
         a.cv_language
    from public.applications a
    join public.posts p on p.id = a.post_id
    join public.student_profiles s on s.id = a.student_id
   where p.employer_id = (select auth.uid())
     and (p_post is null or a.post_id = p_post)
   order by a.created_at desc
$$;

revoke execute on function public.post_applicants(uuid) from public, anon;
grant execute on function public.post_applicants(uuid) to authenticated;

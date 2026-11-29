-- Fixes found while testing wave 1 against the live schema:
-- 1. numbers dressed up (0661/23/45/67, 661 23 45 67, 0 6 6 1 …) got past
--    the contact check (spec F7), and dates with times were refused;
-- 2. the feed search was accent-sensitive (« cafe » missed « Café »);
-- 3. the place of an accepted student who deletes their account stayed taken.

-- Same steps as lib/core/text/contact_guard.dart: western digits, invisible
-- characters dropped, dates and times blanked, then the patterns.
create or replace function public.has_contact_info(t text)
returns boolean
language sql
immutable
parallel safe
set search_path = ''
as $$
  select coalesce(
    regexp_replace(
      translate(t,
        '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹０１２３４５６７８９'
          || E'\u200b\u200c\u200d\u200e\u200f\u202a\u202b\u202c\u202d\u202e'
          || E'\u2060\u2061\u2062\u2063\u2064\u2065\u2066\u2067\u2068\u2069\ufeff',
        '012345678901234567890123456789'),
      '(?<![0-9])[0-3]?[0-9]([/.-])[01]?[0-9]\1(?:20)[0-9][0-9](?![0-9]|[/.-][0-9])'
        || '|(?<![0-9])[0-2]?[0-9]\s?[:hH]\s?[0-5][0-9](?![0-9])',
      ' x ', 'g')
    -- S = what may stand between two digits of a number.
    ~* (replace('(\+|00)S*213(S*[0-9]){8,9}'
       || '|(?<![0-9])0S{0,3}[5-7](S{0,3}[0-9]){8}(?![0-9])'
       || '|(?<![0-9])0S{0,3}[2-49](S{0,3}[0-9]){7}(?![0-9])'
       || '|(?<![0-9])[5-7][0-9][0-9](S{1,3}[0-9][0-9]){3}(?![0-9])'
       || '|(?<![0-9])[5-7](S{1,3}[0-9]){8}(?![0-9])',
          'S', '(?:[\s' || E'\u00a0' || '._/()|*•·–—-]|,(?!\s))')
       || '|[0-9]{9,}'
       || '|[[:alnum:]._%+-]+@[[:alnum:]-]+\.[[:alpha:]]{2,}'
       || '|https?://|www\.'
       || '|\m[[:alnum:]_-]+\.(com|dz|net|org|fr|io|me|info|biz|co|app|link|ly)\M'
       || '|@[[:alnum:]_.]{2,}'),
    false)
$$;

-- Search text without case, accents or Arabic letter variants: same table as
-- lib/core/text/fold.dart.
create or replace function private.fold(t text)
returns text
language sql
immutable
parallel safe
set search_path = ''
as $$
  select btrim(regexp_replace(
    translate(lower(t),
      'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæأإآةى-''’·',
      'aaaaaaceeeeiiiinooooouuuuyyoaاااهي    '),
    '\s+', ' ', 'g'))
$$;
revoke execute on function private.fold(text) from public, anon;
grant execute on function private.fold(text) to authenticated;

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
   where not p_for_you or fit > 0
   order by case when p_for_you then private.match_score(fit, sk, coalesce(km, 99)) end
              desc nulls last,
            created_at desc
   limit least(greatest(p_limit, 1), 100)
  offset greatest(p_offset, 0)
$$;

-- The place of an accepted student whose application goes away (account
-- deleted) is free again; a post that was full opens again.
create or replace function private.on_application_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.status = 'accepted' then
    update public.posts
       set accepted_count = greatest(accepted_count - 1, 0),
           status = case when status = 'filled' then 'open' else status end
     where id = old.post_id;
  end if;
  return null;
end;
$$;
revoke execute on function private.on_application_delete() from public, anon, authenticated;

create trigger applications_on_delete
  after delete on public.applications
  for each row execute function private.on_application_delete();

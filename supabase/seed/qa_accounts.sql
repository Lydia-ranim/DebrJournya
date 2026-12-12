-- QA accounts for testing the main features on the live project (user, 2026-12-12).
--
-- Every account signs in with the same QA password. The repo is public, so it is NOT in this
-- file: ask Moussab, replace every <QA_PASSWORD> before running, and never commit it.
-- Fake people, fake phones; the accounts are marked raw_user_meta_data.qa = true.
-- Safe to run again: fixed ids, existing rows are skipped. One-date events are dated from
-- the day the file is run.
--
-- | Account (…@debrjournya.test) | Role     | State                                              |
-- |------------------------------|----------|----------------------------------------------------|
-- | qa.cafe                      | employer | « QA Café Bab Ezzouar », 3 open posts (at the limit) |
-- | qa.librairie                 | employer | « QA Librairie Hydra », 1 post, 3 applicants       |
-- | qa.asso                      | employer | « QA Association Kouba », verified: unpaid event   |
-- | qa.employeur.neuf            | employer | no company yet → C1                                |
-- | qa.amina                     | student  | Bab Ezzouar, service; sent + accepted              |
-- | qa.karim                     | student  | Hydra, tutoring; viewed + invited by the café      |
-- | qa.sofia                     | student  | Kouba, events; accepted + refused                  |
-- | qa.etudiant.neuf             | student  | role chosen, no profile → B1                       |
--
-- Remove everything (users → profiles → businesses → posts → applications):
--   delete from auth.users where raw_user_meta_data ->> 'qa' = 'true';

begin;

do $$
begin
  if '<QA_PASSWORD>' = '<' || 'QA_PASSWORD>' then
    raise exception 'Replace <QA_PASSWORD> with the QA password before running this file.';
  end if;
end $$;

-- ── Accounts (the sign-up trigger creates their profiles rows) ──────────────
with v(id, email) as (values
  ('9a000000-0000-4000-8000-000000000201'::uuid, 'qa.cafe@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000202'::uuid, 'qa.librairie@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000203'::uuid, 'qa.asso@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000204'::uuid, 'qa.employeur.neuf@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000101'::uuid, 'qa.amina@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000102'::uuid, 'qa.karim@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000103'::uuid, 'qa.sofia@debrjournya.test'),
  ('9a000000-0000-4000-8000-000000000104'::uuid, 'qa.etudiant.neuf@debrjournya.test')
), u as (
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
                          raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token,
                          email_change_token_new, email_change, email_change_token_current,
                          phone_change, phone_change_token, reauthentication_token, created_at, updated_at)
  select v.id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', v.email,
         extensions.crypt('<QA_PASSWORD>', extensions.gen_salt('bf')), now(),
         '{"provider":"email","providers":["email"]}', '{"qa":true}',
         '', '', '', '', '', '', '', '', now(), now()
    from v
  on conflict (id) do nothing
  returning id, email
)
insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at,
                             created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text, 'email',
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       now(), now(), now()
  from u;

update public.profiles p
   set role = v.role, phone = v.phone, locale = 'fr'
  from (values
    ('9a000000-0000-4000-8000-000000000201'::uuid, 'employer', '+213550000201'),
    ('9a000000-0000-4000-8000-000000000202'::uuid, 'employer', '+213550000202'),
    ('9a000000-0000-4000-8000-000000000203'::uuid, 'employer', '+213550000203'),
    ('9a000000-0000-4000-8000-000000000204'::uuid, 'employer', '+213550000204'),
    ('9a000000-0000-4000-8000-000000000101'::uuid, 'student',  '+213660000101'),
    ('9a000000-0000-4000-8000-000000000102'::uuid, 'student',  '+213660000102'),
    ('9a000000-0000-4000-8000-000000000103'::uuid, 'student',  '+213660000103'),
    ('9a000000-0000-4000-8000-000000000104'::uuid, 'student',  '+213660000104')
  ) as v(id, role, phone)
 where p.id = v.id and p.role is null;

-- ── Businesses (communes: assets/data/communes.json; 558 Bab Ezzouar, 589 Hydra, 591 Kouba)
insert into public.employer_profiles (id, name, activity, commune_id, address, description, verified)
values
  ('9a000000-0000-4000-8000-000000000201', 'QA Café Bab Ezzouar', 'food', 558,
   'Cité 5 Juillet, Bab Ezzouar', 'Café de test pour l''équipe (QA).', false),
  ('9a000000-0000-4000-8000-000000000202', 'QA Librairie Hydra', 'shop', 589,
   'Rue des Frères Ouaddek, Hydra', 'Librairie de test pour l''équipe (QA).', false),
  -- Verified: may post unpaid events (CLAUDE.md §3).
  ('9a000000-0000-4000-8000-000000000203', 'QA Association Kouba', 'association', 591,
   'Avenue de l''Indépendance, Kouba', 'Association de test pour l''équipe (QA).', true)
on conflict (id) do nothing;

-- ── Students (availability: cell = day × 4 + slot, Monday = 0, morning = 0) ──
insert into public.student_profiles (id, full_name, university, field_of_study, study_year, commune_id,
                                     languages, bio, skills, work_types, availability, onboarded)
values
  -- Afternoons and evenings, every day.
  ('9a000000-0000-4000-8000-000000000101', 'Amina Qa', 'usthb', 'cs', 'l3', 558,
   '{ar,fr}', 'Étudiante de test (QA).', '{service,barista,cashier}', '{part_time}', 107374182, true),
  -- Evenings, every day.
  ('9a000000-0000-4000-8000-000000000102', 'Karim Qa', 'alger1', 'math', 'm1', 589,
   '{ar,fr,en}', 'Étudiant de test (QA).', '{tutoring,math,english,sales}', '{part_time}', 71582788, true),
  -- Weekends all day, and every afternoon.
  ('9a000000-0000-4000-8000-000000000103', 'Sofia Qa', 'alger2', 'english', 'l2', 591,
   '{ar,fr,en}', 'Étudiante de test (QA).', '{reception,logistics,animation,service}', '{part_time,contract}',
   124920354, true)
on conflict (id) do nothing;

-- ── Posts (days: bit 0 = Monday … bit 6 = Sunday) ────────────────────────────
insert into public.posts (id, employer_id, kind, title, category, paid, pay_amount, pay_unit,
                          schedule, date_start, date_end, days, start_time, end_time,
                          commune_id, address, places, skills, languages, description)
select v.*
  from (values
    -- QA Café: three open posts, so « Publier » shows the 3-post limit.
    ('9a000000-0000-4000-8000-000000000301'::uuid, '9a000000-0000-4000-8000-000000000201'::uuid,
     'job', 'QA Barista du soir', 'service', true, 300, 'hour',
     'recurring', null::date, null::date, 10::smallint, '17:00'::time, '21:00'::time,
     558, 'Cité 5 Juillet, Bab Ezzouar', 2::smallint, '{barista,service}'::text[], '{ar,fr}'::text[],
     'Préparer les boissons le mardi et le jeudi soir.'),
    ('9a000000-0000-4000-8000-000000000302', '9a000000-0000-4000-8000-000000000201',
     'mission', 'QA Serveur·se le week-end', 'service', true, 1800, 'day',
     'recurring', null, null, 96, '12:00', '18:00',
     558, 'Cité 5 Juillet, Bab Ezzouar', 2, '{service,cashier}', '{ar,fr}',
     'Service en salle le samedi et le dimanche après-midi.'),
    ('9a000000-0000-4000-8000-000000000303', '9a000000-0000-4000-8000-000000000201',
     'mission', 'QA Plonge le vendredi', 'service', true, 1500, 'day',
     'recurring', null, null, 16, '12:00', '16:00',
     558, 'Cité 5 Juillet, Bab Ezzouar', 1, '{dishwashing}', '{ar}', ''),
    -- QA Librairie: one post, several applicants.
    ('9a000000-0000-4000-8000-000000000311', '9a000000-0000-4000-8000-000000000202',
     'job', 'QA Vendeur·se en librairie', 'sales', true, 25000, 'month',
     'recurring', null, null, 5, '17:00', '21:00',
     589, 'Rue des Frères Ouaddek, Hydra', 2, '{sales,cashier}', '{ar,fr}',
     'Conseil et caisse, lundi et mercredi soir.'),
    -- QA Association (verified): unpaid volunteering + a paid event.
    ('9a000000-0000-4000-8000-000000000321', '9a000000-0000-4000-8000-000000000203',
     'event', 'QA Collecte solidaire', 'events', false, null, null,
     'once', current_date + 9, null, 0, '14:00', '17:00',
     591, 'Avenue de l''Indépendance, Kouba', 5, '{logistics,reception}', '{ar,fr}',
     'Accueillir les donateurs et trier les dons. Attestation de bénévolat.'),
    ('9a000000-0000-4000-8000-000000000322', '9a000000-0000-4000-8000-000000000203',
     'event', 'QA Accueil au salon', 'events', true, 2000, 'day',
     'once', current_date + 16, current_date + 17, 0, '13:00', '18:00',
     591, 'Avenue de l''Indépendance, Kouba', 3, '{reception,host}', '{ar,fr,en}',
     'Orienter les visiteurs pendant les deux jours du salon.')
  ) as v(id, employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
         date_start, date_end, days, start_time, end_time, commune_id, address, places,
         skills, languages, description)
 where not exists (select 1 from public.posts p where p.id = v.id);

-- ── Applications, made as each student (so the match is computed as in the app) ──
set local role authenticated;

select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000101","role":"authenticated"}', true);
insert into public.applications (post_id, student_id, message, cv_language)
select v.post, '9a000000-0000-4000-8000-000000000101', v.msg, 'fr'
  from (values
    ('9a000000-0000-4000-8000-000000000301'::uuid, 'Bonjour, je suis libre le mardi et le jeudi soir.'),
    ('9a000000-0000-4000-8000-000000000311'::uuid, '')
  ) as v(post, msg)
 where not exists (select 1 from public.applications a
                    where a.post_id = v.post and a.student_id = '9a000000-0000-4000-8000-000000000101');

select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000102","role":"authenticated"}', true);
insert into public.applications (post_id, student_id, message)
select '9a000000-0000-4000-8000-000000000311', '9a000000-0000-4000-8000-000000000102', 'Disponible le soir.'
 where not exists (select 1 from public.applications a
                    where a.post_id = '9a000000-0000-4000-8000-000000000311'
                      and a.student_id = '9a000000-0000-4000-8000-000000000102');

select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000103","role":"authenticated"}', true);
insert into public.applications (post_id, student_id, message, cv_language)
select v.post, '9a000000-0000-4000-8000-000000000103', v.msg, 'fr'
  from (values
    ('9a000000-0000-4000-8000-000000000302'::uuid, 'Je travaille déjà le week-end, motivée.'),
    ('9a000000-0000-4000-8000-000000000321'::uuid, ''),
    ('9a000000-0000-4000-8000-000000000311'::uuid, '')
  ) as v(post, msg)
 where not exists (select 1 from public.applications a
                    where a.post_id = v.post and a.student_id = '9a000000-0000-4000-8000-000000000103');

-- ── Decisions, made as each employer (viewed first, as the app does) ──────────
-- Librairie: Amina accepted, Karim viewed, Sofia still « Envoyée ».
select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000202","role":"authenticated"}', true);
update public.applications set status = 'viewed'
 where post_id = '9a000000-0000-4000-8000-000000000311' and status = 'sent'
   and student_id in ('9a000000-0000-4000-8000-000000000101', '9a000000-0000-4000-8000-000000000102');
update public.applications set status = 'accepted'
 where post_id = '9a000000-0000-4000-8000-000000000311' and status = 'viewed'
   and student_id = '9a000000-0000-4000-8000-000000000101';

-- Café: Sofia accepted for the week-end; Amina's barista application stays « Envoyée ».
select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000201","role":"authenticated"}', true);
update public.applications set status = 'viewed'
 where post_id = '9a000000-0000-4000-8000-000000000302' and status = 'sent'
   and student_id = '9a000000-0000-4000-8000-000000000103';
update public.applications set status = 'accepted'
 where post_id = '9a000000-0000-4000-8000-000000000302' and status = 'viewed'
   and student_id = '9a000000-0000-4000-8000-000000000103';

-- Association: Sofia refused for the collecte.
select set_config('request.jwt.claims',
  '{"sub":"9a000000-0000-4000-8000-000000000203","role":"authenticated"}', true);
update public.applications set status = 'viewed'
 where post_id = '9a000000-0000-4000-8000-000000000321' and status = 'sent'
   and student_id = '9a000000-0000-4000-8000-000000000103';
update public.applications set status = 'declined'
 where post_id = '9a000000-0000-4000-8000-000000000321' and status = 'viewed'
   and student_id = '9a000000-0000-4000-8000-000000000103';

reset role;

-- ── Invitation: the café invites Karim to the barista job (C8 → B10 « Invitations ») ──
insert into public.invitations (post_id, student_id)
values ('9a000000-0000-4000-8000-000000000301', '9a000000-0000-4000-8000-000000000102')
on conflict do nothing;

commit;

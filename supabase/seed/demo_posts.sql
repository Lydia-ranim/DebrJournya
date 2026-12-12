-- Demo offers for the live project (user, 2026-12-12): 4 demo employers around
-- Algiers and 11 posts, so the feed is not empty while real employers sign up.
--
-- The demo accounts cannot sign in (no password, address in .invalid), so
-- nobody can accept an application on them and their phones are never shown.
-- They are marked raw_user_meta_data.demo = true.
--
-- Safe to run again: fixed ids, existing rows are skipped. Single-date posts
-- are dated from the day the file is run (they leave the feed once past).
--
-- Remove everything (users → profiles → businesses → posts → applications):
--   delete from auth.users where raw_user_meta_data ->> 'demo' = 'true';

begin;

-- ── Accounts (the sign-up trigger creates their profiles rows) ─────────────
insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
                        confirmation_token, recovery_token, email_change_token_new,
                        email_change, created_at, updated_at)
select v.id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       v.email, '', now(), '{"provider":"email","providers":["email"]}',
       '{"demo":true}', '', '', '', '', now(), now()
  from (values
    ('de300000-0000-4000-8000-000000000001'::uuid, 'demo.cafe@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000000002'::uuid, 'demo.librairie@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000000003'::uuid, 'demo.cours@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000000004'::uuid, 'demo.association@debrjournya.invalid')
  ) as v(id, email)
on conflict (id) do nothing;

update public.profiles p
   set role = 'employer', phone = v.phone, locale = 'fr'
  from (values
    ('de300000-0000-4000-8000-000000000001'::uuid, '+213550000101'),
    ('de300000-0000-4000-8000-000000000002'::uuid, '+213550000102'),
    ('de300000-0000-4000-8000-000000000003'::uuid, '+213550000103'),
    ('de300000-0000-4000-8000-000000000004'::uuid, '+213550000104')
  ) as v(id, phone)
 where p.id = v.id and p.role is null;

-- ── Businesses (communes: assets/data/communes.json) ───────────────────────
insert into public.employer_profiles (id, name, activity, commune_id, address, description, verified)
values
  ('de300000-0000-4000-8000-000000000001', 'Café Les Arcades', 'food', 556,
   'Rue Didouche Mourad, Alger-Centre',
   'Café-pâtisserie au cœur d''Alger, équipe jeune et horaires adaptés aux étudiants.', false),
  ('de300000-0000-4000-8000-000000000002', 'Librairie du Savoir', 'shop', 589,
   'Rue des Frères Ouaddek, Hydra',
   'Librairie et papeterie, rayons scolaires et universitaires.', false),
  ('de300000-0000-4000-8000-000000000003', 'Centre Réussite', 'other', 591,
   'Avenue de l''Indépendance, Kouba',
   'Centre de soutien scolaire du collège au lycée.', false),
  -- Verified (by the team): it may post unpaid events (CLAUDE.md §3).
  ('de300000-0000-4000-8000-000000000004', 'Association Nour', 'association', 558,
   'Cité universitaire, Bab Ezzouar',
   'Association étudiante : collectes, ateliers pour enfants, salons.', true)
on conflict (id) do nothing;

-- ── Posts (days: bit 0 = Monday … bit 6 = Sunday; at most 3 open each) ─────
insert into public.posts (id, employer_id, kind, title, category, paid, pay_amount, pay_unit,
                          schedule, date_start, date_end, days, start_time, end_time,
                          commune_id, address, places, skills, languages, description)
select v.*
  from (values
    -- Café Les Arcades
    ('de300000-0000-4000-8000-000000000101'::uuid, 'de300000-0000-4000-8000-000000000001'::uuid,
     'mission', 'Serveur·se le week-end', 'service', true, 1800, 'day',
     'recurring', null::date, null::date, 96::smallint, '08:00'::time, '14:00'::time,
     556, 'Rue Didouche Mourad, Alger-Centre', 2::smallint, '{service,cashier}'::text[], '{ar,fr}'::text[],
     'Service en salle le samedi et le dimanche matin. Débutants bienvenus, on te forme sur place.'),
    ('de300000-0000-4000-8000-000000000102', 'de300000-0000-4000-8000-000000000001',
     'job', 'Barista du soir', 'service', true, 300, 'hour',
     'recurring', null, null, 10, '17:00', '21:00',
     556, 'Rue Didouche Mourad, Alger-Centre', 1, '{barista,service}', '{ar,fr}',
     'Préparer les boissons chaudes le mardi et le jeudi soir. Idéal après les cours.'),
    ('de300000-0000-4000-8000-000000000103', 'de300000-0000-4000-8000-000000000001',
     'mission', 'Plonge le dimanche midi', 'service', true, 1500, 'day',
     'recurring', null, null, 64, '11:00', '16:00',
     556, 'Rue Didouche Mourad, Alger-Centre', 1, '{dishwashing}', '{ar}',
     'Aide en cuisine et plonge pendant le service du dimanche.'),
    -- Librairie du Savoir
    ('de300000-0000-4000-8000-000000000201', 'de300000-0000-4000-8000-000000000002',
     'job', 'Vendeur·se en librairie', 'sales', true, 25000, 'month',
     'recurring', null, null, 37, '14:00', '18:00',
     589, 'Rue des Frères Ouaddek, Hydra', 1, '{sales,cashier}', '{ar,fr}',
     'Conseil aux clients et caisse, lundi, mercredi et samedi après-midi.'),
    ('de300000-0000-4000-8000-000000000202', 'de300000-0000-4000-8000-000000000002',
     'mission', 'Inventaire de fin d''année', 'sales', true, 2500, 'day',
     'once', current_date + 10, current_date + 11, 0, '09:00', '17:00',
     589, 'Rue des Frères Ouaddek, Hydra', 3, '{logistics,excel}', '{fr}',
     'Compter et saisir le stock sur deux jours. Repas offert.'),
    -- Centre Réussite
    ('de300000-0000-4000-8000-000000000301', 'de300000-0000-4000-8000-000000000003',
     'job', 'Soutien en maths au lycée', 'tutoring', true, 800, 'hour',
     'recurring', null, null, 10, '18:00', '20:00',
     591, 'Avenue de l''Indépendance, Kouba', 2, '{math,tutoring}', '{ar,fr}',
     'Petits groupes de terminale, mardi et jeudi soir. Programme fourni.'),
    ('de300000-0000-4000-8000-000000000302', 'de300000-0000-4000-8000-000000000003',
     'job', 'Cours d''anglais pour collégiens', 'tutoring', true, 700, 'hour',
     'recurring', null, null, 32, '10:00', '12:00',
     591, 'Avenue de l''Indépendance, Kouba', 1, '{english}', '{ar,fr,en}',
     'Un groupe de huit élèves le samedi matin, niveau débutant.'),
    ('de300000-0000-4000-8000-000000000303', 'de300000-0000-4000-8000-000000000003',
     'mission', 'Vidéos courtes pour le centre', 'other', true, 2000, 'service',
     'recurring', null, null, 4, '14:00', '17:00',
     591, 'Avenue de l''Indépendance, Kouba', 1, '{video,social}', '{ar,fr}',
     'Filmer et monter de courtes vidéos de présentation le mercredi après-midi.'),
    -- Association Nour (verified)
    ('de300000-0000-4000-8000-000000000401', 'de300000-0000-4000-8000-000000000004',
     'event', 'Collecte alimentaire solidaire', 'events', false, null, null,
     'once', current_date + 5, null, 0, '09:00', '13:00',
     558, 'Cité universitaire, Bab Ezzouar', 10, '{logistics,reception}', '{ar,fr}',
     'Accueillir les donateurs et trier les dons devant le supermarché. Attestation de bénévolat.'),
    ('de300000-0000-4000-8000-000000000402', 'de300000-0000-4000-8000-000000000004',
     'event', 'Accueil au salon de l''étudiant', 'events', true, 2000, 'day',
     'once', current_date + 14, current_date + 15, 0, '09:00', '17:00',
     558, 'Cité universitaire, Bab Ezzouar', 6, '{reception,host}', '{ar,fr,en}',
     'Orienter les visiteurs et distribuer les programmes pendant les deux jours du salon.'),
    ('de300000-0000-4000-8000-000000000403', 'de300000-0000-4000-8000-000000000004',
     'event', 'Atelier dessin pour enfants', 'events', false, null, null,
     'once', current_date + 8, null, 0, '14:00', '17:00',
     558, 'Cité universitaire, Bab Ezzouar', 4, '{animation}', '{ar}',
     'Animer un atelier de dessin pour les enfants du quartier. Matériel fourni.')
  ) as v(id, employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
         date_start, date_end, days, start_time, end_time, commune_id, address, places,
         skills, languages, description)
 where not exists (select 1 from public.posts p where p.id = v.id);
 -- (not ON CONFLICT: the 3-post check runs before the conflict test.)

commit;

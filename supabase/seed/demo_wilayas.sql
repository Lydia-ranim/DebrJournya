-- Demo data in other wilayas (user, 2026-12-12), on top of demo_posts.sql
-- (Algiers): employers and posts in Oran, Constantine, Annaba, Sétif,
-- Tlemcen, Béjaïa, Tizi Ouzou, Blida, Biskra and Ouargla, so « Pour toi »
-- (30 km) finds something wherever a student lives; and demo students in
-- the same cities plus Algiers, so an employer's « Candidats suggérés » (C8)
-- is not empty.
--
-- Run AFTER the migration 20261212120000_cv_upload_suggestions.sql.
-- Same rules as demo_posts.sql: the accounts cannot sign in (no password,
-- address in .invalid, raw_user_meta_data.demo = true), so nobody can accept
-- on them or reach them. An invitation sent to a demo student goes nowhere.
-- Safe to run again (fixed ids, existing rows skipped). Remove everything:
--   delete from auth.users where raw_user_meta_data ->> 'demo' = 'true';

begin;

-- ── Accounts ─────────────────────────────────────────────────────────────
insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
                        confirmation_token, recovery_token, email_change_token_new,
                        email_change, created_at, updated_at)
select v.id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       v.email, '', now(), '{"provider":"email","providers":["email"]}',
       '{"demo":true}', '', '', '', '', now(), now()
  from (values
    -- employers
    ('de300000-0000-4000-8000-000000001001'::uuid, 'demo.oran.cafe@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001002'::uuid, 'demo.oran.events@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001003'::uuid, 'demo.constantine@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001004'::uuid, 'demo.annaba@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001005'::uuid, 'demo.setif@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001006'::uuid, 'demo.tlemcen@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001007'::uuid, 'demo.bejaia@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001008'::uuid, 'demo.tizi@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001009'::uuid, 'demo.blida@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001010'::uuid, 'demo.biskra@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000001011'::uuid, 'demo.ouargla@debrjournya.invalid'),
    -- students
    ('de300000-0000-4000-8000-000000002001'::uuid, 'demo.etu.hydra@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002002'::uuid, 'demo.etu.kouba@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002003'::uuid, 'demo.etu.babezzouar@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002004'::uuid, 'demo.etu.oran@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002005'::uuid, 'demo.etu.constantine@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002006'::uuid, 'demo.etu.annaba@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002007'::uuid, 'demo.etu.setif@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002008'::uuid, 'demo.etu.tizi@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002009'::uuid, 'demo.etu.blida@debrjournya.invalid'),
    ('de300000-0000-4000-8000-000000002010'::uuid, 'demo.etu.batna@debrjournya.invalid')
  ) as v(id, email)
on conflict (id) do nothing;

update public.profiles p
   set role = v.role, phone = v.phone, locale = 'fr'
  from (values
    ('de300000-0000-4000-8000-000000001001'::uuid, 'employer', '+213550001001'),
    ('de300000-0000-4000-8000-000000001002'::uuid, 'employer', '+213550001002'),
    ('de300000-0000-4000-8000-000000001003'::uuid, 'employer', '+213550001003'),
    ('de300000-0000-4000-8000-000000001004'::uuid, 'employer', '+213550001004'),
    ('de300000-0000-4000-8000-000000001005'::uuid, 'employer', '+213550001005'),
    ('de300000-0000-4000-8000-000000001006'::uuid, 'employer', '+213550001006'),
    ('de300000-0000-4000-8000-000000001007'::uuid, 'employer', '+213550001007'),
    ('de300000-0000-4000-8000-000000001008'::uuid, 'employer', '+213550001008'),
    ('de300000-0000-4000-8000-000000001009'::uuid, 'employer', '+213550001009'),
    ('de300000-0000-4000-8000-000000001010'::uuid, 'employer', '+213550001010'),
    ('de300000-0000-4000-8000-000000001011'::uuid, 'employer', '+213550001011'),
    ('de300000-0000-4000-8000-000000002001'::uuid, 'student', '+213660002001'),
    ('de300000-0000-4000-8000-000000002002'::uuid, 'student', '+213660002002'),
    ('de300000-0000-4000-8000-000000002003'::uuid, 'student', '+213660002003'),
    ('de300000-0000-4000-8000-000000002004'::uuid, 'student', '+213660002004'),
    ('de300000-0000-4000-8000-000000002005'::uuid, 'student', '+213660002005'),
    ('de300000-0000-4000-8000-000000002006'::uuid, 'student', '+213660002006'),
    ('de300000-0000-4000-8000-000000002007'::uuid, 'student', '+213660002007'),
    ('de300000-0000-4000-8000-000000002008'::uuid, 'student', '+213660002008'),
    ('de300000-0000-4000-8000-000000002009'::uuid, 'student', '+213660002009'),
    ('de300000-0000-4000-8000-000000002010'::uuid, 'student', '+213660002010')
  ) as v(id, role, phone)
 where p.id = v.id and p.role is null;

-- ── Businesses (communes: assets/data/communes.json) ───────────────────────
insert into public.employer_profiles (id, name, activity, commune_id, address, description, verified)
values
  ('de300000-0000-4000-8000-000000001001', 'Café du Front de Mer', 'food', 1131,
   'Boulevard de l''ALN, Oran', 'Café face à la mer, équipe jeune.', false),
  -- Verified (by the team): may post unpaid events.
  ('de300000-0000-4000-8000-000000001002', 'Oran Events', 'events', 1123,
   'Route de l''aéroport, Es Sénia', 'Salons, foires et événements d''entreprise.', true),
  ('de300000-0000-4000-8000-000000001003', 'Librairie Cirta', 'shop', 891,
   'Rue Abane Ramdane, Constantine', 'Librairie et papeterie.', false),
  ('de300000-0000-4000-8000-000000001004', 'Association Bouna Verte', 'association', 846,
   'Maison de jeunes, El Bouni', 'Actions pour l''environnement à Annaba.', true),
  ('de300000-0000-4000-8000-000000001005', 'Restaurant Ain El Fouara', 'food', 729,
   'Avenue du 8 Mai 1945, Sétif', 'Cuisine traditionnelle au centre de Sétif.', false),
  ('de300000-0000-4000-8000-000000001006', 'Salon de thé El Mechouar', 'food', 443,
   'Place de l''Émir Abdelkader, Tlemcen', '', false),
  ('de300000-0000-4000-8000-000000001007', 'Auberge des Aiguades', 'food', 187,
   'Route des Aiguades, Béjaïa', '', false),
  ('de300000-0000-4000-8000-000000001008', 'Centre Lalla Fadhma', 'other', 549,
   'Nouvelle ville, Tizi Ouzou', 'Soutien scolaire et langues.', false),
  ('de300000-0000-4000-8000-000000001009', 'Pépinière de la Mitidja', 'shop', 290,
   'Route nationale 1, Boufarik', '', false),
  ('de300000-0000-4000-8000-000000001010', 'Coopérative des Dattes', 'other', 233,
   'Zone d''activités, Biskra', '', false),
  ('de300000-0000-4000-8000-000000001011', 'Ouargla Informatique', 'shop', 1101,
   'Rue du 1er Novembre, Ouargla', '', false)
on conflict (id) do nothing;

-- ── Students (availability: bit = day * 4 + slot; day 0 = Monday, slots
--    0 matin 1 après-midi 2 soir 3 nuit) ──────────────────────────────────
-- Saturday = day 5 (bits 20–23), Sunday = day 6 (bits 24–27).
insert into public.student_profiles (id, full_name, university, field_of_study, study_year,
                                     commune_id, languages, skills, work_types, availability,
                                     onboarded, bio)
values
  -- Sat + Sun mornings: 2^20 + 2^24
  ('de300000-0000-4000-8000-000000002001', 'Lina Bensalem', 'alger3', 'economics', 'l3', 589,
   '{ar,fr}', '{sales,cashier,service}', '{part_time}', 17825792, true, ''),
  -- Tue + Thu evenings (2^6 + 2^14) + Sat/Sun mornings
  ('de300000-0000-4000-8000-000000002002', 'Omar Mansouri', 'alger1', 'civil', 'm1', 591,
   '{ar,fr}', '{math,tutoring,excel}', '{part_time}', 17842240, true, ''),
  -- Sat + Sun mornings and afternoons: 2^20+2^21+2^24+2^25
  ('de300000-0000-4000-8000-000000002003', 'Ines Zerrouki', 'alger2', 'english', 'l2', 558,
   '{ar,fr,en}', '{english,reception,host}', '{part_time}', 53477376, true, ''),
  ('de300000-0000-4000-8000-000000002004', 'Yacine Benali', 'usto', 'electrical', 'm1', 1131,
   '{ar,fr}', '{service,host}', '{part_time}', 53477376, true, ''),
  -- Sat morning + afternoon, Thu evening (2^14)
  ('de300000-0000-4000-8000-000000002005', 'Amel Boukhalfa', 'constantine1', 'physics', 'm1', 891,
   '{ar,fr}', '{physics,math,tutoring}', '{part_time}', 3162112, true, ''),
  ('de300000-0000-4000-8000-000000002006', 'Sofiane Djebbar', 'annaba', 'tourism', 'l2', 842,
   '{ar,fr,en}', '{reception,english,service}', '{part_time}', 53477376, true, ''),
  ('de300000-0000-4000-8000-000000002007', 'Walid Saadi', 'setif1', 'finance', 'l3', 729,
   '{ar,fr}', '{cashier,excel,dishwashing}', '{part_time}', 53477376, true, ''),
  ('de300000-0000-4000-8000-000000002008', 'Kahina Ait Said', 'tizi', 'english', 'l3', 549,
   '{ar,fr,ber}', '{english,tutoring}', '{part_time}', 16448, true, ''),
  ('de300000-0000-4000-8000-000000002009', 'Rayan Bouzid', 'blida1', 'agronomy', 'l2', 288,
   '{ar,fr}', '{sales,logistics}', '{part_time}', 17825792, true, ''),
  ('de300000-0000-4000-8000-000000002010', 'Sara Boudiaf', 'batna2', 'management', 'l3', 123,
   '{ar,fr}', '{service,cashier,reception}', '{part_time}', 53477376, true, '')
on conflict (id) do nothing;

-- ── Posts (days: bit 0 = Monday … bit 6 = Sunday; at most 3 open each) ─────
insert into public.posts (id, employer_id, kind, title, category, paid, pay_amount, pay_unit,
                          schedule, date_start, date_end, days, start_time, end_time,
                          commune_id, address, places, skills, languages, description)
select v.*
  from (values
    ('de300000-0000-4000-8000-000000003001'::uuid, 'de300000-0000-4000-8000-000000001001'::uuid,
     'mission', 'Serveur·se en terrasse', 'service', true, 2000, 'day',
     'recurring', null::date, null::date, 96::smallint, '10:00'::time, '16:00'::time,
     1131, 'Boulevard de l''ALN, Oran', 2::smallint, '{service}'::text[], '{ar,fr}'::text[],
     'Service en terrasse le samedi et le dimanche.'),
    ('de300000-0000-4000-8000-000000003002', 'de300000-0000-4000-8000-000000001002',
     'event', 'Hôte·sse au salon de l''auto', 'events', true, 2500, 'day',
     'once', current_date + 12, current_date + 13, 0, '09:00', '17:00',
     1123, 'Route de l''aéroport, Es Sénia', 6, '{host,reception}', '{ar,fr,en}',
     'Accueil et orientation des visiteurs pendant deux jours.'),
    ('de300000-0000-4000-8000-000000003003', 'de300000-0000-4000-8000-000000001003',
     'mission', 'Inventaire de la rentrée', 'sales', true, 2200, 'day',
     'once', current_date + 9, null, 0, '09:00', '17:00',
     891, 'Rue Abane Ramdane, Constantine', 3, '{logistics,excel}', '{ar,fr}',
     'Compter et saisir le stock. Repas offert.'),
    ('de300000-0000-4000-8000-000000003004', 'de300000-0000-4000-8000-000000001003',
     'job', 'Cours de physique au collège', 'tutoring', true, 700, 'hour',
     'recurring', null, null, 32, '09:00', '12:00',
     891, 'Rue Abane Ramdane, Constantine', 1, '{physics,tutoring}', '{ar,fr}',
     'Petits groupes le samedi matin.'),
    ('de300000-0000-4000-8000-000000003005', 'de300000-0000-4000-8000-000000001004',
     'event', 'Nettoyage de la plage', 'events', false, null, null,
     'once', current_date + 6, null, 0, '08:00', '12:00',
     846, 'Maison de jeunes, El Bouni', 15, '{logistics}', '{ar,fr}',
     'Matinée de nettoyage. Attestation de bénévolat.'),
    ('de300000-0000-4000-8000-000000003006', 'de300000-0000-4000-8000-000000001005',
     'mission', 'Plonge le vendredi midi', 'service', true, 1500, 'day',
     'recurring', null, null, 16, '11:00', '16:00',
     729, 'Avenue du 8 Mai 1945, Sétif', 1, '{dishwashing}', '{ar}',
     'Aide en cuisine pendant le service du vendredi.'),
    ('de300000-0000-4000-8000-000000003007', 'de300000-0000-4000-8000-000000001006',
     'job', 'Serveur·se l''après-midi', 'service', true, 250, 'hour',
     'recurring', null, null, 37, '14:00', '18:00',
     443, 'Place de l''Émir Abdelkader, Tlemcen', 1, '{service,barista}', '{ar,fr}',
     'Lundi, mercredi et samedi après-midi.'),
    ('de300000-0000-4000-8000-000000003008', 'de300000-0000-4000-8000-000000001007',
     'mission', 'Animateur·rice pour enfants', 'events', true, 2000, 'day',
     'recurring', null, null, 96, '10:00', '17:00',
     187, 'Route des Aiguades, Béjaïa', 1, '{animation}', '{ar,fr,ber}',
     'Animer le club enfants le week-end.'),
    ('de300000-0000-4000-8000-000000003009', 'de300000-0000-4000-8000-000000001008',
     'job', 'Cours d''anglais pour lycéens', 'tutoring', true, 750, 'hour',
     'recurring', null, null, 10, '17:00', '19:00',
     549, 'Nouvelle ville, Tizi Ouzou', 1, '{english,tutoring}', '{fr,en,ber}',
     'Mardi et jeudi soir, niveau terminale.'),
    ('de300000-0000-4000-8000-000000003010', 'de300000-0000-4000-8000-000000001009',
     'mission', 'Vente de plantes le week-end', 'sales', true, 1600, 'day',
     'recurring', null, null, 96, '08:00', '13:00',
     290, 'Route nationale 1, Boufarik', 1, '{sales}', '{ar,fr}',
     'Conseil et caisse à la pépinière.'),
    ('de300000-0000-4000-8000-000000003011', 'de300000-0000-4000-8000-000000001010',
     'mission', 'Tri des dattes (récolte)', 'other', true, 1700, 'day',
     'recurring', null, null, 64, '07:00', '12:00',
     233, 'Zone d''activités, Biskra', 5, '{logistics}', '{ar}',
     'Trier et emballer les dattes le dimanche matin.'),
    ('de300000-0000-4000-8000-000000003012', 'de300000-0000-4000-8000-000000001011',
     'job', 'Assistant·e en réparation de téléphones', 'other', true, 1200, 'day',
     'recurring', null, null, 4, '14:00', '18:00',
     1101, 'Rue du 1er Novembre, Ouargla', 1, '{tech}', '{ar,fr}',
     'Le mercredi après-midi, à l''atelier.')
  ) as v(id, employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
         date_start, date_end, days, start_time, end_time, commune_id, address, places,
         skills, languages, description)
 where not exists (select 1 from public.posts p where p.id = v.id);

commit;

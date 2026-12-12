-- Business-rule tests against the live schema (CLAUDE.md §3, spec §Data model).
-- Everything runs in one block that always ends by raising its report, so the
-- whole run is rolled back: no test user or row is left behind.
-- Run it in the SQL editor (or MCP execute_sql). The "error" shown is the
-- report: its first line must read "rules: N/N OK".
-- Parity vectors are the ones of test/unit/matching_test.dart and
-- test/unit/contact_guard_test.dart.
do $rules$
declare
  ids jsonb := jsonb_build_object(
    'stu1', gen_random_uuid(), 'stu2', gen_random_uuid(), 'stu3', gen_random_uuid(),
    'emp1', gen_random_uuid(), 'emp2', gen_random_uuid(), 'out', gen_random_uuid(),
    'emp3', gen_random_uuid());
  t record;
  k text;
  v text;
  q text;
  got text;
  ok_n int := 0;
  total int := 0;
  report text := '';
begin
  -- ── Users (the sign-up trigger creates their profiles rows) ─────────────
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password,
                          email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
                          created_at, updated_at)
  select (value #>> '{}')::uuid, '00000000-0000-0000-0000-000000000000',
         'authenticated', 'authenticated', key || '.' || substr(md5(random()::text), 1, 8) || '@rules.test',
         '', now(), '{}', '{}', now(), now()
    from jsonb_each(ids);
  update public.profiles set role = 'student', phone = '+213661000001' where id = (ids->>'stu1')::uuid;
  update public.profiles set role = 'student', phone = '+213661000002' where id = (ids->>'stu2')::uuid;
  update public.profiles set role = 'student', phone = '+213661000003' where id = (ids->>'stu3')::uuid;
  update public.profiles set role = 'employer', phone = '+213770000001' where id = (ids->>'emp1')::uuid;
  update public.profiles set role = 'employer', phone = '+213770000002' where id = (ids->>'emp2')::uuid;
  update public.profiles set role = 'employer', phone = '+213770000003' where id = (ids->>'emp3')::uuid;
  -- stu2: Bab Ezzouar, every morning free, no skills. stu3: Bab Ezzouar, no slot.
  insert into public.student_profiles (id, full_name, university, field_of_study, study_year,
                                       commune_id, availability, onboarded)
  values ((ids->>'stu2')::uuid, 'Karim Test', 'USTHB', 'Maths', 'l2', 558, 17895697, true),
         ((ids->>'stu3')::uuid, 'Lina Test', 'USTHB', 'Chimie', 'm1', 558, 0, true);
  insert into public.employer_profiles (id, name, activity, commune_id, address, verified)
  values ((ids->>'emp2')::uuid, 'Association Test', 'association', 556, '3 rue Larbi Ben Mhidi', true),
         -- emp3: Annaba, ~400 km from the Algiers students (cases 140+).
         ((ids->>'emp3')::uuid, 'Plonge Test', 'food', 842, '1 cours de la Révolution', false);

  for t in select * from (values
    -- who, name, sql, expected value (or error:<regex>)
    -- ── Student profile ──────────────────────────────────────────────────
    (1, 'stu1', 'student creates own profile',
     $q$insert into public.student_profiles (id, full_name, university, field_of_study, study_year,
        commune_id, languages, skills, availability, onboarded)
        values (auth.uid(), 'Amina Test', 'Université Alger 1', 'Informatique', 'l3', 556,
                '{fr,ar}', '{service}', 17825792, true) returning 'ok'$q$, 'ok'),
    (2, 'emp1', 'employer cannot create a student profile',
     $q$insert into public.student_profiles (id, full_name, university, field_of_study, study_year, commune_id)
        values (auth.uid(), 'X Y', 'U', 'F', 'l1', 556) returning 'ok'$q$, 'error:row-level security'),
    (3, 'stu1', 'phone number in bio refused',
     $q$update public.student_profiles set bio = 'Appelle-moi au 0661 23 45 67' where id = auth.uid() returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (4, 'stu1', 'e-mail in bio refused',
     $q$update public.student_profiles set bio = 'Écris à amina@mail.com' where id = auth.uid() returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (5, 'stu1', 'link in bio refused',
     $q$update public.student_profiles set bio = 'Mon site www.amina.dz' where id = auth.uid() returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (6, 'stu1', '@handle in bio refused',
     $q$update public.student_profiles set bio = 'insta: @amina_dz' where id = auth.uid() returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (7, 'stu1', 'Arabic-Indic digits refused',
     $q$update public.student_profiles set bio = 'رقمي ٠٦٦١٢٣٤٥٦٧' where id = auth.uid() returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (8, 'stu1', 'ordinary bio accepted',
     $q$update public.student_profiles set bio = 'Master 1, 2 ans d''expérience, dispo 8h-14h, 1 500 DA' where id = auth.uid() returning 'ok'$q$,
     'ok'),
    (9, 'stu1', 'bio over 160 characters refused',
     $q$update public.student_profiles set bio = repeat('a', 161) where id = auth.uid() returning 'ok'$q$,
     'error:check constraint'),
    (10, 'stu1', '11 skills refused',
     $q$update public.student_profiles set skills = '{a,b,c,d,e,f,g,h,i,j,k}' where id = auth.uid() returning 'ok'$q$,
     'error:check constraint'),
    (11, 'stu1', 'student cannot change another student',
     $q$update public.student_profiles set bio = 'x' where id = '{stu2}' returning 'ok'$q$, 'null'),
    (12, 'stu1', 'student cannot read another student',
     $q$select count(*)::text from public.student_profiles where id = '{stu2}'$q$, '0'),
    (13, 'stu1', 'student cannot change own role',
     $q$update public.profiles set role = 'employer' where id = auth.uid() returning 'ok'$q$,
     'error:role already chosen'),
    (14, 'stu1', 'phone format checked',
     $q$update public.profiles set phone = '+213461000001' where id = auth.uid() returning 'ok'$q$,
     'error:profiles_phone_format'),
    -- ── Employer profile and posts ───────────────────────────────────────
    (20, 'emp1', 'employer creates own profile',
     $q$insert into public.employer_profiles (id, name, activity, commune_id, address)
        values (auth.uid(), 'Café Test', 'food', 558, '12 rue Didouche') returning 'ok'$q$, 'ok'),
    (21, 'stu1', 'student cannot create an employer profile',
     $q$insert into public.employer_profiles (id, name, activity, commune_id, address)
        values (auth.uid(), 'Faux', 'food', 558, '12 rue X') returning 'ok'$q$, 'error:row-level security'),
    (22, 'emp1', 'employer cannot verify itself',
     $q$update public.employer_profiles set verified = true where id = auth.uid() returning 'ok'$q$,
     'error:permission denied'),
    (23, 'emp1', 'paid post needs an amount',
     $q$insert into public.posts (employer_id, kind, title, category, paid, schedule, days, start_time,
        end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Sans montant', 'service', true, 'recurring', 96, '08:00', '14:00',
                558, '12 rue Didouche', 1, 'Service en salle le week-end.') returning 'ok'$q$,
     'error:posts_pay'),
    (24, 'emp2', 'unpaid job refused (events only)',
     $q$insert into public.posts (employer_id, kind, title, category, paid, schedule, days, start_time,
        end_time, commune_id, address, places, description)
        values (auth.uid(), 'job', 'Job gratuit', 'service', false, 'recurring', 96, '08:00', '14:00',
                558, '12 rue Didouche', 1, 'Service en salle le week-end.') returning 'ok'$q$,
     'error:posts_unpaid_events_only'),
    (25, 'emp1', 'unpaid event needs a verified employer',
     $q$insert into public.posts (employer_id, kind, title, category, paid, schedule, date_start, start_time,
        end_time, commune_id, address, places, description)
        values (auth.uid(), 'event', 'Bénévolat', 'events', false, 'once', current_date + 3, '09:00', '13:00',
                558, '12 rue Didouche', 5, 'Accueil des visiteurs du salon.') returning 'ok'$q$,
     'error:unpaid_needs_verification'),
    (26, 'emp2', 'verified employer posts an unpaid event',
     $q$insert into public.posts (employer_id, kind, title, category, paid, schedule, date_start, start_time,
        end_time, commune_id, address, places, description)
        values (auth.uid(), 'event', 'Accueil salon du livre', 'events', false, 'once', current_date + 3,
                '09:00', '13:00', 556, '3 rue Larbi Ben Mhidi', 5, 'Accueil des visiteurs du salon.') returning 'ok'$q$,
     'ok'),
    (27, 'emp1', 'phone in a post description refused',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Appel', 'service', true, 1000, 'day', 'recurring', 96, '08:00', '14:00',
                558, '12 rue Didouche', 1, 'Appelez le 0661 98 76 54 pour postuler.') returning 'ok'$q$,
     'error:safe_text_no_contact'),
    (28, 'emp1', 'post in the past refused',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        date_start, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Passé', 'service', true, 1000, 'day', 'once', '2020-01-01', '08:00',
                '14:00', 558, '12 rue Didouche', 1, 'Une mission déjà passée.') returning 'ok'$q$,
     'error:post_in_past'),
    (29, 'emp1', 'first post (weekend 8h–14h, 2 places)',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, skills, description)
        values (auth.uid(), 'mission', 'Serveur week-end', 'service', true, 1500, 'service', 'recurring', 96,
                '08:00', '14:00', 558, '12 rue Didouche', 2, '{service,cashier}',
                'Service en salle le week-end.') returning status$q$, 'open'),
    (30, 'emp1', 'second post (single date, 1 place)',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        date_start, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Caisse samedi', 'sales', true, 2000, 'day', 'once', current_date + 7,
                '09:00', '17:00', 558, '12 rue Didouche', 1, 'Tenir la caisse une journée.') returning 'ok'$q$,
     'ok'),
    (31, 'emp1', 'third post (Friday 22h–6h overnight)',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'job', 'Soirée inventaire', 'sales', true, 300, 'hour', 'recurring', 16,
                '22:00', '06:00', 558, '12 rue Didouche', 3, 'Inventaire de nuit en magasin.') returning 'ok'$q$,
     'ok'),
    (32, 'emp1', 'fourth open post refused',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Une de trop', 'service', true, 1000, 'day', 'recurring', 96, '08:00',
                '14:00', 558, '12 rue Didouche', 1, 'Une annonce de trop.') returning 'ok'$q$,
     'error:post_limit_reached'),
    (33, 'stu1', 'student cannot post',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Faux', 'service', true, 1000, 'day', 'recurring', 96, '08:00',
                '14:00', 558, '12 rue Didouche', 1, 'Annonce d''étudiant.') returning 'ok'$q$,
     'error:employer_profile_missing|row-level security'),
    (34, 'emp1', 'employer cannot set « filled » by hand',
     $q$update public.posts set status = 'filled' where title = 'Serveur week-end' returning 'ok'$q$,
     'error:invalid_transition'),
    (35, 'emp1', 'employer cannot change its counters',
     $q$update public.posts set accepted_count = 2 where title = 'Serveur week-end' returning 'ok'$q$,
     'error:permission denied'),
    -- ── F4 Modifier une annonce ──────────────────────────────────────────
    (35.1, 'emp1', 'edit the text and places of an open post',
     $q$update public.posts set description = 'Inventaire de nuit, magasin du centre.', places = 4
        where title = 'Soirée inventaire' returning places || ' ' || status$q$, '4 open'),
    (35.2, 'emp1', 'the type never changes',
     $q$update public.posts set kind = 'event' where title = 'Soirée inventaire' returning 'ok'$q$,
     'error:permission denied'),
    (35.3, 'emp2', 'nobody else edits it',
     $q$update public.posts set places = 9 where title = 'Soirée inventaire' returning 'ok'$q$, 'null'),
    (35.4, 'emp1', 'no date in the past',
     $q$update public.posts set date_start = current_date - 3 where title = 'Caisse samedi' returning 'ok'$q$,
     'error:post_in_past'),
    (35.5, 'emp1', 'no phone number in the new description',
     $q$update public.posts set description = 'Appelez le 0661 23 45 67' where title = 'Soirée inventaire'
        returning 'ok'$q$, 'error:safe_text_no_contact'),
    (35.6, 'emp1', 'unpaid needs a verified employer, on edit too',
     $q$update public.posts set paid = false, pay_amount = null, pay_unit = null
        where title = 'Soirée inventaire' returning 'ok'$q$, 'error:unpaid_needs_verification'),
    -- ── Feed and match ───────────────────────────────────────────────────
    (40, 'stu1', 'feed match = 0.5·dispo + 0.3·skills + 0.2·distance',
     $q$select (match = private.match_score(480.0 / 720, 0.5, distance_km))::text
        from public.feed(p_for_you => true) where title = 'Serveur week-end'$q$, 'true'),
    (41, 'stu1', 'feed gives the matching slots (Sat + Sun mornings)',
     $q$select matching_cells::text from public.feed() where title = 'Serveur week-end'$q$, '17825792'),
    (42, 'stu1', 'Pour toi hides posts outside the free slots',
     $q$select count(*)::text from public.feed(p_for_you => true) where title = 'Soirée inventaire'$q$, '0'),
    (43, 'stu1', 'Tout still lists them',
     $q$select count(*)::text from public.feed() where title = 'Soirée inventaire'$q$, '1'),
    (44, 'stu1', 'kind filter',
     $q$select count(*)::text from public.feed(p_kind => 'event')$q$, '1'),
    (45, 'stu1', 'search in titles',
     $q$select count(*)::text from public.feed(p_search => 'inventaire')$q$, '1'),
    (46, 'stu1', 'search by commune ids from the app',
     $q$select count(*)::text from public.feed(p_search => 'Bab Ezzouar', p_communes => array[558])$q$, '3'),
    (47, 'stu1', 'search treats % literally',
     $q$select count(*)::text from public.feed(p_search => '%')$q$, '0'),
    (48, 'stu1', 'search ignores accents and case',
     $q$select concat_ws(' ', (select count(*) from public.feed(p_search => 'cafe')),
          (select count(*) from public.feed(p_search => 'CAFÉ')))$q$, '3 3'),
    -- ── Applying ─────────────────────────────────────────────────────────
    (50, 'out', 'user without a student profile cannot apply',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Serveur week-end'), auth.uid()) returning 'ok'$q$,
     'error:profile_incomplete'),
    (51, 'stu1', 'student applies',
     $q$insert into public.applications (post_id, student_id, message, cv_language)
        values ((select id from public.posts where title = 'Serveur week-end'), auth.uid(),
                'Disponible tout le week-end.', 'fr') returning status$q$, 'sent'),
    (52, 'stu1', 'match is stored on the application',
     $q$select (a.match = f.match)::text from public.applications a
        join public.feed() f on f.id = a.post_id where a.student_id = auth.uid()$q$, 'true'),
    (53, 'stu1', 'cannot apply twice',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Serveur week-end'), auth.uid()) returning 'ok'$q$,
     'error:applications_once'),
    (54, 'stu1', 'phone in the message refused',
     $q$insert into public.applications (post_id, student_id, message)
        values ((select id from public.posts where title = 'Caisse samedi'), auth.uid(),
                'Mon numéro : 0661234567') returning 'ok'$q$, 'error:safe_text_no_contact'),
    (54.1, 'stu2', 'a CV in another language is refused',
     $q$insert into public.applications (post_id, student_id, cv_language)
        values ((select id from public.posts where title = 'Caisse samedi'), auth.uid(), 'en') returning 'ok'$q$,
     'error:applications_cv_language'),
    (54.2, 'stu1', 'the joined CV cannot be changed afterwards',
     $q$update public.applications set cv_language = 'ar' where student_id = auth.uid() returning 'ok'$q$,
     'error:permission denied'),
    (55, 'stu1', 'student cannot accept own application',
     $q$update public.applications set status = 'accepted' where student_id = auth.uid() returning 'ok'$q$,
     'null'),
    (56, 'stu1', 'feed marks the post as applied',
     $q$select applied::text from public.feed() where title = 'Serveur week-end'$q$, 'true'),
    (57, 'stu2', 'stu2 applies to the single-date post',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Caisse samedi'), auth.uid()) returning 'ok'$q$,
     'ok'),
    -- ── Notifications (push) ─────────────────────────────────────────────
    (57.1, 'emp1', 'each application notifies the employer',
     $q$select string_agg(post_title, ', ' order by post_title) from public.notifications
        where kind = 'application_received'$q$, 'Caisse samedi, Serveur week-end'),
    (57.2, 'stu1', 'a student sees no one else''s notifications',
     $q$select count(*)::text from public.notifications$q$, '0'),
    (57.3, 'emp1', 'users cannot write notifications',
     $q$insert into public.notifications (user_id, kind, post_title)
        values (auth.uid(), 'application_received', 'X') returning 'ok'$q$, 'error:permission denied'),
    (57.4, 'stu1', 'register a phone',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('a', 30), 'android')$q$, 'ok'),
    (57.5, 'stu2', 'the same phone, new account: the token moves',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('a', 30), 'android')$q$, 'ok'),
    (57.6, 'postgres', '… and now belongs to stu2 only',
     $q$select (string_agg(user_id::text, ',') = '{stu2}')::text from public.device_tokens
        where token = 'tok-' || repeat('a', 30)$q$, 'true'),
    (57.7, 'stu2', 'tokens are not readable',
     $q$select count(*)::text from public.device_tokens$q$, 'error:permission denied'),
    (57.8, 'anon', 'anon cannot register',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('b', 30), 'android')$q$, 'error:permission denied'),
    (57.9, 'stu1', 'unregistering someone else''s token does nothing',
     $q$select 'ok' from public.unregister_device_token('tok-' || repeat('a', 30))$q$, 'ok'),
    (58.1, 'postgres', '… it is still there',
     $q$select count(*)::text from public.device_tokens where token = 'tok-' || repeat('a', 30)$q$, '1'),
    (58.2, 'stu2', 'sign-out unregisters',
     $q$select 'ok' from public.unregister_device_token('tok-' || repeat('a', 30))$q$, 'ok'),
    (58.3, 'postgres', '… it is gone',
     $q$select count(*)::text from public.device_tokens where token = 'tok-' || repeat('a', 30)$q$, '0'),
    (58.4, 'stu1', 'unknown platform refused',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('b', 30), 'web')$q$, 'error:device_tokens_platform_check'),
    (58.5, 'stu1', 'stu1 registers a phone in Arabic (deletion check, 96.5)',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('b', 30), 'android', 'ar')$q$, 'ok'),
    (58.6, 'postgres', '… its pushes will be in Arabic',
     $q$select locale from public.device_tokens where token = 'tok-' || repeat('b', 30)$q$, 'ar'),
    (58.7, 'stu1', 'unknown language refused',
     $q$select 'ok' from public.register_device_token('tok-' || repeat('c', 30), 'android', 'en')$q$,
     'error:device_tokens_locale_check'),
    -- ── Before acceptance: no phone either way ──────────────────────────
    (60, 'stu1', 'student cannot see the employer phone',
     $q$select count(*)::text from public.profiles where id = '{emp1}'$q$, '0'),
    (61, 'emp1', 'employer cannot see the student phone',
     $q$select count(*)::text from public.profiles where id = '{stu1}'$q$, '0'),
    (62, 'emp1', 'contact function returns nothing yet',
     $q$select count(*)::text from public.application_contact(
        (select id from public.applications where student_id = '{stu1}'))$q$, '0'),
    (63, 'emp1', 'employer sees its applicant',
     $q$select count(*)::text from public.student_profiles where id = '{stu1}'$q$, '1'),
    (64, 'emp1', 'employer cannot see other students',
     $q$select count(*)::text from public.student_profiles where id = '{stu3}'$q$, '0'),
    (65, 'emp2', 'other employers cannot see the application',
     $q$select count(*)::text from public.applications where student_id = '{stu1}'$q$, '0'),
    (66, 'emp1', 'employer cannot change the match',
     $q$update public.applications set match = 100 where student_id = '{stu1}' returning 'ok'$q$,
     'error:permission denied'),
    -- ── Status flow, acceptance, places ──────────────────────────────────
    (70, 'emp1', 'opening marks it « Vue »',
     $q$update public.applications set status = 'viewed' where student_id = '{stu1}' returning status$q$,
     'viewed'),
    (70.5, 'postgres', '« Vue » notifies nobody',
     $q$select count(*)::text from public.notifications where user_id = '{stu1}'$q$, '0'),
    (71, 'emp1', 'cannot go back to « Envoyée »',
     $q$update public.applications set status = 'sent' where student_id = '{stu1}' returning status$q$,
     'error:invalid_transition'),
    (72, 'emp1', 'accept',
     $q$update public.applications set status = 'accepted' where student_id = '{stu1}' returning status$q$,
     'accepted'),
    (72.5, 'stu1', 'acceptance notifies the student',
     $q$select kind || ' ' || post_title from public.notifications$q$, 'application_accepted Serveur week-end'),
    (73, 'stu1', 'student now sees the employer phone',
     $q$select phone from public.application_contact(
        (select id from public.applications where student_id = auth.uid()))$q$, '+213770000001'),
    (74, 'emp1', 'employer now sees the student phone',
     $q$select phone from public.profiles where id = '{stu1}'$q$, '+213661000001'),
    (75, 'stu2', 'others still cannot see it',
     $q$select count(*)::text from public.profiles where id = '{emp1}'$q$, '0'),
    (76, 'emp1', 'one place taken',
     $q$select accepted_count || '/' || places || ' ' || status from public.posts where title = 'Serveur week-end'$q$,
     '1/2 open'),
    (77, 'stu2', 'stu2 applies to the weekend post',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Serveur week-end'), auth.uid()) returning 'ok'$q$,
     'ok'),
    (78, 'emp1', 'accepting the last place fills the post',
     $q$update public.applications set status = 'accepted'
        where student_id = '{stu2}' and post_id = (select id from public.posts where title = 'Serveur week-end')
        returning status$q$, 'accepted'),
    (79, 'emp1', 'post is now « Pourvue »',
     $q$select accepted_count || '/' || places || ' ' || status from public.posts where title = 'Serveur week-end'$q$,
     '2/2 filled'),
    (79.1, 'emp1', 'someone accepted: hours stay',
     $q$update public.posts set start_time = '09:00' where title = 'Serveur week-end' returning 'ok'$q$,
     'error:post_has_accepted'),
    (79.2, 'emp1', '… pay too',
     $q$update public.posts set pay_amount = 1000 where title = 'Serveur week-end' returning 'ok'$q$,
     'error:post_has_accepted'),
    (79.3, 'emp1', 'places never below the accepted count',
     $q$update public.posts set places = 1 where title = 'Serveur week-end' returning 'ok'$q$,
     'error:places_below_accepted'),
    (79.4, 'emp1', 'one more place opens it again',
     $q$update public.posts set places = 3 where title = 'Serveur week-end' returning status$q$, 'open'),
    (79.5, 'emp1', 'back to 2: « Pourvue » again',
     $q$update public.posts set places = 2 where title = 'Serveur week-end' returning status$q$, 'filled'),
    (80, 'stu3', 'applying to a filled post refused',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Serveur week-end'), auth.uid()) returning 'ok'$q$,
     'error:post_not_open'),
    (81, 'emp1', 'a filled post frees a slot for a new one',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Plonge dimanche', 'service', true, 1200, 'day', 'recurring', 64,
                '10:00', '16:00', 558, '12 rue Didouche', 1, 'Plonge le dimanche midi.') returning 'ok'$q$,
     'ok'),
    (82, 'emp1', 'close a post',
     $q$update public.posts set status = 'closed' where title = 'Caisse samedi' returning status$q$, 'closed'),
    (83, 'emp1', 'cannot reopen it',
     $q$update public.posts set status = 'open' where title = 'Caisse samedi' returning status$q$,
     'error:invalid_transition'),
    (83.1, 'emp1', 'a closed post cannot be edited',
     $q$update public.posts set title = 'Caisse samedi bis' where title = 'Caisse samedi' returning 'ok'$q$,
     'error:post_not_open'),
    (84, 'stu3', 'closed post leaves the feed',
     $q$select count(*)::text from public.feed() where title = 'Caisse samedi'$q$, '0'),
    (85, 'stu2', 'its applicant still sees it in « Mes candidatures »',
     $q$select status || ' ' || post_status from public.my_applications() where title = 'Caisse samedi'$q$,
     'sent closed'),
    (86, 'emp1', 'employer counts applicants',
     $q$select applicants || '/' || new_applicants from public.employer_posts() where title = 'Serveur week-end'$q$,
     '2/0'),
    (87, 'emp1', 'applicants of all my posts',
     $q$select count(*)::text from public.post_applicants()$q$, '3'),
    (87.1, 'emp1', 'the employer sees which applications have a CV (F6)',
     $q$select string_agg(coalesce(cv_language, '-'), ' ' order by cv_language nulls last)
          from public.post_applicants() where post_title = 'Serveur week-end'$q$, 'fr -'),
    (87.5, 'emp1', 'decline (post closed meanwhile)',
     $q$update public.applications set status = 'declined'
        where student_id = '{stu2}' and post_id = (select id from public.posts where title = 'Caisse samedi')
        returning status$q$, 'declined'),
    (87.6, 'stu2', 'the student got both decisions',
     $q$select string_agg(kind || ' ' || post_title, ', ' order by kind) from public.notifications$q$,
     'application_accepted Serveur week-end, application_declined Caisse samedi'),
    (88, 'emp1', 'students free within 10 km (count only)',
     $q$select public.available_students(558, 'recurring', null, null, 96::smallint, '08:00', '14:00')::text$q$,
     '1'),
    (89, 'stu1', 'students get no count',
     $q$select public.available_students(558, 'recurring', null, null, 96::smallint, '08:00', '14:00')::text$q$,
     '0'),
    -- ── D5 « Nous écrire » (no RETURNING: users may not read the table; the CTE
    -- gives EXECUTE … INTO a row) ───
    (89.1, 'stu1', 'a user writes to the team',
     $q$with i as (insert into public.support_messages (user_id, subject, message)
        values (auth.uid(), 'bug', 'La page ne se charge pas.')) select null::text$q$, 'null'),
    (89.2, 'stu1', 'not in someone else''s name',
     $q$insert into public.support_messages (user_id, subject, message)
        values ('{stu2}', 'bug', 'La page ne se charge pas.')$q$, 'error:row-level security'),
    (89.3, 'stu1', 'messages are not readable',
     $q$select count(*)::text from public.support_messages$q$, 'error:permission denied'),
    (89.4, 'stu1', 'too short refused',
     $q$insert into public.support_messages (user_id, subject, message)
        values (auth.uid(), 'other', 'aide')$q$, 'error:support_messages_message_check'),
    (89.5, 'stu1', 'the 6th message of the day is refused',
     $q$with i as (insert into public.support_messages (user_id, subject, message)
        select auth.uid(), 'other', 'Encore une question.' from generate_series(1, 5)) select null::text$q$,
     'error:too_many_messages'),
    (89.6, 'anon', 'anon cannot write',
     $q$insert into public.support_messages (user_id, subject, message)
        values ('{stu1}', 'bug', 'La page ne se charge pas.')$q$, 'error:permission denied'),
    -- ── Anonymous and account deletion ───────────────────────────────────
    (90, 'anon', 'anon cannot call the feed',
     $q$select count(*)::text from public.feed()$q$, 'error:permission denied'),
    (91, 'anon', 'anon cannot read posts',
     $q$select count(*)::text from public.posts$q$, 'error:permission denied'),
    (92, 'out', 'a user with no role sees no student',
     $q$select count(*)::text from public.student_profiles$q$, '0'),
    (93, 'stu1', 'delete my account',
     $q$select 'deleted' from public.delete_my_account()$q$, 'deleted'),
    (94, 'postgres', 'deletion removes the user and its applications',
     $q$select ((select count(*) from auth.users where id = '{stu1}')
              + (select count(*) from public.applications where student_id = '{stu1}'))::text$q$, '0'),
    (94.5, 'postgres', 'the accepted student''s place is free again (parity: fake_backend_test)',
     $q$select accepted_count || '/' || places || ' ' || status from public.posts
        where title = 'Serveur week-end'$q$, '1/2 open'),
    (95, 'emp1', 'delete an employer account (posts with applications)',
     $q$select 'deleted' from public.delete_my_account()$q$, 'deleted'),
    (96, 'postgres', 'deletion removes the user, the business and its posts',
     $q$select ((select count(*) from auth.users where id = '{emp1}')
              + (select count(*) from public.employer_profiles where id = '{emp1}')
              + (select count(*) from public.posts where employer_id = '{emp1}'))::text$q$, '0'),
    (96.5, 'postgres', 'deleted accounts leave no token or notification',
     $q$select ((select count(*) from public.device_tokens where user_id in ('{stu1}', '{emp1}'))
              + (select count(*) from public.notifications where user_id in ('{stu1}', '{emp1}')))::text$q$, '0'),
    -- ── Parity with lib/core/matching (test/unit/matching_test.dart) ────
    (100, 'postgres', 'weekend 8–14 vs Sat+Sun mornings = 480/720',
     $q$select round((private.availability(96, '08:00', '14:00', 17825792)).fit::numeric, 6)::text$q$, '0.666667'),
    (101, 'postgres', '… cells = those two mornings',
     $q$select (private.availability(96, '08:00', '14:00', 17825792)).cells::text$q$, '17825792'),
    (102, 'postgres', '+ Saturday afternoon = 600/720',
     $q$select round((private.availability(96, '08:00', '14:00', 19922944)).fit::numeric, 6)::text$q$, '0.833333'),
    (103, 'postgres', 'Friday 22–6 in Friday night = 1',
     $q$select (private.availability(16, '22:00', '06:00', 524288)).fit::text$q$, '1'),
    (104, 'postgres', 'Friday 22–6 vs Saturday night = 0',
     $q$select (private.availability(16, '22:00', '06:00', 8388608)).fit::text$q$, '0'),
    (105, 'postgres', 'Friday 23–9 vs Saturday morning = 60/600',
     $q$select round((private.availability(16, '23:00', '09:00', 1048576)).fit::numeric, 6)::text$q$, '0.100000'),
    (106, 'postgres', 'Monday 5–9 vs Monday morning = 0.25',
     $q$select (private.availability(1, '05:00', '09:00', 1)).fit::text$q$, '0.25'),
    (107, 'postgres', 'Monday 5–9 vs Sunday night = 0.25, cells = Sunday night',
     $q$select (a.fit || ' ' || a.cells) from private.availability(1, '05:00', '09:00', 134217728) a$q$,
     '0.25 134217728'),
    (108, 'postgres', 'Monday 5–9 vs both = 0.5',
     $q$select (private.availability(1, '05:00', '09:00', 134217729)).fit::text$q$, '0.5'),
    (109, 'postgres', '12–14 Nov 2026 = Thu+Fri+Sat',
     $q$select private.post_weekdays('once', '2026-11-12', '2026-11-14', 0::smallint)::text$q$, '56'),
    (110, 'postgres', '… 9–17 vs every afternoon = 900/1440',
     $q$select (private.availability(56, '09:00', '17:00', 35791394)).fit::text$q$, '0.625'),
    (111, 'postgres', 'a range of 7+ days covers the week',
     $q$select private.post_weekdays('once', '2026-12-01', '2026-12-20', 0::smallint)::text$q$, '127'),
    (112, 'postgres', 'skills: none required = 1, half = 0.5, case-blind custom, none owned = 0',
     $q$select concat_ws(' ', private.skills_fit('{}', '{service}'),
          private.skills_fit('{service,cashier}', '{service}'),
          private.skills_fit('{~Photo}', '{~photo}'), private.skills_fit('{barista}', '{}'))$q$, '1 0.5 1 0'),
    (113, 'postgres', 'score rounding (58, 100, 0, 0)',
     $q$select concat_ws(' ', private.match_score(480.0 / 720, 0.5, 7.5), private.match_score(1, 1, 0),
          private.match_score(0, 0, 15), private.match_score(0, 0, 40))$q$, '58 100 0 0'),
    -- ── Parity with lib/core/text/contact_guard.dart ─────────────────────
    (120, 'postgres', 'contact details detected',
     $q$select bool_and(public.has_contact_info(x))::text from unnest(array['0661 23 45 67', '+213661234567',
        '06.61.23.45.67', 'amina@mail.com', 'www.site.dz', 'insta: @amina', '021 23 45 67',
        '0661/23/45/67', '0661,23,45,67', '0661_23_45_67', '(0661) 23 45 67', '0661·23·45·67',
        '0 6 6 1 2 3 4 5 6 7', 'n° 661 23 45 67', E'0661\u200b23\u200b45\u200b67',
        '(+213) 661-23-45-67', '０６６１２３４５６７']) x$q$, 'true'),
    (121, 'postgres', 'ordinary text passes',
     $q$select bool_or(public.has_contact_info(x))::text from unnest(array['Master 1, 2 ans d''expérience',
        '8h-14h', '1 500 DA', 'Ouvert 7j/7 de 8h à 22h', 'Bac+3 en 2024',
        'Le 05/12/2026 - 12 places', 'De 07:00-15:00 ou 06:00-14:00', '500 / 600 / 700 DA',
        'Les 05, 06, 07, 08, 09 décembre']) x$q$, 'false'),
    -- ── Optional description, nearby feed (2026-12-12) ───────────────────
    (140, 'emp3', 'a post without a description is accepted',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places)
        values (auth.uid(), 'mission', 'Plonge Annaba', 'service', true, 1500, 'day', 'recurring', 96,
                '08:00', '14:00', 842, '1 cours de la Révolution', 1) returning description$q$, ''),
    (141, 'stu2', '« Pour toi » leaves out posts over 30 km away, « Tout » and its search keep them',
     $q$select concat_ws(' ',
          (select count(*) from public.feed(p_kind => 'mission', p_for_you => true) where title = 'Plonge Annaba'),
          (select count(*) from public.feed(p_kind => 'mission') where title = 'Plonge Annaba'),
          (select count(*) from public.feed(p_search => 'Plonge Annaba')))$q$, '0 1 1'),
    (142, 'stu2', 'that post is still returned when asked by id',
     $q$select count(*)::text from public.feed(p_id => (select id from public.posts where title = 'Plonge Annaba'))$q$,
     '1'),
    -- ── C8 suggestions, invitations, « Visible » (20261212120000) ────────
    -- stu1 and emp1 are deleted by now (93, 95): emp2 (Alger-Centre) posts a
    -- fresh weekend-morning mission; stu2 (Bab Ezzouar, ~11 km, every morning)
    -- fits it, stu3 has no free slot.
    (150, 'emp2', 'emp2 posts a weekend-morning mission',
     $q$insert into public.posts (employer_id, kind, title, category, paid, pay_amount, pay_unit, schedule,
        days, start_time, end_time, commune_id, address, places, description)
        values (auth.uid(), 'mission', 'Accueil C8', 'service', true, 1000, 'day', 'recurring', 96,
                '08:00', '12:00', 556, '3 rue Larbi Ben Mhidi', 2, 'Accueil le week-end.') returning 'ok'$q$, 'ok'),
    (151, 'emp2', 'C8 suggests a free student nearby',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu2}'$q$, '1'),
    (152, 'emp2', 'C8 leaves out a student with no matching slot',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu3}'$q$, '0'),
    (153, 'emp2', 'C8 shows a first name and initial only',
     $q$select short_name from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu2}'$q$, 'Karim T.'),
    (154, 'emp3', 'no suggestions for another employer''s post',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))$q$, '0'),
    (155, 'stu2', 'a student gets no suggestions',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))$q$, '0'),
    (156, 'emp2', 'employer invites a suggested student',
     $q$insert into public.invitations (post_id, student_id)
        values ((select id from public.posts where title = 'Accueil C8'), '{stu2}') returning 'ok'$q$, 'ok'),
    (157, 'emp2', 'cannot invite a student C8 does not show',
     $q$insert into public.invitations (post_id, student_id)
        values ((select id from public.posts where title = 'Accueil C8'), '{stu3}') returning 'ok'$q$,
     'error:row-level security'),
    (158, 'stu2', 'the invited student sees the invitation',
     $q$select count(*)::text from public.my_invitations() where title = 'Accueil C8'$q$, '1'),
    (159, 'stu3', 'another student does not see it',
     $q$select count(*)::text from public.invitations$q$, '0'),
    (160, 'stu2', 'a student turns « Visible par les employeurs » off',
     $q$update public.student_profiles set visible_to_employers = false where id = auth.uid() returning 'ok'$q$, 'ok'),
    (161, 'emp2', 'then C8 no longer shows them',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu2}'$q$, '0'),
    (162, 'stu2', 'and back on',
     $q$update public.student_profiles set visible_to_employers = true where id = auth.uid() returning 'ok'$q$, 'ok'),
    (163, 'stu2', 'the invited student applies',
     $q$insert into public.applications (post_id, student_id)
        values ((select id from public.posts where title = 'Accueil C8'), auth.uid()) returning 'ok'$q$, 'ok'),
    (164, 'emp2', 'an applicant leaves C8 (C6 shows them)',
     $q$select count(*)::text from public.post_suggestions((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu2}'$q$, '0'),
    (165, 'stu2', 'and the invitation leaves B10',
     $q$select count(*)::text from public.my_invitations() where title = 'Accueil C8'$q$, '0'),
    -- ── « CV importé » (stu3) ────────────────────────────────────────────
    (166, 'stu3', 'cannot join a CV file without having uploaded one',
     $q$insert into public.applications (post_id, student_id, cv_file)
        values ((select id from public.posts where title = 'Accueil C8'), auth.uid(), true) returning 'ok'$q$,
     'error:cv_file_missing'),
    (167, 'stu3', 'the uploaded file''s name is saved on the profile',
     $q$update public.student_profiles set cv_file_name = 'cv.pdf' where id = auth.uid() returning 'ok'$q$, 'ok'),
    (168, 'stu3', 'the file and the drawn CV cannot both be joined',
     $q$insert into public.applications (post_id, student_id, cv_file, cv_language)
        values ((select id from public.posts where title = 'Accueil C8'), auth.uid(), true, 'fr') returning 'ok'$q$,
     'error:applications_cv_one'),
    (169, 'stu3', 'the student joins their CV file',
     $q$insert into public.applications (post_id, student_id, cv_file)
        values ((select id from public.posts where title = 'Accueil C8'), auth.uid(), true) returning 'ok'$q$, 'ok'),
    (170, 'emp2', 'C6 / C7 see that the CV file is joined',
     $q$select cv_file::text from public.post_applicants((select id from public.posts where title = 'Accueil C8'))
        where student_id = '{stu3}'$q$, 'true'),
    (171, 'emp2', 'that employer may read the file',
     $q$select private.cv_file_joined('{stu3}')::text$q$, 'true'),
    (172, 'emp3', 'another employer may not',
     $q$select private.cv_file_joined('{stu3}')::text$q$, 'false'),
    (173, 'stu3', 'a student writes in their own CV folder',
     $q$insert into storage.objects (bucket_id, name) values ('cvs', auth.uid() || '/cv.pdf') returning 'ok'$q$, 'ok'),
    (174, 'stu3', 'not in another student''s folder',
     $q$insert into storage.objects (bucket_id, name) values ('cvs', '{stu2}/cv.pdf') returning 'ok'$q$,
     'error:row-level security'),
    (175, 'emp2', 'an employer cannot write in the CV bucket',
     $q$insert into storage.objects (bucket_id, name) values ('cvs', auth.uid() || '/cv.pdf') returning 'ok'$q$,
     'error:row-level security')
  ) as v(n, who, name, sql, expect) order by n
  loop
    total := total + 1;
    q := t.sql;
    for k, v in select key, value #>> '{}' from jsonb_each(ids) loop
      q := replace(q, '{' || k || '}', v);
    end loop;
    begin
      if t.who = 'anon' then
        perform set_config('request.jwt.claims', '{"role":"anon"}', true);
        perform set_config('role', 'anon', true);
      elsif t.who <> 'postgres' then
        perform set_config('request.jwt.claims',
          json_build_object('sub', ids->>t.who, 'role', 'authenticated')::text, true);
        perform set_config('role', 'authenticated', true);
      end if;
      execute q into got;
      perform set_config('role', 'none', true);
      got := coalesce(got, 'null');
      if t.expect not like 'error:%' and got = t.expect then
        ok_n := ok_n + 1;
        report := report || format(E'\nOK   %s %s', t.n, t.name);
      else
        report := report || format(E'\nFAIL %s %s — got %s, expected %s', t.n, t.name, got, t.expect);
      end if;
    exception when others then
      if t.expect like 'error:%' and sqlerrm ~ substr(t.expect, 7) then
        ok_n := ok_n + 1;
        report := report || format(E'\nOK   %s %s', t.n, t.name);
      else
        report := report || format(E'\nFAIL %s %s — error: %s, expected %s', t.n, t.name, sqlerrm, t.expect);
      end if;
    end;
  end loop;
  raise exception E'rules: %/% OK%', ok_n, total, report;
end
$rules$;

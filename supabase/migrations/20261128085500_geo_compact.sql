-- Commune names stay in the app (assets/data/communes.json, searched there);
-- the database keeps ids, wilaya and centres for distances.
alter table public.communes drop column name_fr, drop column name_ar;

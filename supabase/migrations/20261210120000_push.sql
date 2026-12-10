-- Push notifications (user, 2026-12-10): three kinds, sent by FCM.
--   application_received → the post's employer
--   application_accepted / application_declined → the student
-- Each one is a row of public.notifications (the future D1 list reads it).
-- Inserting the row asks the Edge Function « push » to send it, through
-- pg_net, with the URL and a shared secret kept in Vault. Without those two
-- secrets nothing is sent and everything else works. Texts hold no personal
-- data: kind + post title only (CLAUDE.md §3 « Analytics »). They are written
-- in the language of the phone's app (device_tokens.locale), sent by the app
-- with the token and again when the user changes language.

create extension if not exists pg_net with schema extensions;

-- ── Device tokens (one per phone; a phone signs in to one account) ──────
create table public.device_tokens (
  token text primary key check (char_length(token) between 20 and 4096),
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  locale text not null default 'fr' check (locale in ('fr', 'ar')),
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);
alter table public.device_tokens enable row level security;
-- No policy and no grant: only the functions below and the service role
-- (Edge Function) touch it.
revoke all on public.device_tokens from anon, authenticated;

-- Registers the caller's token. A token already held by another account
-- (same phone, new account) moves to the caller. Keeps 5 phones per account.
create or replace function private.register_device_token(
  p_token text, p_platform text, p_locale text default 'fr')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  insert into public.device_tokens (token, user_id, platform, locale)
  values (p_token, me, p_platform, p_locale)
  on conflict (token) do update
    set user_id = excluded.user_id, platform = excluded.platform,
        locale = excluded.locale, updated_at = now();
  delete from public.device_tokens
   where user_id = me
     and token not in (select token from public.device_tokens
                        where user_id = me order by updated_at desc limit 5);
end;
$$;

-- Sign-out: forgets the token, only if it is the caller's.
create or replace function private.unregister_device_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.device_tokens where token = p_token and user_id = (select auth.uid());
$$;

create or replace function public.register_device_token(
  p_token text, p_platform text, p_locale text default 'fr')
returns void
language sql
set search_path = ''
as $$ select private.register_device_token(p_token, p_platform, p_locale) $$;

create or replace function public.unregister_device_token(p_token text)
returns void
language sql
set search_path = ''
as $$ select private.unregister_device_token(p_token) $$;

revoke execute on function private.register_device_token(text, text, text),
  private.unregister_device_token(text),
  public.register_device_token(text, text, text),
  public.unregister_device_token(text) from public, anon;
grant execute on function private.register_device_token(text, text, text),
  private.unregister_device_token(text),
  public.register_device_token(text, text, text),
  public.unregister_device_token(text) to authenticated;

-- ── Notifications ───────────────────────────────────────────────────────
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  kind text not null check (kind in
    ('application_received', 'application_accepted', 'application_declined')),
  application_id uuid references public.applications (id) on delete cascade,
  post_id uuid references public.posts (id) on delete cascade,
  -- Copied: the push and the list still read well if the post is edited.
  post_title text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_application_idx on public.notifications (application_id);
create index notifications_post_idx on public.notifications (post_id);
alter table public.notifications enable row level security;

create policy notifications_select_own on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));
create policy notifications_update_own on public.notifications
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;

-- ── Made by the application triggers ────────────────────────────────────
create or replace function private.notify_application_received()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notifications (user_id, kind, application_id, post_id, post_title)
  select p.employer_id, 'application_received', new.id, p.id, p.title
    from public.posts p where p.id = new.post_id;
  return null;
end;
$$;

create or replace function private.notify_application_decided()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notifications (user_id, kind, application_id, post_id, post_title)
  select new.student_id, 'application_' || new.status, new.id, p.id, p.title
    from public.posts p where p.id = new.post_id;
  return null;
end;
$$;

create trigger applications_notify_received
  after insert on public.applications
  for each row execute function private.notify_application_received();

create trigger applications_notify_decided
  after update of status on public.applications
  for each row
  when (new.status is distinct from old.status and new.status in ('accepted', 'declined'))
  execute function private.notify_application_decided();

-- ── Sending: one async HTTP call per notification ───────────────────────
-- pg_net sends after commit, so a rolled-back change sends nothing. Any
-- failure here only logs a warning: a push must never block an application.
create or replace function private.send_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  url text;
  secret text;
begin
  select decrypted_secret into url from vault.decrypted_secrets where name = 'push_function_url';
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'push_secret';
  if url is null or secret is null then
    return null;
  end if;
  perform net.http_post(
    url := url,
    body := jsonb_build_object('notification_id', new.id),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', secret),
    timeout_milliseconds := 5000);
  return null;
exception when others then
  raise warning 'send_push: %', sqlerrm;
  return null;
end;
$$;

create trigger notifications_send_push
  after insert on public.notifications
  for each row execute function private.send_push();

revoke execute on function private.notify_application_received(),
  private.notify_application_decided(), private.send_push()
  from public, anon, authenticated;

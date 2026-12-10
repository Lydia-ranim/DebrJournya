-- D5 « Nous écrire »: messages to the team, read in the dashboard (Table
-- editor → support_messages). Users write their own, read none. 5 a day.
create table public.support_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  subject text not null check (subject in ('application', 'post', 'account', 'bug', 'other')),
  message text not null check (char_length(btrim(message)) between 10 and 2000),
  created_at timestamptz not null default now()
);
create index support_messages_user_idx on public.support_messages (user_id, created_at desc);
alter table public.support_messages enable row level security;

create policy support_messages_insert_own on public.support_messages
  for insert to authenticated with check (user_id = (select auth.uid()));

revoke all on public.support_messages from anon, authenticated;
grant insert (user_id, subject, message) on public.support_messages to authenticated;

create or replace function private.check_support_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select count(*) from public.support_messages
       where user_id = new.user_id and created_at > now() - interval '1 day') >= 5 then
    raise exception 'too_many_messages' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke execute on function private.check_support_message() from public, anon, authenticated;

create trigger support_messages_check
  before insert on public.support_messages
  for each row execute function private.check_support_message();

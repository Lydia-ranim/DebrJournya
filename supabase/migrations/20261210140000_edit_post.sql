-- F4 « Modifier l'annonce » (C5 → C3). The employer may change a post that
-- is not closed, with the same rules as a new one, except:
--   • the type (job / mission / event) never changes;
--   • once someone is accepted, the dates, hours and pay stay as they were
--     (the student agreed to them): 'post_has_accepted';
--   • places never go below the accepted count ('places_below_accepted'); the
--     post becomes « Pourvue » or « Ouverte » again from the new number.
-- Updates made by the triggers (accepting someone) are not checked here.

grant update (title, category, paid, pay_amount, pay_unit, schedule, date_start,
  date_end, days, start_time, end_time, commune_id, address, places, skills,
  languages, description) on public.posts to authenticated;

create or replace function private.guard_post_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_verified boolean;
begin
  if pg_trigger_depth() > 1 then
    new.updated_at := now();
    return new;
  end if;
  if new.status is distinct from old.status
     and not (new.status = 'closed' and old.status in ('open', 'filled')) then
    raise exception 'invalid_transition' using errcode = 'P0001';
  end if;
  if (new.title, new.category, new.paid, new.pay_amount, new.pay_unit, new.schedule,
      new.date_start, new.date_end, new.days, new.start_time, new.end_time,
      new.commune_id, new.address, new.places, new.skills, new.languages,
      new.description)
     is distinct from
     (old.title, old.category, old.paid, old.pay_amount, old.pay_unit, old.schedule,
      old.date_start, old.date_end, old.days, old.start_time, old.end_time,
      old.commune_id, old.address, old.places, old.skills, old.languages,
      old.description) then
    if old.status = 'closed' or new.status = 'closed' then
      raise exception 'post_not_open' using errcode = 'P0001';
    end if;
    if old.accepted_count > 0
       and (new.paid, new.pay_amount, new.pay_unit, new.schedule, new.date_start,
            new.date_end, new.days, new.start_time, new.end_time)
           is distinct from
           (old.paid, old.pay_amount, old.pay_unit, old.schedule, old.date_start,
            old.date_end, old.days, old.start_time, old.end_time) then
      raise exception 'post_has_accepted' using errcode = 'P0001';
    end if;
    if new.places < old.accepted_count then
      raise exception 'places_below_accepted' using errcode = 'P0001';
    end if;
    if not new.paid and old.paid then
      select verified into v_verified
        from public.employer_profiles where id = new.employer_id;
      if not coalesce(v_verified, false) then
        raise exception 'unpaid_needs_verification' using errcode = 'P0001';
      end if;
    end if;
    if new.schedule = 'once'
       and coalesce(new.date_end, new.date_start) < private.today() then
      raise exception 'post_in_past' using errcode = 'P0001';
    end if;
    new.status := case when old.accepted_count >= new.places then 'filled' else 'open' end;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

revoke execute on function private.guard_post_update() from public, anon, authenticated;

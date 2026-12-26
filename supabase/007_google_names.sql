-- Grocery Tracker · v20: Google sign-in names
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 003_profiles.sql first. Safe to run again.
--
-- A new account gets its profile from the sign-up details. Create account sends first_name and last_name.
-- Google may send given_name and family_name, or only a full name ("Maria Georgiou").
-- Order: our own names → Google's given/family names → the full name split at the first space.
-- Anything missing stays empty, and the app then shows the name screen. Names are cut to 20 characters.
-- A problem here must never block a sign-up.

create or replace function public.create_profile_for_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_full text := btrim(regexp_replace(coalesce(v_meta->>'full_name', v_meta->>'name', ''), '\s+', ' ', 'g'));
  v_first text;
  v_last text;
begin
  begin
    v_first := nullif(btrim(coalesce(v_meta->>'first_name', v_meta->>'given_name', '')), '');
    v_last := nullif(btrim(coalesce(v_meta->>'last_name', v_meta->>'family_name', '')), '');
    if v_first is null and v_last is null and v_full <> '' then
      v_first := split_part(v_full, ' ', 1);
      v_last := nullif(btrim(substr(v_full, length(v_first) + 1)), '');
    end if;
    insert into public.profiles (user_id, first_name, last_name)
    values (new.id, nullif(btrim(left(v_first, 20)), ''), nullif(btrim(left(v_last, 20)), ''))
    on conflict (user_id) do nothing;
  exception when others then
    null;
  end;
  return new;
end $$;

-- The trigger from 003 already calls this function; nothing else changes.

-- ===== CHECK =====
-- Should show one row: on_auth_user_created_profile
select tgname from pg_trigger where tgname = 'on_auth_user_created_profile';

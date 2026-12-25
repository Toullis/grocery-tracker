-- Grocery Tracker · v19: delete my account
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001–005 first. Safe to run again.
--
-- The app never calls this itself. The delete-account Edge Function does, after checking who is signing in:
--   1. delete_account_data(user)  → household data goes, feedback stays without who sent it
--   2. it deletes the returned photo files (storage files can only be deleted through the Storage API)
--   3. it deletes the login, which also removes the profile (on delete cascade)

create or replace function public.delete_account_data(p_user uuid) returns text[]
language plpgsql security definer set search_path = public as $$
declare
  v_household uuid;
  v_photos text[] := '{}';
begin
  -- An owner with other members must hand over first. Checked before anything is deleted.
  if exists (
    select 1 from public.household_members m
    where m.user_id = p_user and m.role = 'owner'
      and exists (select 1 from public.household_members o where o.household_id = m.household_id and o.user_id <> p_user)
  ) then
    raise exception 'Owner must hand over';
  end if;

  for v_household in select household_id from public.household_members where user_id = p_user loop
    if exists (select 1 from public.household_members where household_id = v_household and user_id <> p_user) then
      -- Shared: only this person leaves. The list stays with the others.
      delete from public.household_members where household_id = v_household and user_id = p_user;
    else
      -- Alone: the household goes, and with it its items and the membership (on delete cascade)
      v_photos := v_photos || coalesce((
        select array_agg(name) from storage.objects
        where bucket_id = 'item-photos' and split_part(name, '/', 1) = v_household::text
      ), '{}');
      delete from public.households where id = v_household;
    end if;
  end loop;

  -- Feedback stays, but without who sent it. user_id becomes empty when the login goes (on delete set null).
  update public.feedback
     set details = coalesce(details, '{}'::jsonb) - array['name', 'email', 'account', 'user_id']
   where user_id = p_user;

  return v_photos;
end $$;

-- Only the Edge Function (service role) may call it
revoke all on function public.delete_account_data(uuid) from public, anon, authenticated;
grant execute on function public.delete_account_data(uuid) to service_role;

-- ===== CHECK =====
-- Should show one row: delete_account_data | false | false
select p.proname,
       has_function_privilege('authenticated', p.oid, 'execute') as app_can_call,
       has_function_privilege('anon', p.oid, 'execute') as signed_out_can_call
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public' and p.proname = 'delete_account_data';

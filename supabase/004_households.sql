-- Grocery Tracker · step 8: invite codes, join, leave, remove, owner, rename
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001, 002 and 003 first. Safe to run again.
--
-- Rules: one household per person. Up to 6 members. Any member can invite or make a new code.
-- Only the owner can rename, change the owner and remove members. An owner with other members
-- must hand over before leaving or joining another household.
-- Every change goes through the functions below, never straight into the tables.

-- ===== ONLY THE FUNCTIONS MAY CHANGE THE NAME OR THE CODE =====
-- Members still update category_order directly (set_category_order). This stops a member's phone
-- from changing the name or the invite code the same way. The functions below run as the table
-- owner, not as "authenticated", so they pass.
create or replace function public.guard_household_update() returns trigger
language plpgsql as $$
begin
  if current_user = 'authenticated'
     and (new.name is distinct from old.name
          or new.invite_code is distinct from old.invite_code
          or new.created_by is distinct from old.created_by) then
    raise exception 'Not allowed';
  end if;
  return new;
end $$;

drop trigger if exists households_guard on public.households;
create trigger households_guard before update on public.households
  for each row execute function public.guard_household_update();

-- ===== HELPERS =====
create or replace function public.is_owner(p_household uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.household_members
    where household_id = p_household and user_id = auth.uid() and role = 'owner'
  );
$$;

-- Codes are 6 characters, without the look-alikes I, O, 0 and 1. Shown as "4KQ 7PX".
-- Typed codes may have spaces or small letters.
create or replace function public.clean_code(p_code text) returns text
language sql immutable as $$
  select upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
$$;

create or replace function public.make_code() returns text
language plpgsql volatile set search_path = public as $$
declare
  letters constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  code text;
begin
  loop
    code := '';
    for i in 1..6 loop
      code := code || substr(letters, 1 + floor(random() * length(letters))::int, 1);
    end loop;
    exit when not exists (select 1 from public.households where invite_code = code);
  end loop;
  return code;
end $$;

-- ===== MEMBERS (for the Household screen) =====
create or replace function public.household_members_info(p_household uuid)
returns table (user_id uuid, first_name text, role text, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
  select m.user_id, p.first_name, m.role, m.joined_at
  from public.household_members m
  left join public.profiles p on p.user_id = m.user_id
  where m.household_id = p_household
    and public.is_member(p_household)
  order by m.joined_at;
$$;

-- ===== INVITE CODE =====
-- The current code, made the first time someone asks for it
create or replace function public.get_invite_code(p_household uuid) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_code text;
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  select invite_code into v_code from public.households where id = p_household for update;
  if v_code is null then
    v_code := public.make_code();
    update public.households set invite_code = v_code where id = p_household;
  end if;
  return v_code;
end $$;

-- A new code: the old one stops working. People already in the household stay.
create or replace function public.new_invite_code(p_household uuid) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_code text;
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  perform 1 from public.households where id = p_household for update;
  v_code := public.make_code();
  update public.households set invite_code = v_code where id = p_household;
  return v_code;
end $$;

-- What a code leads to, for the Join warning. No rows = the code doesn't work.
create or replace function public.household_preview(p_code text)
returns table (household_id uuid, name text, member_count int, is_full boolean, already_member boolean)
language sql stable security definer set search_path = public as $$
  select h.id, h.name, count(m.user_id)::int, count(m.user_id) >= 6,
         bool_or(m.user_id = auth.uid())
  from public.households h
  left join public.household_members m on m.household_id = h.id
  where auth.uid() is not null
    and length(public.clean_code(p_code)) = 6
    and h.invite_code = public.clean_code(p_code)
  group by h.id, h.name;
$$;

-- ===== JOIN =====
-- Leaves every other household first. One the person was alone in is deleted with its items.
-- (Their photo files are removed by the app before it calls this.)
create or replace function public.join_household(p_code text) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_target uuid;
  v_old record;
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  select id into v_target from public.households
    where length(public.clean_code(p_code)) = 6 and invite_code = public.clean_code(p_code)
    for update;
  if v_target is null then
    raise exception 'Code not found';
  end if;
  if public.is_member(v_target) then
    return v_target;
  end if;
  if (select count(*) from public.household_members where household_id = v_target) >= 6 then
    raise exception 'Household full';
  end if;
  -- An owner with other members has to hand over first
  if exists (
    select 1 from public.household_members m
    where m.user_id = auth.uid() and m.role = 'owner'
      and exists (select 1 from public.household_members o where o.household_id = m.household_id and o.user_id <> auth.uid())
  ) then
    raise exception 'Owner must hand over';
  end if;

  for v_old in select household_id from public.household_members where user_id = auth.uid() loop
    delete from public.household_members where household_id = v_old.household_id and user_id = auth.uid();
    delete from public.households h where h.id = v_old.household_id
      and not exists (select 1 from public.household_members where household_id = h.id);
  end loop;

  insert into public.household_members (household_id, user_id, role) values (v_target, auth.uid(), 'member');
  return v_target;
end $$;

-- ===== LEAVE =====
-- The app then makes the person's new household itself (create_household), with a copy of the list
-- or a starter list, as they chose.
create or replace function public.leave_household(p_household uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_member(p_household) then
    raise exception 'Not a member';
  end if;
  if public.is_owner(p_household)
     and exists (select 1 from public.household_members where household_id = p_household and user_id <> auth.uid()) then
    raise exception 'Owner must hand over';
  end if;
  delete from public.household_members where household_id = p_household and user_id = auth.uid();
  delete from public.households h where h.id = p_household
    and not exists (select 1 from public.household_members where household_id = h.id);
end $$;

-- ===== OWNER ONLY =====
create or replace function public.remove_member(p_household uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_owner(p_household) then
    raise exception 'Only the owner can do this';
  end if;
  if p_user = auth.uid() then
    raise exception 'Use leave instead';
  end if;
  delete from public.household_members where household_id = p_household and user_id = p_user;
end $$;

create or replace function public.transfer_ownership(p_household uuid, p_new_owner uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_owner(p_household) then
    raise exception 'Only the owner can do this';
  end if;
  if p_new_owner = auth.uid() then
    return;
  end if;
  if not exists (select 1 from public.household_members where household_id = p_household and user_id = p_new_owner) then
    raise exception 'Not a member';
  end if;
  update public.household_members set role = 'member' where household_id = p_household and user_id = auth.uid();
  update public.household_members set role = 'owner' where household_id = p_household and user_id = p_new_owner;
end $$;

create or replace function public.rename_household(p_household uuid, p_name text) returns text
language plpgsql security definer set search_path = public as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
begin
  if not public.is_owner(p_household) then
    raise exception 'Only the owner can do this';
  end if;
  if char_length(v_name) not between 1 and 30 then
    raise exception 'Name must be 1 to 30 characters';
  end if;
  update public.households set name = v_name where id = p_household;
  return v_name;
end $$;

-- ===== LIVE UPDATES FOR THE MEMBER LIST =====
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'household_members') then
    alter publication supabase_realtime add table public.household_members;
  end if;
end $$;

-- ===== ACCESS =====
revoke all on function public.is_owner(uuid) from public, anon;
revoke all on function public.make_code() from public, anon, authenticated;
revoke all on function public.household_members_info(uuid) from public, anon;
revoke all on function public.get_invite_code(uuid) from public, anon;
revoke all on function public.new_invite_code(uuid) from public, anon;
revoke all on function public.household_preview(text) from public, anon;
revoke all on function public.join_household(text) from public, anon;
revoke all on function public.leave_household(uuid) from public, anon;
revoke all on function public.remove_member(uuid, uuid) from public, anon;
revoke all on function public.transfer_ownership(uuid, uuid) from public, anon;
revoke all on function public.rename_household(uuid, text) from public, anon;
grant execute on function public.is_owner(uuid) to authenticated;
grant execute on function public.household_members_info(uuid) to authenticated;
grant execute on function public.get_invite_code(uuid) to authenticated;
grant execute on function public.new_invite_code(uuid) to authenticated;
grant execute on function public.household_preview(text) to authenticated;
grant execute on function public.join_household(text) to authenticated;
grant execute on function public.leave_household(uuid) to authenticated;
grant execute on function public.remove_member(uuid, uuid) to authenticated;
grant execute on function public.transfer_ownership(uuid, uuid) to authenticated;
grant execute on function public.rename_household(uuid, text) to authenticated;

-- ===== CHECK =====
-- Should show 10 rows: the new functions.
select proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and proname in ('is_owner', 'household_members_info', 'get_invite_code', 'new_invite_code',
  'household_preview', 'join_household', 'leave_household', 'remove_member', 'transfer_ownership', 'rename_household')
order by proname;

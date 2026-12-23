-- Grocery Tracker · profiles: first and last name, plus the optional "About you" answers
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001_grocery_list.sql first. Safe to run again.

-- ===== PROFILES (one row per account) =====
-- Names may be empty here (e.g. a future Google sign-in without names): the app then asks for them.
-- Answers are stored as short codes; the app shows the words. Empty = not answered.
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  first_name text check (char_length(first_name) between 1 and 20),
  last_name text check (char_length(last_name) between 1 and 20),
  gender text check (gender in ('male', 'female', 'other', 'prefer_not')),
  age_group text check (age_group in ('under_25', '25_34', '35_44', '45_54', '55_64', '65_plus', 'prefer_not')),
  marital_status text check (marital_status in ('single', 'married', 'living_together', 'widowed', 'prefer_not')),
  household_size smallint check (household_size between 1 and 6),   -- 6 means "6+"
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

-- ===== A PROFILE FOR EVERY NEW ACCOUNT =====
-- The app sends first_name and last_name with the sign-up. Google sends given_name and family_name.
-- A problem here must never block a sign-up: the app asks for the name later instead.
create or replace function public.create_profile_for_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  begin
    insert into public.profiles (user_id, first_name, last_name)
    values (
      new.id,
      nullif(btrim(left(btrim(coalesce(new.raw_user_meta_data->>'first_name', new.raw_user_meta_data->>'given_name', '')), 20)), ''),
      nullif(btrim(left(btrim(coalesce(new.raw_user_meta_data->>'last_name', new.raw_user_meta_data->>'family_name', '')), 20)), '')
    )
    on conflict (user_id) do nothing;
  exception when others then
    null;
  end;
  return new;
end $$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile after insert on auth.users
  for each row execute function public.create_profile_for_new_user();

-- Accounts made before this step get an empty profile, so the app asks them for their name
insert into public.profiles (user_id)
select id from auth.users
on conflict (user_id) do nothing;

-- ===== SECURITY RULES: each person sees and changes only their own profile =====
alter table public.profiles enable row level security;

drop policy if exists "profiles: read own" on public.profiles;
create policy "profiles: read own" on public.profiles
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "profiles: add own" on public.profiles;
create policy "profiles: add own" on public.profiles
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "profiles: change own" on public.profiles;
create policy "profiles: change own" on public.profiles
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
-- No delete rule: the profile goes when the account is deleted (on delete cascade).

-- ===== FIRST NAMES OF A HOUSEHOLD (for the Household screen) =====
-- Members see each other's first name only, never the "About you" answers.
create or replace function public.household_first_names(p_household uuid)
returns table (user_id uuid, first_name text)
language sql stable security definer set search_path = public as $$
  select m.user_id, p.first_name
  from public.household_members m
  left join public.profiles p on p.user_id = m.user_id
  where m.household_id = p_household
    and public.is_member(p_household);
$$;

-- ===== ACCESS =====
grant select, insert, update on public.profiles to authenticated;
revoke all on function public.household_first_names(uuid) from public, anon;
revoke all on function public.create_profile_for_new_user() from public, anon, authenticated;
grant execute on function public.household_first_names(uuid) to authenticated;

-- ===== CHECK =====
-- Should show: profiles | true, and how many accounts have a profile.
select tablename, rowsecurity from pg_tables where schemaname = 'public' and tablename = 'profiles';
select count(*) as profiles from public.profiles;

-- Grocery Tracker · step 6: grocery list in the cloud (households, items, sync)
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Safe to run again: it only creates what is missing and replaces the functions and rules.

-- ===== CATEGORIES (fixed list; ids match the app) =====
create table if not exists public.categories (
  id text primary key,
  name text not null,
  default_order int not null
);

insert into public.categories (id, name, default_order) values
  ('fruit_veg', 'Fruit & vegetables', 1),
  ('bakery', 'Bakery', 2),
  ('dairy_coldcuts', 'Dairy & cold cuts', 3),
  ('meat_fish', 'Meat & fish', 4),
  ('frozen', 'Frozen', 5),
  ('pantry', 'Pantry', 6),
  ('breakfast', 'Breakfast & spreads', 7),
  ('snacks', 'Snacks & sweets', 8),
  ('coffee_tea', 'Coffee & tea', 9),
  ('drinks', 'Drinks', 10),
  ('alcohol', 'Alcohol', 11),
  ('household', 'Cleaning & household', 12),
  ('personal_care', 'Personal care', 13),
  ('baby', 'Baby', 14),
  ('pets', 'Pets', 15),
  ('other', 'Other', 16)
on conflict (id) do update set name = excluded.name, default_order = excluded.default_order;

-- ===== HOUSEHOLDS AND MEMBERS =====
-- The category order lives on the household (one list per household, newest change wins).
create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'Our home' check (char_length(name) between 1 and 40),
  invite_code text unique,                                    -- used in step 8
  category_order text[] not null default '{}',
  category_order_updated_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

create table if not exists public.household_members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);
create index if not exists household_members_user_idx on public.household_members (user_id);

-- ===== ITEMS =====
-- id comes from the phone (the local uuid), so the same item keeps its id everywhere.
-- updated_at = when the item was edited on a phone (decides which edit wins).
-- server_updated_at = when the server received it (used to fetch only what changed).
create table if not exists public.items (
  id uuid primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  category_id text not null references public.categories(id),
  name text not null check (char_length(name) between 1 and 100),
  qty int not null default 0 check (qty between 0 and 99),
  is_done boolean not null default false,
  note text check (note is null or char_length(note) <= 120),  -- app allows 50; older notes up to 120
  photo_path text,                                             -- used in step 7
  created_at timestamptz not null default now(),
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default now()
);
create index if not exists items_household_sync_idx on public.items (household_id, server_updated_at);

create or replace function public.touch_server_updated_at() returns trigger
language plpgsql as $$
begin
  new.server_updated_at := now();
  return new;
end $$;

drop trigger if exists items_touch on public.items;
create trigger items_touch before insert or update on public.items
  for each row execute function public.touch_server_updated_at();

-- ===== MEMBERSHIP CHECK (used by every security rule) =====
-- security definer so the rules on household_members don't call themselves in a loop.
create or replace function public.is_member(p_household uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.household_members
    where household_id = p_household and user_id = auth.uid()
  );
$$;

-- ===== CREATE A HOUSEHOLD (first sign-in) =====
-- Uses the phone's household id, so the phone's items keep pointing at the right household.
create or replace function public.create_household(
  p_id uuid,
  p_name text default 'Our home',
  p_category_order text[] default '{}'
) returns uuid
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  if exists (select 1 from public.households where id = p_id) then
    if public.is_member(p_id) then
      return p_id;                                   -- already created (e.g. a retry)
    end if;
    raise exception 'Household id already in use';
  end if;
  insert into public.households (id, name, category_order, created_by)
    values (p_id, coalesce(nullif(trim(p_name), ''), 'Our home'), coalesce(p_category_order, '{}'), auth.uid());
  insert into public.household_members (household_id, user_id, role)
    values (p_id, auth.uid(), 'owner');
  return p_id;
end $$;

-- ===== SYNC: SEND ITEMS (newest edit wins) =====
-- Runs with the caller's rights, so the security rules below still apply.
create or replace function public.sync_items(p_items jsonb) returns void
language sql security invoker set search_path = public as $$
  insert into public.items as t
    (id, household_id, category_id, name, qty, is_done, note, photo_path, updated_at, deleted_at)
  select id, household_id, category_id, name, qty, is_done, note, photo_path, updated_at, deleted_at
  from jsonb_populate_recordset(null::public.items, p_items)
  on conflict (id) do update set
    category_id = excluded.category_id,
    name        = excluded.name,
    qty         = excluded.qty,
    is_done     = excluded.is_done,
    note        = excluded.note,
    photo_path  = excluded.photo_path,
    updated_at  = excluded.updated_at,
    deleted_at  = excluded.deleted_at
  where t.updated_at < excluded.updated_at;
$$;

-- ===== SYNC: CATEGORY ORDER (newest change wins) =====
create or replace function public.set_category_order(
  p_household uuid,
  p_order text[],
  p_updated_at timestamptz
) returns void
language sql security invoker set search_path = public as $$
  update public.households
     set category_order = p_order,
         category_order_updated_at = p_updated_at
   where id = p_household
     and category_order_updated_at < p_updated_at;
$$;

-- ===== SECURITY RULES (row level security) =====
alter table public.categories enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.items enable row level security;

drop policy if exists "categories: anyone signed in can read" on public.categories;
create policy "categories: anyone signed in can read" on public.categories
  for select to authenticated using (true);

drop policy if exists "households: members can read" on public.households;
create policy "households: members can read" on public.households
  for select to authenticated using (public.is_member(id));

drop policy if exists "households: members can update" on public.households;
create policy "households: members can update" on public.households
  for update to authenticated using (public.is_member(id)) with check (public.is_member(id));

drop policy if exists "members: see own rows and co-members" on public.household_members;
create policy "members: see own rows and co-members" on public.household_members
  for select to authenticated using (user_id = auth.uid() or public.is_member(household_id));

drop policy if exists "items: members can read" on public.items;
create policy "items: members can read" on public.items
  for select to authenticated using (public.is_member(household_id));

drop policy if exists "items: members can add" on public.items;
create policy "items: members can add" on public.items
  for insert to authenticated with check (public.is_member(household_id));

drop policy if exists "items: members can change" on public.items;
create policy "items: members can change" on public.items
  for update to authenticated using (public.is_member(household_id)) with check (public.is_member(household_id));
-- No delete rule on purpose: deleting sets deleted_at, so the delete reaches every phone.

-- ===== ACCESS FOR THE APP (signed-in users only) =====
grant select on public.categories to authenticated;
grant select, update on public.households to authenticated;
grant select on public.household_members to authenticated;
grant select, insert, update on public.items to authenticated;

revoke all on function public.create_household(uuid, text, text[]) from public, anon;
revoke all on function public.sync_items(jsonb) from public, anon;
revoke all on function public.set_category_order(uuid, text[], timestamptz) from public, anon;
grant execute on function public.create_household(uuid, text, text[]) to authenticated;
grant execute on function public.sync_items(jsonb) to authenticated;
grant execute on function public.set_category_order(uuid, text[], timestamptz) to authenticated;
grant execute on function public.is_member(uuid) to authenticated;

-- ===== LIVE UPDATES (Supabase Realtime) =====
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'items') then
    alter publication supabase_realtime add table public.items;
  end if;
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'households') then
    alter publication supabase_realtime add table public.households;
  end if;
end $$;

-- ===== CHECK =====
-- Should list 4 tables with row level security = true.
select tablename, rowsecurity from pg_tables
 where schemaname = 'public' and tablename in ('categories', 'households', 'household_members', 'items')
 order by tablename;

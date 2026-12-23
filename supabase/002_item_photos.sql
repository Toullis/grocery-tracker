-- Grocery Tracker · step 7: item photos
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001_grocery_list.sql first. Safe to run again.

-- ===== PHOTO BUCKET (private) =====
-- Photos are stored as  {household_id}/{item_id}/{random}.jpg
-- The phone shrinks them first (about 1280px, a few hundred KB), so 2 MB is plenty.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('item-photos', 'item-photos', false, 2097152, array['image/jpeg', 'image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- ===== WHO CAN TOUCH A PHOTO FILE =====
-- True when the first folder of the file path is a household the signed-in user belongs to.
-- Compared as text, so a badly named file is simply refused instead of causing an error.
create or replace function public.is_member_path(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.household_members
    where household_id::text = split_part(p_name, '/', 1) and user_id = auth.uid()
  );
$$;

drop policy if exists "item photos: members can view" on storage.objects;
create policy "item photos: members can view" on storage.objects
  for select to authenticated
  using (bucket_id = 'item-photos' and public.is_member_path(name));

drop policy if exists "item photos: members can add" on storage.objects;
create policy "item photos: members can add" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'item-photos' and public.is_member_path(name));

drop policy if exists "item photos: members can delete" on storage.objects;
create policy "item photos: members can delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'item-photos' and public.is_member_path(name));
-- No update rule on purpose: every new photo gets a new file name, files are never overwritten.

-- ===== SET OR CLEAR AN ITEM'S PHOTO =====
-- The only way photo_path changes. Returns the path it replaced (or null),
-- so the app knows exactly which old file to delete, even if another phone changed it meanwhile.
-- It does NOT change updated_at: a photo change must not beat or lose to someone's other edits.
-- server_updated_at still moves (trigger), so other phones pick it up.
create or replace function public.set_item_photo(p_item uuid, p_path text) returns text
language plpgsql security invoker set search_path = public as $$
declare
  v_household uuid;
  v_deleted timestamptz;
  v_old text;
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  select household_id, deleted_at, photo_path into v_household, v_deleted, v_old
    from public.items where id = p_item for update;
  if not found then
    raise exception 'Item not found';
  end if;
  if p_path is not null then
    if v_deleted is not null then
      raise exception 'Item is deleted';
    end if;
    if p_path !~ ('^' || v_household::text || '/' || p_item::text || '/[A-Za-z0-9_-]{6,40}\.(jpg|webp)$') then
      raise exception 'Bad photo path';
    end if;
  end if;
  update public.items set photo_path = p_path where id = p_item;
  return v_old;
end $$;

-- ===== SYNC: photo_path is no longer sent by phones =====
-- Same as step 6, except photo_path: a new item starts with no photo,
-- and a synced edit never touches the photo (only set_item_photo does).
create or replace function public.sync_items(p_items jsonb) returns void
language sql security invoker set search_path = public as $$
  insert into public.items as t
    (id, household_id, category_id, name, qty, is_done, note, photo_path, updated_at, deleted_at)
  select id, household_id, category_id, name, qty, is_done, note, null, updated_at, deleted_at
  from jsonb_populate_recordset(null::public.items, p_items)
  on conflict (id) do update set
    category_id = excluded.category_id,
    name        = excluded.name,
    qty         = excluded.qty,
    is_done     = excluded.is_done,
    note        = excluded.note,
    updated_at  = excluded.updated_at,
    deleted_at  = excluded.deleted_at
  where t.updated_at < excluded.updated_at;
$$;

-- ===== ACCESS =====
revoke all on function public.set_item_photo(uuid, text) from public, anon;
revoke all on function public.is_member_path(text) from public, anon;
grant execute on function public.set_item_photo(uuid, text) to authenticated;
grant execute on function public.is_member_path(text) to authenticated;

-- ===== CHECK =====
-- Should show one row: item-photos | false | 2097152, and 3 rules.
select id, public, file_size_limit from storage.buckets where id = 'item-photos';
select policyname from pg_policies
 where schemaname = 'storage' and tablename = 'objects' and policyname like 'item photos:%'
 order by policyname;

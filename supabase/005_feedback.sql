-- Grocery Tracker · v18: feedback
-- Run once in Supabase: SQL Editor → New query → paste all → Run.
-- Needs 001-004 first. Safe to run again.
--
-- People can only ADD feedback (and its photos). Nobody can read it through the app:
-- you read it in the Supabase dashboard, and an email reaches you for each one.

-- ===== FEEDBACK =====
-- id comes from the phone, so a retry after a lost connection can't save the same feedback twice.
create table if not exists public.feedback (
  id uuid primary key,
  user_id uuid default auth.uid() references auth.users(id) on delete set null,
  description text not null check (char_length(btrim(description)) between 1 and 2000),
  attachments text[] not null default '{}' check (cardinality(attachments) <= 3),
  details jsonb not null default '{}',             -- app version, screen, phone, sync state... (see the app)
  created_at timestamptz not null default now(),
  emailed_at timestamptz                           -- set by the feedback-email function
);

alter table public.feedback enable row level security;

-- Only for yourself, and photos only from your own folder for this feedback
drop policy if exists "feedback: add own" on public.feedback;
create policy "feedback: add own" on public.feedback
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and emailed_at is null
    and not exists (
      select 1 from unnest(attachments) as a(path)
      where a.path not like auth.uid()::text || '/' || id::text || '/%'
    )
  );
-- No read, change or delete rules: the app never reads feedback back.

grant insert on public.feedback to authenticated;

-- ===== FEEDBACK PHOTOS (private) =====
-- Stored as {user_id}/{feedback_id}/{1-3}.jpg. Shrunk on the phone like item photos, so 2 MB is plenty.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('feedback-photos', 'feedback-photos', false, 2097152, array['image/jpeg', 'image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "feedback photos: add own" on storage.objects;
create policy "feedback photos: add own" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'feedback-photos' and split_part(name, '/', 1) = auth.uid()::text);
-- No read rule: only the email function (with the service key) opens them.

-- ===== CHECK =====
-- Should show: feedback | true, then feedback-photos | false.
select tablename, rowsecurity from pg_tables where schemaname = 'public' and tablename = 'feedback';
select id, public from storage.buckets where id = 'feedback-photos';

-- =====================================================================
-- Migration 0006 : Profile photos (avatars)
-- Project        : UTS Campus Safety Reporter
-- Owner          : Member 4 (Supabase + REST API + Web Admin)
--
-- HOW TO APPLY (no CLI needed):
--   Supabase Dashboard -> SQL Editor -> New query -> paste this whole file -> Run.
--   Safe to run more than once.
--
-- WHAT THIS FILE DOES
--   1. Creates a PRIVATE bucket "avatars" (max 2 MB, JPG / PNG / WebP).
--   2. Each logged-in user may upload, read, replace and delete files ONLY
--      inside their own folder "<their user id>/". Nobody else can see them.
--   The app stores the file path in the user's auth metadata (avatar_path)
--   and the display name in full_name. No table changes are needed.
-- =====================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  false,                                         -- PRIVATE
  2097152,                                       -- 2 MB
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "avatars: upload to own folder" on storage.objects;
drop policy if exists "avatars: read own"             on storage.objects;
drop policy if exists "avatars: update own"           on storage.objects;
drop policy if exists "avatars: delete own"           on storage.objects;

create policy "avatars: upload to own folder"
  on storage.objects for insert
  to authenticated
  with check (
        bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "avatars: read own"
  on storage.objects for select
  to authenticated
  using (
        bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "avatars: update own"
  on storage.objects for update
  to authenticated
  using (
        bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
        bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "avatars: delete own"
  on storage.objects for delete
  to authenticated
  using (
        bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

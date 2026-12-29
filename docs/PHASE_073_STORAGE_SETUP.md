# African Connect 0.7.3 — Chat file storage setup

The app uploads to a **private** Supabase Storage bucket named `chat-files`.

## 1. Apply the database migration

Apply `supabase/migrations/0026_chat_file_attachments.sql`. It adds the file metadata columns and message type validation, and explicitly grants authenticated users USAGE on the private schema plus EXECUTE on both conversation membership helpers.

The hosted project's `storage.objects` and `storage.buckets` tables are owned by `supabase_storage_admin`; the connected SQL migration runner is not their owner. Do not change those table owners. Create the bucket and policies through the Supabase Dashboard Storage UI instead.

## 2. Create the bucket

1. Open the African Connect project in the Supabase Dashboard.
2. Open **Storage** → **New bucket**.
3. Name: `chat-files`.
4. Keep **Public bucket** OFF (private).
5. Set **File size limit** to **25 MB** (26,214,400 bytes).
6. Leave allowed MIME types unrestricted so images, videos, MP3/audio, PDF, Word, Excel, ZIP and other file types can be sent.
7. Create the bucket.

## 3. Add Storage policies in the Dashboard

Open **Storage** → **Policies** → select `chat-files`. Add these policies for the `storage.objects` table. Use the policy builder's expression fields.

**SELECT — Conversation members read chat files**

USING:
```sql
bucket_id = 'chat-files'
and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
```

**INSERT — Conversation members upload own chat files**

WITH CHECK:
```sql
bucket_id = 'chat-files'
and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
and (storage.foldername(name))[2] = (select auth.uid())::text
```

**DELETE — Owners delete own chat files**

USING:
```sql
bucket_id = 'chat-files'
and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
and (storage.foldername(name))[2] = (select auth.uid())::text
```

The app stores objects at `conversation_id/user_id/unique-id-filename`. This means every conversation member can read a file, but only the uploader can create or delete objects in their own folder. Keep the bucket private.

## 4. Verify before testing

- Confirm bucket `chat-files` exists, is private, and has a 25 MB limit.
- Confirm the three policies above are active.
- Run:
```sql
select
  has_function_privilege('authenticated', 'private.is_conversation_member(uuid, uuid)', 'EXECUTE') as private_member_execute,
  has_function_privilege('authenticated', 'public.is_conversation_member(uuid, uuid)', 'EXECUTE') as public_member_execute;
```
Both values should be `true`.

Then install v0.7.3 and test image, video, MP3, PDF, DOCX, XLSX, ZIP and unknown file types; 25 MB accepted; larger files rejected; non-members denied; text and voice notes still work.

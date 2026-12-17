import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
Deno.serve(async (req) => {
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\\s+/i, "");
  if (!token) return Response.json({ error: "Unauthorized" }, { status: 401 });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: { user }, error } = await admin.auth.getUser(token);
  if (error || !user) return Response.json({ error: "Unauthorized" }, { status: 401 });
  // Remove user-owned Storage objects before deleting the Auth identity.
  const { data: objects, error: objectError } = await admin.schema("storage").from("objects").select("bucket_id,name").like("name", user.id + "/%");
  if (objectError) return Response.json({ error: "Could not prepare account data deletion: " + objectError.message }, { status: 500 });
  const byBucket = new Map<string, string[]>();
  for (const item of objects ?? []) byBucket.set(item.bucket_id, [...(byBucket.get(item.bucket_id) ?? []), item.name]);
  for (const [bucket, names] of byBucket) {
    const { error: storageError } = await admin.storage.from(bucket).remove(names);
    if (storageError) return Response.json({ error: "Could not delete stored account files: " + storageError.message }, { status: 500 });
  }
  const { error: deletionError } = await admin.auth.admin.deleteUser(user.id);
  if (deletionError) return Response.json({ error: deletionError.message }, { status: 500 });
  return Response.json({ deleted: true, removedFiles: objects?.length ?? 0 });
});

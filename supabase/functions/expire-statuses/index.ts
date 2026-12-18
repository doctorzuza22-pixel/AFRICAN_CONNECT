import { createClient } from "npm:@supabase/supabase-js@2.120.1";

const projectUrl = Deno.env.get("SUPABASE_URL")!;
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const publicApiKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const admin = createClient(projectUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  // This endpoint only purges rows whose 24-hour expiry has passed.
  // Require the project's public API key so random unauthenticated traffic
  // cannot trigger repeated cleanup work.
  if (request.headers.get("apikey") !== publicApiKey) {
    return new Response("Unauthorized", { status: 401 });
  }

  const cutoff = new Date().toISOString();
  const { data: expired, error: readError } = await admin
    .from("statuses")
    .select("id,media_path")
    .lte("expires_at", cutoff)
    .limit(1000);

  if (readError) {
    return Response.json({ error: readError.message }, { status: 500 });
  }
  if (!expired?.length) {
    return Response.json({ deletedStatuses: 0, deletedFiles: 0 });
  }

  const paths = [...new Set(expired.map((row) => row.media_path).filter(Boolean))] as string[];
  let deletedFiles = 0;
  if (paths.length) {
    for (let i = 0; i < paths.length; i += 1000) {
      const batch = paths.slice(i, i + 1000);
      const { error } = await admin.storage.from("status-media").remove(batch);
      if (error) {
        return Response.json({ error: error.message, deletedStatuses: 0 }, { status: 500 });
      }
      deletedFiles += batch.length;
    }
  }

  const ids = expired.map((row) => row.id);
  const { error: deleteError } = await admin.from("statuses").delete().in("id", ids);
  if (deleteError) {
    return Response.json({ error: deleteError.message, deletedFiles }, { status: 500 });
  }

  return Response.json({ deletedStatuses: ids.length, deletedFiles });
});

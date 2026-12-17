import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
Deno.serve(async (req) => {
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return Response.json({ error: "Unauthorized" }, { status: 401 });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: { user }, error } = await admin.auth.getUser(token);
  if (error || !user) return Response.json({ error: "Unauthorized" }, { status: 401 });
  const { error: deletionError } = await admin.auth.admin.deleteUser(user.id);
  if (deletionError) return Response.json({ error: deletionError.message }, { status: 500 });
  return Response.json({ deleted: true });
});

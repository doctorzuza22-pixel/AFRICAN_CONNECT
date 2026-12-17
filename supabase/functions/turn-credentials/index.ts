import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
Deno.serve(async (req) => {
  const auth = req.headers.get("Authorization") ?? "";
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: auth } } });
  const { data: { user }, error } = await supabase.auth.getUser();
  if (error || !user) return Response.json({ error: "Unauthorized" }, { status: 401 });
  const urls = (Deno.env.get("TURN_URLS") ?? "").split(",").map(v => v.trim()).filter(Boolean); const secret = Deno.env.get("TURN_SHARED_SECRET");
  if (!urls.length || !secret) return Response.json({ iceServers: [] });
  const username = (Math.floor(Date.now() / 1000) + 3600) + ":" + user.id;
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-1" }, false, ["sign"]);
  const signature = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(username));
  const credential = btoa(String.fromCharCode(...new Uint8Array(signature)));
  return Response.json({ iceServers: [{ urls, username, credential }] });
});

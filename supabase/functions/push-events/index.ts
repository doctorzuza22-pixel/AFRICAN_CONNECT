import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });

  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const authorization = req.headers.get("Authorization") ?? "";
    const authClient = createClient(url, anonKey, { global: { headers: { Authorization: authorization } } });
    const { data: { user }, error: authError } = await authClient.auth.getUser();
    if (authError || !user) return Response.json({ error: "Unauthorized" }, { status: 401, headers: cors });

    const body = await req.json();
    const callId = typeof body?.callId === "string" ? body.callId : "";
    if (!callId) return Response.json({ error: "callId is required" }, { status: 400, headers: cors });

    const admin = createClient(url, serviceKey);
    const { data: call, error: callError } = await admin
      .from("calls")
      .select("id,caller_id,receiver_id,status,call_type")
      .eq("id", callId)
      .maybeSingle();
    if (callError) throw callError;
    if (!call || call.caller_id !== user.id || call.status !== "ringing") {
      return Response.json({ error: "Call not found or caller is not authorised" }, { status: 403, headers: cors });
    }

    const { data: tokens, error: tokenError } = await admin
      .from("push_tokens")
      .select("expo_push_token")
      .eq("user_id", call.receiver_id);
    if (tokenError) throw tokenError;
    const messages = (tokens ?? []).map((row: { expo_push_token: string }) => ({
      to: row.expo_push_token,
      sound: "default",
      title: call.call_type === "video" ? "Incoming video call" : "Incoming voice call",
      body: "African Connect · Tap to answer",
      data: { kind: "call", callId: call.id },
      channelId: "calls",
      priority: "high",
      ttl: 45,
    }));
    if (!messages.length) return Response.json({ sent: 0, reason: "Receiver has no registered push token" }, { headers: cors });

    const response = await fetch("https://exp.host/--/api/v2/push/send", {
      method: "POST",
      headers: { Accept: "application/json", "Content-Type": "application/json" },
      body: JSON.stringify(messages),
    });
    if (!response.ok) throw new Error("Expo Push API returned " + response.status + ": " + await response.text());
    return Response.json({ sent: messages.length }, { headers: cors });
  } catch (error) {
    return Response.json({ error: String(error) }, { status: 500, headers: cors });
  }
});

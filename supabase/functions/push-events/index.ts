import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-webhook-secret" };
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const expected = Deno.env.get("PUSH_WEBHOOK_SECRET");
  if (!expected || req.headers.get("x-webhook-secret") !== expected) return new Response("Unauthorized", { status: 401, headers: cors });
  try {
    const payload = await req.json(); const record = payload.record ?? {};
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    let recipients: string[] = []; let title = "ZuzaChat"; let body = "You have a new notification."; let data: Record<string, unknown> = {}; let channelId = "messages";
    if (payload.table === "messages" && payload.type === "INSERT") {
      if (!record.conversation_id || !record.sender_id) return new Response("Ignored", { headers: cors });
      const [{ data: members }, { data: conversation }] = await Promise.all([
        supabase.from("conversation_members").select("user_id").eq("conversation_id", record.conversation_id).neq("user_id", record.sender_id),
        supabase.from("conversations").select("title").eq("id", record.conversation_id).maybeSingle()
      ]);
      recipients = (members ?? []).map((m: any) => m.user_id); title = conversation?.title || "New message";
      body = record.message_type === "voice" ? "Sent you a voice note" : String(record.body ?? "Sent you a message").slice(0, 120);
      data = { kind: "message", conversationId: record.conversation_id };
    } else if (payload.table === "calls" && payload.type === "INSERT" && record.status === "ringing") {
      recipients = record.receiver_id ? [record.receiver_id] : []; title = record.call_type === "video" ? "Incoming video call" : "Incoming voice call";
      body = "Tap to open ZuzaChat and answer."; data = { kind: "call", callId: record.id }; channelId = "calls";
    } else return new Response("Ignored", { headers: cors });
    if (!recipients.length) return new Response("No recipients", { headers: cors });
    const { data: tokens, error } = await supabase.from("push_tokens").select("expo_push_token,user_id").in("user_id", recipients); if (error) throw error;
    const messages = (tokens ?? []).map((t: any) => ({ to: t.expo_push_token, sound: "default", title, body, data, channelId, priority: channelId === "calls" ? "high" : "default", ttl: channelId === "calls" ? 45 : 86400 }));
    for (let i = 0; i < messages.length; i += 100) { const response = await fetch("https://exp.host/--/api/v2/push/send", { method: "POST", headers: { "Accept": "application/json", "Content-Type": "application/json" }, body: JSON.stringify(messages.slice(i, i + 100)) }); if (!response.ok) throw new Error("Expo Push API returned " + response.status + ": " + await response.text()); }
    return Response.json({ sent: messages.length }, { headers: cors });
  } catch (error) { return Response.json({ error: String(error) }, { status: 500, headers: cors }); }
});

// Adds and removes people's sign-ins for the admin screen.
// Every request is first checked against the database rules using the caller's own sign-in,
// so only an admin who has passed both sign-in steps gets as far as the service key.
import { createClient } from "npm:@supabase/supabase-js@2";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const reply = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers });
  if (req.method !== "POST") return reply(405, { error: "Not allowed." });
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return reply(401, { error: "Sign in first." });

  const url = Deno.env.get("SUPABASE_URL")!;
  const noSession = { auth: { persistSession: false, autoRefreshToken: false } };
  const asCaller = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { ...noSession, global: { headers: { Authorization: auth } } });
  const access = await asCaller.rpc("my_access");
  if (access.error || !access.data?.ok || access.data.role !== "admin") return reply(403, { error: "Only an admin can do this." });
  const caller = await asCaller.auth.getUser(auth.slice(7));
  const me = caller.data.user?.email?.toLowerCase();
  if (!me) return reply(401, { error: "Sign in again." });

  let body: { action?: string; email?: string; role?: string };
  try { body = await req.json(); } catch { return reply(400, { error: "Bad request." }); }
  const email = String(body.email ?? "").trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) return reply(400, { error: "That is not an email address." });
  const service = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, noSession);

  if (body.action === "add") {
    if (!["admin", "editor", "viewer"].includes(String(body.role))) return reply(400, { error: "Choose a role." });
    // The account has no password. The person sets one after proving they can read the email.
    const made = await service.auth.admin.createUser({ email, email_confirm: true });
    if (made.error && made.error.code !== "email_exists") return reply(400, { error: made.error.message });
    const added = await asCaller.from("members").insert({ email, role: body.role });
    if (added.error) return reply(400, { error: added.error.code === "23505" ? "That person already has access." : added.error.message });
    return reply(200, { ok: true });
  }
  if (body.action === "remove") {
    if (email === me) return reply(400, { error: "You cannot remove yourself." });
    const row = await asCaller.from("members").select("user_id").eq("email", email).maybeSingle();
    if (row.error) return reply(400, { error: row.error.message });
    if (!row.data) return reply(404, { error: "That person does not have access." });
    const gone = await asCaller.from("members").delete().eq("email", email);
    if (gone.error) return reply(400, { error: gone.error.message });
    if (row.data.user_id) {
      const del = await service.auth.admin.deleteUser(row.data.user_id);
      if (del.error) return reply(200, { ok: true, note: "Access is removed, but the sign-in itself could not be deleted." });
    }
    return reply(200, { ok: true });
  }
  return reply(400, { error: "Unknown request." });
});

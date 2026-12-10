// Shared helpers for ELANPLAIR-UP Edge Functions.
// The service-role key is only ever available here, on the server, via Supabase function secrets.
import { createClient, SupabaseClient } from "npm:@supabase/supabase-js@2";

export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-bootstrap-token",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

export class HttpError extends Error {
  constructor(public status: number, public code: string, message?: string) {
    super(message ?? code);
  }
}

export function env(name: string, fallback?: string): string {
  const v = Deno.env.get(name) ?? fallback;
  if (v === undefined || v === "") throw new HttpError(500, "SERVER_MISCONFIGURED", `Missing secret ${name}`);
  return v;
}

/** Usernames are mapped to synthetic e-mail identities inside Supabase Auth. */
export function usernameToEmail(username: string): string {
  const domain = Deno.env.get("USERNAME_EMAIL_DOMAIN") ?? "users.elanplair.invalid";
  return `${username.trim().toLowerCase()}@${domain}`;
}

export const USERNAME_RE = /^[A-Za-z0-9_.-]{3,32}$/;

/** Password policy shared by account creation, resets and self-service change. */
export function validatePassword(pw: unknown): string {
  if (typeof pw !== "string") throw new HttpError(400, "PASSWORD_REQUIRED");
  if (pw.length < 8 || pw.length > 72) throw new HttpError(400, "PASSWORD_LENGTH");
  if (!/[A-Za-z]/.test(pw) || !/[0-9]/.test(pw)) throw new HttpError(400, "PASSWORD_WEAK");
  return pw;
}

export function serviceClient(): SupabaseClient {
  return createClient(env("SUPABASE_URL"), env("SUPABASE_SERVICE_ROLE_KEY"), {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export function anonClient(): SupabaseClient {
  return createClient(env("SUPABASE_URL"), env("SUPABASE_ANON_KEY"), {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export interface Caller {
  id: string;
  username: string;
  role: "admin" | "student";
  status: "active" | "blocked";
  must_change_password: boolean;
  email: string;
}

/** Resolves the calling user from the bearer JWT and loads their profile with the service role. */
export async function getCaller(req: Request, admin: SupabaseClient): Promise<Caller> {
  const auth = req.headers.get("Authorization") ?? "";
  const token = auth.replace(/^Bearer\s+/i, "");
  if (!token) throw new HttpError(401, "UNAUTHENTICATED");
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) throw new HttpError(401, "UNAUTHENTICATED");
  const { data: profile, error: pErr } = await admin
    .from("profiles")
    .select("id, username, role, status, must_change_password")
    .eq("id", data.user.id)
    .single();
  if (pErr || !profile) throw new HttpError(403, "NO_PROFILE");
  if (profile.status !== "active") throw new HttpError(403, "ACCOUNT_BLOCKED");
  return { ...profile, email: data.user.email ?? "" } as Caller;
}

/** Server-side admin gate. Admins must have replaced their temporary password first. */
export async function requireAdmin(req: Request, admin: SupabaseClient): Promise<Caller> {
  const caller = await getCaller(req, admin);
  if (caller.role !== "admin") throw new HttpError(403, "ADMIN_ONLY");
  if (caller.must_change_password) throw new HttpError(403, "PASSWORD_CHANGE_REQUIRED");
  return caller;
}

export async function audit(
  admin: SupabaseClient,
  actor: { id: string | null; username: string | null },
  action: string,
  target: { id?: string | null; username?: string | null } = {},
  details: Record<string, unknown> = {},
): Promise<void> {
  // Never include passwords or tokens in details.
  await admin.from("admin_audit_log").insert({
    admin_id: actor.id,
    admin_username: actor.username,
    action,
    target_user_id: target.id ?? null,
    target_username: target.username ?? null,
    details,
  });
}

export function handle(fn: (req: Request) => Promise<Response>) {
  return async (req: Request): Promise<Response> => {
    if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
    if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);
    try {
      return await fn(req);
    } catch (e) {
      if (e instanceof HttpError) return json({ error: e.code, message: e.message }, e.status);
      console.error(e);
      return json({ error: "INTERNAL" }, 500);
    }
  };
}

/** Constant-time string comparison for shared secrets. */
export function safeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const x = enc.encode(a);
  const y = enc.encode(b);
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) {
    diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  }
  return diff === 0;
}

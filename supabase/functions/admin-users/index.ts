// Administrator-only account management. This is the ONLY way accounts are created.
// Public sign-up is disabled in Supabase Auth (see supabase/config.toml and the README).
//
// POST body: { action, ...params }
//   create          { username, password, full_name?, school?, grade?, role?, permissions? }
//   update          { user_id, full_name?, school?, grade?, username? }
//   reset_password  { user_id, password }               -> user must change it at next login
//   block           { user_id }
//   unblock         { user_id }
//   delete          { user_id }
//   set_permissions { user_id, permissions }
//   set_role        { user_id, role }
import {
  audit, Caller, handle, HttpError, json, requireAdmin, serviceClient, USERNAME_RE, usernameToEmail,
  validatePassword,
} from "../_shared/common.ts";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

const PERMISSION_KEYS = ["simulation", "lessons", "leaderboard", "show_on_leaderboard"] as const;

function cleanText(v: unknown, max = 120): string | null {
  if (v === undefined || v === null) return null;
  const s = String(v).trim();
  return s.length === 0 ? null : s.slice(0, max);
}

function cleanPermissions(v: unknown): Record<string, boolean> {
  const out: Record<string, boolean> = {};
  if (v && typeof v === "object") {
    for (const k of PERMISSION_KEYS) {
      const val = (v as Record<string, unknown>)[k];
      if (typeof val === "boolean") out[k] = val;
    }
  }
  return out;
}

async function loadTarget(admin: SupabaseClient, userId: unknown) {
  if (typeof userId !== "string" || !/^[0-9a-f-]{36}$/i.test(userId)) throw new HttpError(400, "INVALID_USER_ID");
  const { data, error } = await admin.from("profiles").select("*").eq("id", userId).single();
  if (error || !data) throw new HttpError(404, "USER_NOT_FOUND");
  return data;
}

async function remainingActiveAdmins(admin: SupabaseClient, excluding: string): Promise<number> {
  const { count } = await admin.from("profiles").select("id", { count: "exact", head: true })
    .eq("role", "admin").eq("status", "active").neq("id", excluding);
  return count ?? 0;
}

async function handleAction(admin: SupabaseClient, caller: Caller, body: Record<string, unknown>) {
  const actor = { id: caller.id, username: caller.username };
  switch (body.action) {
    case "create": {
      const username = String(body.username ?? "").trim();
      if (!USERNAME_RE.test(username)) throw new HttpError(400, "INVALID_USERNAME");
      const password = validatePassword(body.password);
      const role = body.role === "admin" ? "admin" : "student";
      const { data: existing } = await admin.from("profiles").select("id").ilike("username", username).maybeSingle();
      if (existing) throw new HttpError(409, "USERNAME_TAKEN");

      const { data: created, error } = await admin.auth.admin.createUser({
        email: usernameToEmail(username),
        password,
        email_confirm: true,
        app_metadata: { role },
        user_metadata: { username },
      });
      if (error || !created.user) throw new HttpError(400, "CREATE_FAILED", error?.message);

      const profile = {
        id: created.user.id,
        username,
        full_name: cleanText(body.full_name),
        school: cleanText(body.school),
        grade: cleanText(body.grade, 20),
        role,
        status: "active",
        must_change_password: true,
        created_by: caller.id,
        permissions: {
          simulation: true, lessons: true, leaderboard: true, show_on_leaderboard: true,
          ...cleanPermissions(body.permissions),
        },
      };
      const { error: pErr } = await admin.from("profiles").insert(profile);
      if (pErr) {
        await admin.auth.admin.deleteUser(created.user.id);
        throw new HttpError(500, "PROFILE_FAILED", pErr.message);
      }
      await audit(admin, actor, "account_created", { id: created.user.id, username }, { role });
      return { ok: true, user_id: created.user.id };
    }

    case "update": {
      const target = await loadTarget(admin, body.user_id);
      const patch: Record<string, unknown> = { updated_at: new Date().toISOString() };
      for (const k of ["full_name", "school", "grade"]) {
        if (k in body) patch[k] = cleanText(body[k], k === "grade" ? 20 : 120);
      }
      if (typeof body.username === "string" && body.username.trim() !== target.username) {
        const username = body.username.trim();
        if (!USERNAME_RE.test(username)) throw new HttpError(400, "INVALID_USERNAME");
        const { data: clash } = await admin.from("profiles").select("id").ilike("username", username)
          .neq("id", target.id).maybeSingle();
        if (clash) throw new HttpError(409, "USERNAME_TAKEN");
        const { error } = await admin.auth.admin.updateUserById(target.id, {
          email: usernameToEmail(username), email_confirm: true, user_metadata: { username },
        });
        if (error) throw new HttpError(400, "UPDATE_FAILED", error.message);
        patch.username = username;
      }
      const { error } = await admin.from("profiles").update(patch).eq("id", target.id);
      if (error) throw new HttpError(400, "UPDATE_FAILED", error.message);
      const changed = Object.keys(patch).filter((k) => k !== "updated_at");
      await audit(admin, actor, "account_updated", { id: target.id, username: target.username }, { fields: changed });
      return { ok: true };
    }

    case "reset_password": {
      const target = await loadTarget(admin, body.user_id);
      const password = validatePassword(body.password);
      const { error } = await admin.auth.admin.updateUserById(target.id, { password });
      if (error) throw new HttpError(400, "UPDATE_FAILED", error.message);
      await admin.from("profiles").update({ must_change_password: true, updated_at: new Date().toISOString() })
        .eq("id", target.id);
      await audit(admin, actor, "password_reset", { id: target.id, username: target.username });
      return { ok: true };
    }

    case "block":
    case "unblock": {
      const target = await loadTarget(admin, body.user_id);
      const blocking = body.action === "block";
      if (blocking && target.id === caller.id) throw new HttpError(400, "CANNOT_BLOCK_SELF");
      if (blocking && target.role === "admin" && (await remainingActiveAdmins(admin, target.id)) === 0) {
        throw new HttpError(400, "LAST_ADMIN");
      }
      // Ban at the Auth level (no new logins / token refresh) AND mark the profile (RLS denies data).
      const { error } = await admin.auth.admin.updateUserById(target.id, {
        ban_duration: blocking ? "876000h" : "none",
      });
      if (error) throw new HttpError(400, "UPDATE_FAILED", error.message);
      await admin.from("profiles").update({
        status: blocking ? "blocked" : "active", updated_at: new Date().toISOString(),
      }).eq("id", target.id);
      if (blocking) {
        await admin.from("app_sessions").update({ ended_at: new Date().toISOString(), end_reason: "blocked" })
          .eq("user_id", target.id).is("ended_at", null);
      }
      await audit(admin, actor, blocking ? "account_blocked" : "account_unblocked",
        { id: target.id, username: target.username });
      return { ok: true };
    }

    case "delete": {
      const target = await loadTarget(admin, body.user_id);
      if (target.id === caller.id) throw new HttpError(400, "CANNOT_DELETE_SELF");
      if (target.role === "admin" && (await remainingActiveAdmins(admin, target.id)) === 0) {
        throw new HttpError(400, "LAST_ADMIN");
      }
      const { error } = await admin.auth.admin.deleteUser(target.id); // cascades to profile and data
      if (error) throw new HttpError(400, "DELETE_FAILED", error.message);
      await audit(admin, actor, "account_deleted", { id: target.id, username: target.username });
      return { ok: true };
    }

    case "set_permissions": {
      const target = await loadTarget(admin, body.user_id);
      const permissions = { ...(target.permissions ?? {}), ...cleanPermissions(body.permissions) };
      await admin.from("profiles").update({ permissions, updated_at: new Date().toISOString() }).eq("id", target.id);
      await audit(admin, actor, "permissions_changed", { id: target.id, username: target.username }, { permissions });
      return { ok: true };
    }

    case "set_role": {
      const target = await loadTarget(admin, body.user_id);
      const role = body.role === "admin" ? "admin" : "student";
      if (target.id === caller.id) throw new HttpError(400, "CANNOT_CHANGE_OWN_ROLE");
      if (target.role === "admin" && role === "student" && (await remainingActiveAdmins(admin, target.id)) === 0) {
        throw new HttpError(400, "LAST_ADMIN");
      }
      await admin.auth.admin.updateUserById(target.id, { app_metadata: { role } });
      await admin.from("profiles").update({ role, updated_at: new Date().toISOString() }).eq("id", target.id);
      await audit(admin, actor, "role_changed", { id: target.id, username: target.username }, { role });
      return { ok: true };
    }

    default:
      throw new HttpError(400, "UNKNOWN_ACTION");
  }
}

Deno.serve(handle(async (req) => {
  const admin = serviceClient();
  const caller = await requireAdmin(req, admin);
  const body = await req.json().catch(() => null);
  if (!body || typeof body !== "object") throw new HttpError(400, "INVALID_BODY");
  return json(await handleAction(admin, caller, body as Record<string, unknown>));
}));

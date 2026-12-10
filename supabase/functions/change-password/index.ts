// Self-service password change for any signed-in user (required at first login).
// Verifies the current password server-side, applies the password policy, clears the
// must_change_password flag, revokes the user's other sessions and records the event.
import {
  anonClient, audit, getCaller, handle, HttpError, json, serviceClient, validatePassword,
} from "../_shared/common.ts";

Deno.serve(handle(async (req) => {
  const admin = serviceClient();
  const caller = await getCaller(req, admin);
  const body = await req.json().catch(() => ({}));
  const current = String(body.current_password ?? "");
  const next = validatePassword(body.new_password);
  if (current === next) throw new HttpError(400, "PASSWORD_SAME");

  // Verify the current password with a throwaway client (no session persisted).
  const verifier = anonClient();
  const { error: signErr } = await verifier.auth.signInWithPassword({ email: caller.email, password: current });
  if (signErr) throw new HttpError(400, "CURRENT_PASSWORD_WRONG");
  await verifier.auth.signOut().catch(() => {});

  const { error } = await admin.auth.admin.updateUserById(caller.id, { password: next });
  if (error) throw new HttpError(400, "UPDATE_FAILED", error.message);

  await admin.from("profiles")
    .update({ must_change_password: false, updated_at: new Date().toISOString() })
    .eq("id", caller.id);
  await admin.from("auth_events").insert({ user_id: caller.id, event: "password_changed" });

  // Sign out every other session of this user.
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  await admin.auth.admin.signOut(token, "others").catch(() => {});

  if (caller.role === "admin") {
    await audit(admin, { id: caller.id, username: caller.username }, "admin_password_changed",
      { id: caller.id, username: caller.username });
  }
  return json({ ok: true });
}));

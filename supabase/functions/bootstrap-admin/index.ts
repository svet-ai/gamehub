// One-time creation of the first administrator.
//
// Credentials are NOT in the repository or the app. They are read from function secrets:
//   ADMIN_BOOTSTRAP_USERNAME, ADMIN_BOOTSTRAP_PASSWORD, BOOTSTRAP_TOKEN
// The caller must send header `x-bootstrap-token: <BOOTSTRAP_TOKEN>`.
// The function refuses to run once any administrator exists, and the created admin is forced to
// change the password at first login (admin rights stay disabled until then).
import {
  audit, env, handle, HttpError, json, safeEqual, serviceClient, USERNAME_RE, usernameToEmail,
} from "../_shared/common.ts";

Deno.serve(handle(async (req) => {
  const expected = env("BOOTSTRAP_TOKEN");
  const given = req.headers.get("x-bootstrap-token") ?? "";
  if (expected.length < 24) throw new HttpError(500, "BOOTSTRAP_TOKEN_TOO_SHORT");
  if (!safeEqual(given, expected)) throw new HttpError(401, "BAD_BOOTSTRAP_TOKEN");

  const username = env("ADMIN_BOOTSTRAP_USERNAME").trim();
  const password = env("ADMIN_BOOTSTRAP_PASSWORD");
  if (!USERNAME_RE.test(username)) throw new HttpError(400, "INVALID_USERNAME");
  if (password.length < 6) throw new HttpError(400, "PASSWORD_LENGTH");

  const admin = serviceClient();
  const { count, error: cErr } = await admin
    .from("profiles").select("id", { count: "exact", head: true }).eq("role", "admin");
  if (cErr) throw cErr;
  if ((count ?? 0) > 0) throw new HttpError(409, "ADMIN_ALREADY_EXISTS");

  const { data: created, error } = await admin.auth.admin.createUser({
    email: usernameToEmail(username),
    password, // hashed by Supabase Auth (bcrypt); never stored in plaintext
    email_confirm: true,
    app_metadata: { role: "admin" },
    user_metadata: { username },
  });
  if (error || !created.user) throw new HttpError(400, "CREATE_FAILED", error?.message);

  const { error: pErr } = await admin.from("profiles").insert({
    id: created.user.id,
    username,
    full_name: "Administrator",
    role: "admin",
    status: "active",
    must_change_password: true,
  });
  if (pErr) {
    await admin.auth.admin.deleteUser(created.user.id);
    throw new HttpError(500, "PROFILE_FAILED", pErr.message);
  }

  await audit(admin, { id: created.user.id, username }, "bootstrap_admin", { id: created.user.id, username });
  return json({ ok: true, username, must_change_password: true });
}));

# Administrator setup

ELANPLAIR-UP keeps all accounts on the device; there is no server. No username or password is built
into the app.

1. **First start:** when the app opens on a device with no accounts, it shows **Create the
   administrator**. Choose a username (3–32 letters, digits, `_`, `.` or `-`) and a password
   (8+ characters with letters and digits), then confirm. You are signed in as administrator.
2. **Students:** open Profile → Admin panel → Users and create each student's account with a
   temporary password. The student must change it at first login. There is no self-registration.
3. **Staying signed in:** closing the app, restarting the phone or updating the APK keeps the user
   signed in. Only Logout (Profile, with confirmation) or blocking/deleting the account ends the session.
   Logging out never deletes results, bookmarks, mistakes or question history.

## Security notes

* Passwords are stored only as salted PBKDF2-SHA256 hashes in the app's private storage.
* Five wrong passwords lock that username for five minutes; failed logins appear in the login history.
* Every admin action re-checks that the signed-in account is an active administrator, and all admin
  actions are written to the audit log (Admin → Logs) with search and date filters.
* The last active administrator cannot be blocked, deleted or demoted.

## Important limitations

* Accounts, results and logs exist **only on the device where they were created**. Each phone or
  tablet has its own administrator and accounts; nothing is shared between devices.
* Uninstalling the app (or "Clear storage" in Android settings) erases all accounts and progress.
  Updating the APK keeps everything.
* Lost administrator password: another administrator on the same device can reset it in Users. If
  there is no other administrator, the only way is to clear the app's storage, which erases all data.

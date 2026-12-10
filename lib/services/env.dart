/// Build-time configuration passed with --dart-define. Nothing secret lives in the app:
/// the Supabase anon key is a public, RLS-restricted key; the service-role key never leaves the server.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Usernames map to synthetic auth identities `<username>@<domain>`; must match the Edge Function secret.
  static const usernameDomain =
      String.fromEnvironment('USERNAME_EMAIL_DOMAIN', defaultValue: 'users.elanplair.invalid');

  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static String emailFor(String username) => '${username.trim().toLowerCase()}@$usernameDomain';
}

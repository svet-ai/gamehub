<?php
declare(strict_types=1);

/**
 * End-to-end API test against a real MySQL/MariaDB database and PHP's built-in web server.
 *
 *   TEST_DB_NAME=elan_test TEST_DB_USER=elan TEST_DB_PASSWORD=... php server/tests/api_test.php
 *
 * The database named in TEST_DB_NAME is emptied first. It must be a throwaway test database.
 */

$root = dirname(__DIR__, 2);
$db = [
    'host' => getenv('TEST_DB_HOST') ?: '127.0.0.1',
    'name' => getenv('TEST_DB_NAME') ?: 'elan_test',
    'user' => getenv('TEST_DB_USER') ?: 'elan',
    'password' => getenv('TEST_DB_PASSWORD') ?: '',
];
if (!str_contains($db['name'], 'test')) {
    fwrite(STDERR, "Refusing to use a database whose name does not contain 'test'.\n");
    exit(2);
}

// Empty the test database.
$pdo = new PDO("mysql:host={$db['host']};dbname={$db['name']};charset=utf8mb4", $db['user'], $db['password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN) as $t) {
    $pdo->exec("DROP TABLE `$t`");
}
$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');

// Assemble the site like the deploy does, with a test config.
$site = sys_get_temp_dir() . '/elan_site_' . bin2hex(random_bytes(4));
exec(escapeshellarg("$root/server/build.sh") . ' ' . escapeshellarg($site), $o, $rc);
if ($rc !== 0) {
    fwrite(STDERR, "build.sh failed\n");
    exit(1);
}
$installToken = bin2hex(random_bytes(16));
$config = [
    'db_host' => $db['host'], 'db_port' => 3306, 'db_name' => $db['name'], 'db_user' => $db['user'], 'db_password' => $db['password'],
    'install_token' => $installToken, 'admin_username' => 'Head_Admin', 'admin_initial_password' => 'first1',
    'bank_dir' => "$site/api/_private/bank", 'migrations_dir' => "$site/api/_private/migrations",
    'backup_dir' => "$site/backups", 'require_https' => false, 'allowed_origins' => [],
];
file_put_contents("$site/api/_private/lib/config.php", '<?php return ' . var_export($config, true) . ';');

$port = 18000 + random_int(0, 999);
$server = proc_open(['php', '-S', "127.0.0.1:$port", '-t', $site], [1 => ['file', '/dev/null', 'w'], 2 => ['file', '/dev/null', 'w']], $pipes);
register_shutdown_function(function () use ($server, $site) {
    proc_terminate($server);
    exec('rm -rf ' . escapeshellarg($site));
});
usleep(400_000);

$failures = 0;
$checks = 0;
function check(bool $ok, string $what): void
{
    global $failures, $checks;
    $checks++;
    if (!$ok) {
        $failures++;
        echo "FAIL: $what\n";
    }
}

function call(string $route, ?array $body = null, ?string $token = null, string $method = 'POST'): array
{
    global $port;
    $headers = "Content-Type: application/json\r\n";
    if ($token) {
        $headers .= "Authorization: Bearer $token\r\n";
    }
    $ctx = stream_context_create(['http' => [
        'method' => $method, 'header' => $headers, 'content' => $body === null ? '' : json_encode($body),
        'ignore_errors' => true, 'timeout' => 60,
    ]]);
    $raw = file_get_contents("http://127.0.0.1:$port/api/$route", false, $ctx);
    preg_match('#HTTP/\S+ (\d+)#', $http_response_header[0] ?? '', $m);
    return ['status' => (int)($m[1] ?? 0), 'body' => json_decode((string)$raw, true) ?? ['raw' => $raw]];
}

// ---- install ----
$r = call('system/health', null, null, 'GET');
check($r['status'] === 200 && $r['body']['ok'] === true, 'health');
check(call('system/install', ['token' => 'wrong-token-wrong-token-wrong'])['status'] === 403, 'install rejects a wrong token');
$r = call('system/install', ['token' => $installToken]);
check($r['status'] === 200, 'install runs: ' . json_encode($r['body']));
check(($r['body']['migration']['applied'] ?? []) === ['001_init'], 'migration 001 applied');
check(($r['body']['admin']['created'] ?? false) === true, 'first admin created');
$imported = array_sum(array_column($r['body']['import'] ?? [], 'imported'));
$stale = array_sum(array_column($r['body']['import'] ?? [], 'disabled_stale'));
$fileItems = array_sum(array_column($r['body']['import'] ?? [], 'file_items'));
check($imported > 0 && $imported === $fileItems, "all bundled questions imported ($imported of $fileItems)");
$again = call('system/install', ['token' => $installToken]);
check(($again['body']['migration']['applied'] ?? null) === [] && ($again['body']['admin']['created'] ?? true) === false, 'install is idempotent');
check((int)$pdo->query('SELECT COUNT(*) FROM questions')->fetchColumn() === $imported, 'question rows not duplicated by a second install');
check($stale === 0, 'nothing disabled on a fresh install');
// A bundled question that disappears from the files is switched off (not deleted) and devices hear about it.
$gone = $pdo->query("SELECT id FROM questions WHERE subject_id = 'law' LIMIT 1")->fetchColumn();
$lawFile = "$site/api/_private/bank/questions/law.json";
$lawItems = json_decode(file_get_contents($lawFile), true);
file_put_contents($lawFile, json_encode(array_values(array_filter($lawItems, fn($q) => $q['id'] !== $gone)), JSON_UNESCAPED_UNICODE));
$r3 = call('system/install', ['token' => $installToken]);
check(array_sum(array_column($r3['body']['import'] ?? [], 'disabled_stale')) === 1, 'question removed from the files is disabled');
check((int)$pdo->query("SELECT is_active FROM questions WHERE id = '$gone'")->fetchColumn() === 0, 'disabled, row kept');
file_put_contents($lawFile, json_encode($lawItems, JSON_UNESCAPED_UNICODE));
call('system/install', ['token' => $installToken]);
check((int)$pdo->query("SELECT is_active FROM questions WHERE id = '$gone'")->fetchColumn() === 1, 'question back in the files is active again');
$imported -= 0;

// ---- admin login, forced password change ----
$r = call('auth/login', ['username' => 'head_admin', 'password' => 'first1', 'device' => 'test', 'platform' => 'web']);
check($r['status'] === 200 && strlen($r['body']['token'] ?? '') > 30, 'admin logs in with the initial password');
check(($r['body']['profile']['must_change_password'] ?? false) === true, 'admin must change the initial password');
check(!isset($r['body']['profile']['password_hash']), 'profile never contains the password hash');
$admin = $r['body']['token'];
check(call('admin/snapshot', [], $admin)['body']['error'] === 'err_PASSWORD_CHANGE_REQUIRED', 'admin routes blocked until the password is changed');
check(call('auth/change_password', ['current' => 'first1', 'next' => 'short'], $admin)['body']['error'] === 'err_PASSWORD_LENGTH', 'weak new password rejected');
$r = call('auth/change_password', ['current' => 'first1', 'next' => 'Admin2026safe'], $admin);
check($r['status'] === 200 && $r['body']['profile']['must_change_password'] === false, 'admin changes the password');
check(call('auth/login', ['username' => 'Head_Admin', 'password' => 'first1'])['status'] === 401, 'old password no longer works');
$hash = $pdo->query("SELECT password_hash FROM users WHERE username_key = 'head_admin'")->fetchColumn();
check(str_starts_with((string)$hash, '$argon2id$') || str_starts_with((string)$hash, '$2y$'), 'password stored as a password_hash() value');

// ---- account request -> approval -> student ----
$r = call('requests/submit', ['username' => 'aru_student', 'password' => 'Student2026', 'full_name' => 'Aru Test', 'school' => 'School 1']);
check($r['status'] === 200 && $r['body']['request']['status'] === 'pending', 'account request submitted');
check(!isset($r['body']['request']['password_hash']), 'request never returns the password hash');
check(call('requests/submit', ['username' => 'aru_student', 'password' => 'Student2026', 'full_name' => 'Aru Test'])['body']['error'] === 'err_REQUEST_EXISTS', 'second pending request refused');
check(call('requests/status', ['username' => 'aru_student', 'password' => 'nope'])['body']['request'] === null, 'request status hidden without its password');
check(call('requests/status', ['username' => 'aru_student', 'password' => 'Student2026'])['body']['request']['status'] === 'pending', 'request status with its password');
$snap = call('admin/snapshot', [], $admin)['body'];
$reqId = $snap['requests'][0]['id'] ?? '';
$r = call('admin/request_approve', ['request_id' => $reqId, 'unt_level' => 'intermediate'], $admin);
check($r['status'] === 200 && is_string($r['body']['account_id'] ?? null), 'request approved');
$studentId = $r['body']['account_id'];

$a = call('auth/login', ['username' => 'aru_student', 'password' => 'Student2026', 'platform' => 'android'])['body'];
$b = call('auth/login', ['username' => 'ARU_STUDENT', 'password' => 'Student2026', 'platform' => 'web'])['body'];
check(isset($a['token'], $b['token']) && $a['profile']['id'] === $b['profile']['id'], 'same account signs in on Android and on the website');
check($a['profile']['unt_level'] === 'intermediate' && $a['profile']['role'] === 'student', 'student profile from the request');
$ta = $a['token'];
$tb = $b['token'];
check(call('admin/snapshot', [], $ta)['body']['error'] === 'err_ADMIN_ONLY', 'student cannot use admin routes');
check(call('admin/role', ['user_id' => $studentId, 'role' => 'admin'], $ta)['status'] === 403, 'student cannot make itself admin');
check(call('auth/me', null, 'not-a-real-token-not-a-real-token', 'GET')['status'] === 401, 'unknown token rejected');

// ---- learning data sync between two devices ----
function attempt(string $id, string $at, int $points): array
{
    return ['id' => $id, 'mode' => 'simulation', 'lang' => 'kk', 'subject_ids' => ['physics'], 'started_at' => $at, 'finished_at' => $at,
        'duration_seconds' => 600, 'answers' => [['question_id' => 'q1', 'subject_id' => 'physics', 'selected' => [1], 'is_correct' => $points > 0, 'points' => $points, 'max_points' => 1, 'time_seconds' => 5]]];
}
$r = call('sync/push', ['key' => 'attempts', 'base_revision' => 0, 'data' => [attempt('att-1', '2026-12-20T10:00:00.000Z', 1)]], $ta);
check($r['status'] === 200 && $r['body']['revision'] === 1, 'Android uploads a result');
$pull = call('sync/pull', ['known' => []], $tb)['body'];
check(count($pull['docs']['attempts']['data'] ?? []) === 1, 'website sees the Android result');
$r = call('sync/push', ['key' => 'attempts', 'base_revision' => 1, 'data' => [...$pull['docs']['attempts']['data'], attempt('att-2', '2026-12-21T10:00:00.000Z', 0)]], $tb);
check($r['body']['revision'] === 2 && $r['body']['merged'] === false, 'website adds a result');
$r = call('sync/push', ['key' => 'attempts', 'base_revision' => 1, 'data' => [attempt('att-1', '2026-12-20T10:00:00.000Z', 1), attempt('att-3', '2026-12-22T10:00:00.000Z', 1)]], $ta);
check($r['body']['merged'] === true && count($r['body']['data']) === 3, 'offline change from Android is merged, nothing lost');
$rev = $r['body']['revision'];
$r = call('sync/push', ['key' => 'attempts', 'base_revision' => 1, 'data' => [attempt('att-3', '2026-12-22T10:00:00.000Z', 1)]], $ta);
check($r['body']['revision'] === $rev, 'repeated upload (retry) changes nothing');
check((int)$pdo->query("SELECT COUNT(*) FROM test_results WHERE user_id = '$studentId'")->fetchColumn() === 3, 'one result row per test, no duplicates');
check(call('sync/pull', ['known' => ['attempts' => $rev]], $tb)['body']['docs'] === [], 'pull skips documents the device already has');

$r = call('sync/push', ['key' => 'bookmarks', 'base_revision' => 0, 'data' => ['ids' => ['q1', 'q2']]], $ta);
$r = call('sync/push', ['key' => 'bookmarks', 'base_revision' => $r['body']['revision'], 'data' => ['ids' => ['q2']]], $tb);
check($r['body']['data']['ids'] === ['q2'], 'removing a bookmark is kept when nothing else changed');
check(call('sync/push', ['key' => 'passwords', 'base_revision' => 0, 'data' => []], $ta)['status'] === 400, 'unknown document kinds refused');

$r = call('sync/push', ['key' => 'study', 'base_revision' => 0, 'data' => ['notes' => [['id' => 'n1', 'text' => 'a', 'updated_at' => '2026-12-01T00:00:00Z']], 'daily_goal_minutes' => 30]], $ta);
$r = call('sync/push', ['key' => 'study', 'base_revision' => 0, 'data' => ['notes' => [['id' => 'n2', 'text' => 'b', 'updated_at' => '2026-12-02T00:00:00Z']]]], $tb);
check(count($r['body']['data']['notes']) === 2 && $r['body']['data']['daily_goal_minutes'] === 30, 'study notes from two devices merged');

$lb = call('leaderboard', null, $tb, 'GET')['body']['rows'];
check(($lb[0]['username'] ?? '') === 'aru_student' && $lb[0]['best_score'] === 1 && $lb[0]['is_me'] === true, 'leaderboard from shared results');

// ---- admin sees the student's data; notifications ----
$snap = call('admin/snapshot', [], $admin)['body'];
check(count($snap['docs']["$studentId|attempts"]['data'] ?? []) === 3, 'admin sees the student results');
check(!str_contains(json_encode($snap), 'password_hash') && !str_contains(json_encode($snap), '$argon2'), 'snapshot has no password hashes');
$known = array_map(fn($d) => $d['revision'], $snap['docs']);
check(call('admin/snapshot', ['known' => $known], $admin)['body']['docs'] === [], 'admin snapshot is incremental');
check(call('admin/notify', ['title' => ['kk' => 'Сәлем', 'en' => 'Hello'], 'body' => ['kk' => 'Мәтін', 'en' => 'Text']], $admin)['status'] === 200, 'admin sends an announcement');
$n = call('notifications/list', null, $ta, 'GET')['body']['notifications'];
check(count($n) === 1 && $n[0]['read'] === false && $n[0]['title']['kk'] === 'Сәлем', 'student receives it (Kazakh text intact)');
call('notifications/read', ['ids' => [$n[0]['id']]], $ta);
check(call('notifications/list', null, $tb, 'GET')['body']['notifications'][0]['read'] === true, 'read state shared across devices');

// ---- questions ----
$changes = call('questions/changes', ['since' => 0], $ta)['body'];
check(count($changes['items']) === 1 && $changes['items'][0]['id'] === $gone && $changes['deleted'] === [], 'bundled questions are not downloaded again (only the re-activated one)');
$base = $changes['revision'];
$q = ['subject_id' => 'physics', 'topic_id' => null, 'lang' => 'en', 'difficulty' => 'advanced', 'kind' => 'single',
    'text' => 'Which quantity is measured in henries in the SI system?', 'options' => ['Inductance', 'Capacitance', 'Resistance', 'Charge'],
    'correct' => [0], 'explanation' => 'The henry (H) is the SI unit of inductance: 1 H = 1 V·s/A.', 'points' => 1];
$r = call('admin/question_save', ['question' => $q, 'is_new' => true], $admin);
check($r['status'] === 200, 'admin adds a question');
$newId = $r['body']['question']['id'] ?? '';
check(call('admin/question_save', ['question' => $q + ['options' => ['Charge', 'Inductance', 'Capacitance', 'Resistance']], 'is_new' => true], $admin)['body']['error'] === 'err_duplicate_question', 'duplicate question refused (option order ignored)');
check(call('admin/question_save', ['question' => ['subject_id' => 'physics', 'lang' => 'en', 'text' => 'x', 'options' => ['a'], 'correct' => [3], 'explanation' => ''], 'is_new' => true], $admin)['body']['error'] === 'err_VALIDATION', 'invalid question refused');
check(call('admin/question_save', ['question' => $q, 'is_new' => true], $ta)['status'] === 403, 'student cannot add questions');
$changes = call('questions/changes', ['since' => $base], $tb)['body'];
check(count($changes['items']) === 1 && $changes['items'][0]['id'] === $newId, 'new question reaches the devices');
call('admin/question_delete', ['id' => $newId], $admin);
$changes2 = call('questions/changes', ['since' => $changes['revision']], $tb)['body'];
check($changes2['deleted'] === [$newId], 'deleted question removed on the devices');
$imp = call('admin/questions_import', ['items' => [$q, $q, ['text' => 'bad']], 'dry_run' => true], $admin)['body'];
check($imp['inserted'] === 1 && count($imp['duplicates']) === 1 && count($imp['invalid']) === 1, 'import validation report');
$report = call('admin/bank_report', null, $admin, 'GET')['body']['subjects'];
check(count($report) === 16 && array_sum(array_column($report, 'rows')) === $imported, 'bank report counts real active rows');

// ---- migration of an offline device backup (PBKDF2 hashes) ----
$salt = random_bytes(16);
$legacy = ['algo' => 'pbkdf2-sha256', 'iterations' => 60000, 'salt' => base64_encode($salt), 'hash' => base64_encode(hash_pbkdf2('sha256', 'Offline2025', $salt, 60000, 32, true))];
$oldId = '11111111-2222-4333-8444-555555555555';
$backup = ['format' => 'elanplair-up-backup', 'version' => 1, 'accounts' => [
    ['id' => $oldId, 'username' => 'old_device_user', 'role' => 'student', 'status' => 'active', 'password' => $legacy, 'created_at' => '2026-01-05T08:00:00.000Z'],
    ['id' => 'bad', 'username' => 'x', 'password' => 'plain'],
    ['id' => '99999999-2222-4333-8444-555555555555', 'username' => 'aru_student', 'password' => $legacy],
], 'learning' => [
    $oldId => ['attempts' => [attempt('old-1', '2026-02-01T10:00:00.000Z', 1)], 'bookmarks' => ['ids' => ['q9']]],
    '99999999-2222-4333-8444-555555555555' => ['attempts' => [attempt('old-2', '2026-02-02T10:00:00.000Z', 1)]],
]];
$r = call('admin/import_backup', ['backup' => $backup], $admin)['body'];
check($r['added'] === 1 && $r['merged'] === 1 && $r['skipped'] === ['x'], 'device backup imported: ' . json_encode($r));
$l = call('auth/login', ['username' => 'old_device_user', 'password' => 'Offline2025']);
check($l['status'] === 200 && $l['body']['profile']['id'] === $oldId, 'migrated account signs in with its old password');
check($pdo->query("SELECT legacy_hash IS NULL AND password_hash IS NOT NULL FROM users WHERE id = '$oldId'")->fetchColumn() == 1, 'old hash upgraded after the first online login');
check(count(call('sync/pull', [], $l['body']['token'])['body']['docs']['attempts']['data']) === 1, 'migrated results available online');
check(count(call('sync/pull', [], $ta)['body']['docs']['attempts']['data']) === 4, 'device data merged into the existing online account');

// ---- blocking, deletion, lockout ----
check(call('admin/user_block', ['user_id' => $studentId, 'blocked' => true], $admin)['status'] === 200, 'admin blocks the student');
check(call('auth/me', null, $ta, 'GET')['body']['error'] === 'err_blocked', 'blocked student signed out everywhere');
check(call('auth/login', ['username' => 'aru_student', 'password' => 'Student2026'])['body']['error'] === 'err_blocked', 'blocked student cannot sign in');
$me = call('auth/me', null, $admin, 'GET')['body']['profile']['id'];
check(call('admin/user_delete', ['user_id' => $me], $admin)['body']['error'] === 'err_CANNOT_DELETE_SELF', 'admin cannot delete itself');
check(call('admin/user_block', ['user_id' => $me, 'blocked' => true], $admin)['body']['error'] === 'err_CANNOT_BLOCK_SELF', 'admin cannot block itself');
check(call('admin/user_delete', ['user_id' => $studentId], $admin)['status'] === 200, 'admin deletes the student');
check((int)$pdo->query("SELECT COUNT(*) FROM user_documents WHERE user_id = '$studentId'")->fetchColumn() === 0, 'deleted account data removed');
for ($i = 0; $i < 5; $i++) {
    call('auth/login', ['username' => 'old_device_user', 'password' => 'wrong-password']);
}
check(call('auth/login', ['username' => 'old_device_user', 'password' => 'Offline2025'])['body']['error'] === 'err_LOCKED_OUT', 'locked out after 5 wrong passwords');
check(call('auth/logout', [], $admin)['status'] === 200 && call('auth/me', null, $admin, 'GET')['status'] === 401, 'logout ends the session');
check(call('auth/me', null, null, 'GET')['status'] === 401, 'no token, no access');
check(call('nope/route')['status'] === 404, 'unknown route');
check(is_dir("$site/backups") && count(glob("$site/backups/*.json.gz")) >= 1, 'backup written before the migration');

echo ($failures === 0 ? 'OK' : 'FAILED') . ": $checks checks, $failures failed\n";
exit($failures === 0 ? 0 : 1);

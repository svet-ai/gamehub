<?php
declare(strict_types=1);

/**
 * Starts a throwaway API for the Flutter integration test (test/online_sync_test.dart):
 * empties the test database, assembles the site, installs it and serves it on the given port.
 *
 *   TEST_DB_PASSWORD=... php server/tests/serve_for_app_tests.php 18123
 */
$root = dirname(__DIR__, 2);
$port = (int)($argv[1] ?? 18123);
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
$pdo = new PDO("mysql:host={$db['host']};dbname={$db['name']};charset=utf8mb4", $db['user'], $db['password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
foreach ($pdo->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN) as $t) {
    $pdo->exec("DROP TABLE `$t`");
}
$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');

$site = sys_get_temp_dir() . '/elan_app_site_' . $port;
exec('rm -rf ' . escapeshellarg($site));
exec(escapeshellarg("$root/server/build.sh") . ' ' . escapeshellarg($site) . ' >/dev/null');
if (getenv('WEB_DIR')) {
    // Also serve the website build (flutter build web) from the site root, like on the hosting.
    exec('cp -r ' . escapeshellarg(rtrim(getenv('WEB_DIR'), '/')) . '/. ' . escapeshellarg($site));
}
$config = [
    'db_host' => $db['host'], 'db_port' => 3306, 'db_name' => $db['name'], 'db_user' => $db['user'], 'db_password' => $db['password'],
    'install_token' => 'app-test-install-token-0123456789', 'admin_username' => 'Head_Admin', 'admin_initial_password' => 'first1',
    'bank_dir' => "$site/api/_private/bank", 'migrations_dir' => "$site/api/_private/migrations",
    'backup_dir' => "$site/backups", 'require_https' => false, 'allowed_origins' => [],
];
file_put_contents("$site/api/_private/lib/config.php", '<?php return ' . var_export($config, true) . ';');
putenv('ELANPLAIR_CONFIG=' . "$site/api/_private/lib/config.php");
require "$site/api/_private/lib/router.php";
System::runInstall();
fwrite(STDOUT, "READY http://127.0.0.1:$port/api/\n");
fflush(STDOUT);
pcntl_exec(PHP_BINARY, ['-S', "127.0.0.1:$port", '-t', $site]);

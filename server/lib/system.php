<?php
declare(strict_types=1);

/** Database migrations, backups, the first administrator and the question import. */
final class System
{
    public static function migrationsDir(): string
    {
        return (string)Config::get('migrations_dir', dirname(__DIR__) . '/migrations');
    }

    public static function health(): array
    {
        $db = false;
        try {
            $db = Db::value('SELECT 1') == 1;
        } catch (Throwable) {
        }
        return ['ok' => true, 'db' => $db, 'api_version' => 1, 'server_time' => iso(db_now())];
    }

    /** Copies every table into a JSON file before a migration changes anything. */
    public static function backup(string $reason): ?string
    {
        $dir = (string)Config::get('backup_dir', '');
        if ($dir === '') {
            throw new ApiError('err_server', 500, 'backup_dir is not configured');
        }
        if (!is_dir($dir) && !mkdir($dir, 0700, true)) {
            throw new ApiError('err_server', 500, 'cannot create backup_dir');
        }
        @file_put_contents($dir . '/.htaccess', "Require all denied\nDeny from all\n");
        $tables = Db::pdo()->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN);
        if ($tables === []) {
            return null;
        }
        $file = $dir . '/backup-' . gmdate('Ymd-His') . '-' . preg_replace('/[^a-z0-9_]/', '', $reason) . '-' . bin2hex(random_bytes(8)) . '.json.gz';
        $gz = gzopen($file, 'wb6');
        if ($gz === false) {
            throw new ApiError('err_server', 500, 'cannot write backup');
        }
        gzwrite($gz, '{"created_at":' . json_enc(iso(db_now())) . ',"tables":{');
        foreach ($tables as $i => $t) {
            gzwrite($gz, ($i ? ',' : '') . json_enc($t) . ':[');
            $st = Db::pdo()->query('SELECT * FROM `' . str_replace('`', '', $t) . '`', PDO::FETCH_ASSOC);
            $first = true;
            foreach ($st as $row) {
                gzwrite($gz, ($first ? '' : ',') . json_enc($row));
                $first = false;
            }
            gzwrite($gz, ']');
        }
        gzwrite($gz, '}}');
        gzclose($gz);
        chmod($file, 0600);
        return basename($file);
    }

    public static function pendingMigrations(): array
    {
        Db::run('CREATE TABLE IF NOT EXISTS schema_migrations (version VARCHAR(80) NOT NULL PRIMARY KEY, applied_at DATETIME(3) NOT NULL)
                 ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci');
        $done = array_flip(array_column(Db::all('SELECT version FROM schema_migrations'), 'version'));
        $files = glob(self::migrationsDir() . '/*.sql') ?: [];
        sort($files, SORT_STRING);
        return array_values(array_filter($files, fn($f) => !isset($done[basename($f, '.sql')])));
    }

    public static function migrate(): array
    {
        $pending = self::pendingMigrations();
        $backup = null;
        $applied = [];
        if ($pending !== []) {
            $backup = self::backup('before_migration');
            foreach ($pending as $file) {
                $sql = (string)file_get_contents($file);
                // Statements are separated by semicolons at the end of a line (no procedures used).
                foreach (preg_split('/;\s*(\r?\n|$)/', $sql) as $stmt) {
                    $clean = trim(preg_replace('/^\s*--.*$/m', '', $stmt));
                    if ($clean !== '') {
                        Db::pdo()->exec($clean);
                    }
                }
                Db::run('INSERT INTO schema_migrations (version, applied_at) VALUES (?, ?)', [basename($file, '.sql'), db_now()]);
                $applied[] = basename($file, '.sql');
            }
        }
        return ['applied' => $applied, 'backup' => $backup];
    }

    /**
     * Creates the first administrator from the deployment secrets, once. The account must change
     * its password at the first login.
     */
    public static function ensureAdmin(): array
    {
        if ((int)Db::value("SELECT COUNT(*) FROM users WHERE role = 'admin'") > 0) {
            return ['created' => false];
        }
        $name = (string)Config::get('admin_username', '');
        $pw = (string)Config::get('admin_initial_password', '');
        if (!preg_match(USERNAME_PATTERN, $name) || mb_strlen($pw) < 6) {
            return ['created' => false, 'missing' => true];
        }
        $id = Auth::insertUser(['username' => $name, 'role' => 'admin', 'must_change_password' => true], hash_password($pw));
        log_audit(['id' => $id, 'username' => $name], 'bootstrap_admin', ['id' => $id, 'username' => $name]);
        return ['created' => true, 'username' => $name];
    }

    /** POST system/install with the install token: migrate, create the admin, import questions. */
    public static function install(array $in): array
    {
        $token = (string)Config::get('install_token', '');
        $given = (string)($in['token'] ?? ($_SERVER['HTTP_X_INSTALL_TOKEN'] ?? ''));
        if (strlen($token) < 24 || str_contains($token, 'change-me') || !hash_equals($token, $given)) {
            throw new ApiError('err_ADMIN_ONLY', 403);
        }
        return self::runInstall();
    }

    public static function runInstall(): array
    {
        @set_time_limit(600);
        $migration = self::migrate();
        $admin = self::ensureAdmin();
        $bankDir = (string)Config::get('bank_dir', '');
        $import = $bankDir !== '' && is_dir($bankDir) ? Questions::importBundled($bankDir) : null;
        return [
            'migration' => $migration,
            'admin' => $admin,
            'import' => $import === null ? null : array_map(fn($r) => [
                'subject_id' => $r['subject_id'], 'file_items' => $r['file_items'], 'imported' => $r['imported'],
                'kept_admin_edit' => $r['kept_admin_edit'], 'invalid' => count($r['invalid']), 'duplicates' => count($r['duplicates']),
                'disabled_stale' => $r['disabled_stale'] ?? 0,
                'problems' => array_slice([...$r['invalid'], ...$r['duplicates']], 0, 20),
            ], $import),
            'report' => Questions::report(),
        ];
    }
}

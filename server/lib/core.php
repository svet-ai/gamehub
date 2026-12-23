<?php
declare(strict_types=1);

/**
 * ELANPLAIR-UP API core: configuration, database, JSON I/O, errors and shared validation.
 * Error codes are the app's translation keys (lib/l10n/strings.dart), e.g. err_invalid_credentials.
 */

final class ApiError extends Exception
{
    public function __construct(public string $key, public int $status = 400, public ?string $detail = null)
    {
        parent::__construct($key);
    }
}

final class Config
{
    private static ?array $config = null;

    /** Config is looked up outside the web root first, then in the protected api/_private folder. */
    public static function candidates(): array
    {
        $env = getenv('ELANPLAIR_CONFIG');
        return array_values(array_filter([
            $env ?: null,
            dirname(__DIR__, 3) . '/elanplair-private/config.php',
            dirname(__DIR__, 2) . '/elanplair-private/config.php',
            __DIR__ . '/config.php',
        ]));
    }

    public static function all(): array
    {
        if (self::$config === null) {
            foreach (self::candidates() as $file) {
                if (is_file($file)) {
                    $c = require $file;
                    if (is_array($c)) {
                        self::$config = $c;
                        break;
                    }
                }
            }
            if (self::$config === null) {
                throw new ApiError('err_server', 500, 'configuration missing');
            }
        }
        return self::$config;
    }

    public static function get(string $key, mixed $default = null): mixed
    {
        return self::all()[$key] ?? $default;
    }

    /** For tests. */
    public static function set(array $config): void
    {
        self::$config = $config;
    }
}

final class Db
{
    private static ?PDO $pdo = null;

    public static function pdo(): PDO
    {
        if (self::$pdo === null) {
            $dsn = sprintf(
                'mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
                Config::get('db_host', 'localhost'),
                (int)Config::get('db_port', 3306),
                Config::get('db_name')
            );
            self::$pdo = new PDO($dsn, (string)Config::get('db_user'), (string)Config::get('db_password'), [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
                PDO::ATTR_STRINGIFY_FETCHES => false,
            ]);
            self::$pdo->exec("SET time_zone = '+00:00'");
        }
        return self::$pdo;
    }

    public static function reset(): void
    {
        self::$pdo = null;
    }

    public static function run(string $sql, array $args = []): PDOStatement
    {
        $st = self::pdo()->prepare($sql);
        $st->execute($args);
        return $st;
    }

    public static function one(string $sql, array $args = []): ?array
    {
        $row = self::run($sql, $args)->fetch();
        return $row === false ? null : $row;
    }

    public static function all(string $sql, array $args = []): array
    {
        return self::run($sql, $args)->fetchAll();
    }

    public static function value(string $sql, array $args = []): mixed
    {
        $v = self::run($sql, $args)->fetchColumn();
        return $v === false ? null : $v;
    }

    /** Runs [fn] in a transaction (nested calls join the outer one). */
    public static function tx(callable $fn): mixed
    {
        $pdo = self::pdo();
        if ($pdo->inTransaction()) {
            return $fn();
        }
        $pdo->beginTransaction();
        try {
            $r = $fn();
            $pdo->commit();
            return $r;
        } catch (Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }
    }
}

// ---------------- time, ids, JSON ----------------

/** Current UTC time as a MySQL DATETIME(3) value. */
function db_now(int $offsetSeconds = 0): string
{
    $t = microtime(true) + $offsetSeconds;
    return gmdate('Y-m-d H:i:s', (int)$t) . sprintf('.%03d', (int)(($t - floor($t)) * 1000));
}

/** MySQL DATETIME -> ISO 8601 UTC (the format the app uses). */
function iso(?string $dbTime): ?string
{
    if ($dbTime === null || $dbTime === '') {
        return null;
    }
    $parts = explode('.', $dbTime);
    $ms = isset($parts[1]) ? substr(str_pad($parts[1], 3, '0'), 0, 3) : '000';
    return str_replace(' ', 'T', $parts[0]) . '.' . $ms . 'Z';
}

/** ISO 8601 (any offset) -> MySQL DATETIME(3) in UTC, or null when unparsable. */
function from_iso(mixed $value): ?string
{
    if (!is_string($value) || $value === '') {
        return null;
    }
    try {
        $d = new DateTimeImmutable($value);
    } catch (Exception) {
        return null;
    }
    return $d->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d H:i:s.v');
}

function uuid4(): string
{
    $b = random_bytes(16);
    $b[6] = chr((ord($b[6]) & 0x0f) | 0x40);
    $b[8] = chr((ord($b[8]) & 0x3f) | 0x80);
    return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($b), 4));
}

function is_uuid(mixed $v): bool
{
    return is_string($v) && preg_match('/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i', $v) === 1;
}

function json_enc(mixed $v): string
{
    return json_encode($v, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
}

function json_dec(?string $s): mixed
{
    if ($s === null || $s === '') {
        return null;
    }
    return json_decode($s, true, 512, JSON_THROW_ON_ERROR);
}

// ---------------- input validation ----------------

const USERNAME_PATTERN = '/^[A-Za-z0-9_.-]{3,32}$/';
const LANGS = ['kk', 'ru', 'en'];
const UNT_LEVELS = ['beginner', 'intermediate', 'advanced'];

function str_in(array $in, string $key, int $max = 255, bool $required = false): ?string
{
    $v = $in[$key] ?? null;
    if ($v === null || (is_string($v) && trim($v) === '')) {
        if ($required) {
            throw new ApiError('err_required');
        }
        return null;
    }
    if (!is_string($v) && !is_int($v)) {
        throw new ApiError('err_VALIDATION', 400, $key);
    }
    $v = trim((string)$v);
    if (mb_strlen($v) > $max) {
        throw new ApiError('err_VALIDATION', 400, "$key too long");
    }
    return $v;
}

function username_in(array $in, string $key = 'username'): string
{
    $v = str_in($in, $key, 32, true);
    if (!preg_match(USERNAME_PATTERN, $v)) {
        throw new ApiError('err_INVALID_USERNAME');
    }
    return $v;
}

/** Same policy as the app: 8-72 characters with at least one letter and one digit. */
function password_problem(string $pw): ?string
{
    $len = mb_strlen($pw);
    if ($len < 8 || $len > 72) {
        return 'err_PASSWORD_LENGTH';
    }
    if (!preg_match('/[A-Za-z]/', $pw) || !preg_match('/[0-9]/', $pw)) {
        return 'err_PASSWORD_WEAK';
    }
    return null;
}

function check_password_policy(string $pw): void
{
    $p = password_problem($pw);
    if ($p !== null) {
        throw new ApiError($p);
    }
}

function hash_password(string $pw): string
{
    return password_hash($pw, defined('PASSWORD_ARGON2ID') ? PASSWORD_ARGON2ID : PASSWORD_BCRYPT);
}

/** Verifies a PBKDF2 record made by the app's PasswordHasher (imported from offline devices). */
function verify_legacy_hash(string $pw, mixed $record): bool
{
    if (!is_array($record) || ($record['algo'] ?? '') !== 'pbkdf2-sha256') {
        return false;
    }
    $salt = base64_decode((string)($record['salt'] ?? ''), true);
    $expected = base64_decode((string)($record['hash'] ?? ''), true);
    $iterations = (int)($record['iterations'] ?? 0);
    if ($salt === false || $expected === false || $iterations < 1000 || $iterations > 2000000 || strlen($expected) < 16) {
        return false;
    }
    $actual = hash_pbkdf2('sha256', $pw, $salt, $iterations, strlen($expected), true);
    return hash_equals($expected, $actual);
}

function valid_legacy_hash(mixed $record): bool
{
    return is_array($record) && ($record['algo'] ?? '') === 'pbkdf2-sha256'
        && is_string($record['hash'] ?? null) && is_string($record['salt'] ?? null)
        && is_numeric($record['iterations'] ?? null);
}

/** Same as the app's normalizeText: lower case, letters/digits only, single spaces. */
function normalize_text(string $s): string
{
    $s = mb_strtolower($s);
    $s = preg_replace('/[^\p{L}\p{N}\s]/u', ' ', $s);
    $s = preg_replace('/\s+/u', ' ', $s);
    return trim($s);
}

function client_ip(): string
{
    return (string)($_SERVER['REMOTE_ADDR'] ?? '0.0.0.0');
}

// ---------------- audit and events ----------------

function log_event(string $userId, string $event, ?string $device = null, ?string $platform = null): void
{
    Db::run(
        'INSERT INTO auth_events (user_id, event, at, device, platform) VALUES (?, ?, ?, ?, ?)',
        [$userId, $event, db_now(), $device ? mb_substr($device, 0, 160) : null, $platform ? mb_substr($platform, 0, 20) : null]
    );
}

function log_audit(?array $admin, string $action, ?array $target = null, array $details = []): void
{
    Db::run(
        'INSERT INTO audit_log (id, at, admin_id, admin_username, action, target_user_id, target_username, details)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
            uuid4(), db_now(), $admin['id'] ?? null, $admin['username'] ?? null, $action,
            $target['id'] ?? null, $target['username'] ?? null, json_enc((object)$details),
        ]
    );
}

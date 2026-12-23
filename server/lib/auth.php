<?php
declare(strict_types=1);

/** Accounts, sessions and login. Tokens are random 256-bit values; only their SHA-256 is stored. */
final class Auth
{
    public const MAX_FAILED = 5;
    public const LOCK_SECONDS = 300;
    public const IP_MAX_FAILED = 30;
    public const SESSION_DAYS = 180;

    /** The signed-in user for this request (set by [require]). */
    public static ?array $user = null;
    public static ?array $session = null;

    /** Account fields the app may see. Never the password hash. */
    public static function publicProfile(array $u): array
    {
        $perms = json_dec($u['permissions'] ?? null);
        return [
            'id' => $u['id'],
            'username' => $u['username'],
            'full_name' => $u['full_name'],
            'school' => $u['school'],
            'grade' => $u['grade'],
            'role' => $u['role'],
            'status' => $u['status'],
            'must_change_password' => (bool)$u['must_change_password'],
            'permissions' => is_array($perms) && $perms !== [] ? $perms : (object)[],
            'preferred_lang' => $u['preferred_lang'],
            'unt_level' => $u['unt_level'],
            'target_score' => $u['target_score'] === null ? null : (int)$u['target_score'],
            'request_id' => $u['request_id'],
            'login_count' => (int)$u['login_count'],
            'total_seconds' => (int)$u['total_seconds'],
            'created_at' => iso($u['created_at']),
            'created_by' => $u['created_by'],
            'last_login_at' => iso($u['last_login_at']),
            'last_seen_at' => iso($u['last_seen_at']),
        ];
    }

    public static function userById(string $id): ?array
    {
        return Db::one('SELECT * FROM users WHERE id = ?', [$id]);
    }

    public static function userByName(string $name): ?array
    {
        return Db::one('SELECT * FROM users WHERE username_key = ?', [mb_strtolower(trim($name))]);
    }

    private static function bearer(): ?string
    {
        $h = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
        if ($h === '' && function_exists('getallheaders')) {
            foreach (getallheaders() as $k => $v) {
                if (strcasecmp($k, 'Authorization') === 0) {
                    $h = $v;
                }
            }
        }
        if (preg_match('/^Bearer\s+([A-Za-z0-9_-]{20,200})$/', trim((string)$h), $m)) {
            return $m[1];
        }
        // Some shared hosts drop the Authorization header; the app sends this one as well.
        $x = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
        return preg_match('/^[A-Za-z0-9_-]{20,200}$/', (string)$x) ? (string)$x : null;
    }

    /**
     * Requires a valid session. Accounts that must change their password can only use the
     * routes in [allowWhilePasswordChange].
     */
    public static function require(bool $allowWhilePasswordChange = false): array
    {
        $token = self::bearer();
        if ($token === null) {
            throw new ApiError('err_UNAUTHENTICATED', 401);
        }
        $s = Db::one('SELECT * FROM sessions WHERE token_hash = ?', [hash('sha256', $token)]);
        if ($s === null || $s['expires_at'] <= db_now()) {
            throw new ApiError('err_session_expired', 401);
        }
        if ($s['ended_at'] !== null) {
            // Tell the device why, so it can show "blocked" instead of a generic message.
            throw $s['end_reason'] === 'blocked' ? new ApiError('err_blocked', 403) : new ApiError('err_session_expired', 401);
        }
        $u = self::userById($s['user_id']);
        if ($u === null) {
            throw new ApiError('err_no_profile', 401);
        }
        if ($u['status'] !== 'active') {
            self::endSession($s['id'], 'blocked');
            throw new ApiError('err_blocked', 403);
        }
        if ($u['must_change_password'] && !$allowWhilePasswordChange) {
            throw new ApiError('err_PASSWORD_CHANGE_REQUIRED', 403);
        }
        self::$user = $u;
        self::$session = $s;
        return $u;
    }

    public static function requireAdmin(): array
    {
        $u = self::require();
        if ($u['role'] !== 'admin') {
            throw new ApiError('err_ADMIN_ONLY', 403);
        }
        return $u;
    }

    public static function endSession(string $sessionId, string $reason): void
    {
        Db::run('UPDATE sessions SET ended_at = ?, end_reason = ? WHERE id = ? AND ended_at IS NULL', [db_now(), $reason, $sessionId]);
    }

    public static function endAllSessions(string $userId, string $reason, ?string $exceptSessionId = null): void
    {
        Db::run(
            'UPDATE sessions SET ended_at = ?, end_reason = ? WHERE user_id = ? AND ended_at IS NULL AND id <> ?',
            [db_now(), $reason, $userId, $exceptSessionId ?? '']
        );
    }

    private static function failedKey(string $name): string
    {
        return 'u:' . mb_strtolower(trim($name));
    }

    private static function ipKey(): string
    {
        return 'ip:' . substr(hash('sha256', client_ip()), 0, 40);
    }

    private static function lockedUntil(string $key): ?string
    {
        $row = Db::one('SELECT locked_until FROM failed_logins WHERE login_key = ?', [$key]);
        return ($row && $row['locked_until'] && $row['locked_until'] > db_now()) ? $row['locked_until'] : null;
    }

    private static function recordFailure(string $key, int $max): void
    {
        $row = Db::one('SELECT count FROM failed_logins WHERE login_key = ?', [$key]);
        $count = ((int)($row['count'] ?? 0)) + 1;
        $lock = $count >= $max ? db_now(self::LOCK_SECONDS) : null;
        Db::run(
            'INSERT INTO failed_logins (login_key, count, locked_until, updated_at) VALUES (?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE count = VALUES(count), locked_until = VALUES(locked_until), updated_at = VALUES(updated_at)',
            [$key, $lock ? 0 : $count, $lock, db_now()]
        );
    }

    /** Checks a password against the account, upgrading an imported PBKDF2 hash on success. */
    public static function verifyPassword(array $u, string $pw): bool
    {
        if ($u['password_hash']) {
            if (!password_verify($pw, $u['password_hash'])) {
                return false;
            }
            if (password_needs_rehash($u['password_hash'], defined('PASSWORD_ARGON2ID') ? PASSWORD_ARGON2ID : PASSWORD_BCRYPT)) {
                Db::run('UPDATE users SET password_hash = ? WHERE id = ?', [hash_password($pw), $u['id']]);
            }
            return true;
        }
        if (verify_legacy_hash($pw, json_dec($u['legacy_hash']))) {
            Db::run('UPDATE users SET password_hash = ?, legacy_hash = NULL WHERE id = ?', [hash_password($pw), $u['id']]);
            return true;
        }
        return false;
    }

    public static function login(array $in): array
    {
        $name = trim((string)($in['username'] ?? ''));
        $pw = (string)($in['password'] ?? '');
        if ($name === '' || $pw === '') {
            throw new ApiError('err_required');
        }
        $key = self::failedKey($name);
        if (self::lockedUntil($key) || self::lockedUntil(self::ipKey())) {
            throw new ApiError('err_LOCKED_OUT', 429);
        }
        $u = self::userByName($name);
        $device = str_in($in, 'device', 160);
        $platform = str_in($in, 'platform', 20);
        if ($u === null || !self::verifyPassword($u, $pw)) {
            if ($u === null) {
                password_verify($pw, '$2y$10$P2iUXyaFgP8oKvR2x.wbkOuikCSi468xCLy5UAHXc469pOEEL/SZu'); // same timing
            }
            self::recordFailure($key, self::MAX_FAILED);
            self::recordFailure(self::ipKey(), self::IP_MAX_FAILED);
            if ($u !== null) {
                log_event($u['id'], 'login_failed', $device, $platform);
            }
            throw new ApiError('err_invalid_credentials', 401);
        }
        Db::run('DELETE FROM failed_logins WHERE login_key = ?', [$key]);
        if ($u['status'] !== 'active') {
            throw new ApiError('err_blocked', 403);
        }
        $token = rtrim(strtr(base64_encode(random_bytes(32)), '+/', '-_'), '=');
        $sessionId = uuid4();
        $now = db_now();
        Db::tx(function () use ($u, $token, $sessionId, $now, $device, $platform, $in) {
            Db::run(
                'INSERT INTO sessions (id, user_id, token_hash, started_at, last_heartbeat_at, expires_at, device, platform, app_version)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
                [$sessionId, $u['id'], hash('sha256', $token), $now, $now, db_now(self::SESSION_DAYS * 86400), $device, $platform, str_in($in, 'app_version', 30)]
            );
            Db::run('UPDATE users SET last_login_at = ?, last_seen_at = ?, login_count = login_count + 1 WHERE id = ?', [$now, $now, $u['id']]);
            log_event($u['id'], 'login', $device, $platform);
            if ($u['role'] === 'admin') {
                log_audit($u, 'admin_login', $u);
            }
        });
        return ['token' => $token, 'session_id' => $sessionId, 'profile' => self::publicProfile(self::userById($u['id']))];
    }

    /** Counts study time (at most 2 minutes per beat) and returns the current profile. */
    public static function heartbeat(array $in): array
    {
        $u = self::require(true);
        $s = self::$session;
        $now = db_now();
        $last = strtotime($s['last_heartbeat_at'] . ' UTC');
        $delta = max(0, min(120, time() - (int)$last));
        Db::run(
            'UPDATE sessions SET last_heartbeat_at = ?, duration_seconds = duration_seconds + ?, expires_at = ? WHERE id = ?',
            [$now, $delta, db_now(self::SESSION_DAYS * 86400), $s['id']]
        );
        Db::run('UPDATE users SET last_seen_at = ?, total_seconds = total_seconds + ? WHERE id = ?', [$now, $delta, $u['id']]);
        if (!empty($in['resumed'])) {
            log_event($u['id'], 'resume', $s['device'], $s['platform']);
        }
        return ['profile' => self::publicProfile(self::userById($u['id']))];
    }

    public static function me(): array
    {
        $u = self::require(true);
        return ['profile' => self::publicProfile($u)];
    }

    public static function logout(): array
    {
        $u = self::require(true);
        self::endSession(self::$session['id'], 'logout');
        log_event($u['id'], 'logout', self::$session['device'], self::$session['platform']);
        return ['ok' => true];
    }

    public static function changePassword(array $in): array
    {
        $u = self::require(true);
        $current = (string)($in['current'] ?? '');
        $next = (string)($in['next'] ?? '');
        if (!self::verifyPassword($u, $current)) {
            throw new ApiError('err_CURRENT_PASSWORD_WRONG');
        }
        check_password_policy($next);
        if ($current === $next) {
            throw new ApiError('err_PASSWORD_SAME');
        }
        Db::run(
            'UPDATE users SET password_hash = ?, legacy_hash = NULL, must_change_password = 0, updated_at = ? WHERE id = ?',
            [hash_password($next), db_now(), $u['id']]
        );
        // Other devices must sign in again with the new password.
        self::endAllSessions($u['id'], 'password_changed', self::$session['id']);
        log_event($u['id'], 'password_changed');
        if ($u['role'] === 'admin') {
            log_audit($u, 'admin_password_changed', $u);
        }
        return ['profile' => self::publicProfile(self::userById($u['id']))];
    }

    public static function setLanguage(array $in): array
    {
        $u = self::require(true);
        $lang = (string)($in['lang'] ?? '');
        if (!in_array($lang, LANGS, true)) {
            throw new ApiError('err_VALIDATION');
        }
        Db::run('UPDATE users SET preferred_lang = ? WHERE id = ?', [$lang, $u['id']]);
        return ['ok' => true];
    }

    /** Creates a user row. [$passwordHash] is a password_hash() value; [$legacy] a PBKDF2 record. */
    public static function insertUser(array $f, ?string $passwordHash, ?array $legacy = null): string
    {
        $id = $f['id'] ?? uuid4();
        $now = db_now();
        Db::run(
            'INSERT INTO users (id, username, username_key, full_name, school, grade, role, status, must_change_password,
               permissions, preferred_lang, unt_level, target_score, request_id, password_hash, legacy_hash, login_count,
               total_seconds, created_at, created_by, last_login_at, last_seen_at, updated_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
                $id, $f['username'], mb_strtolower($f['username']), $f['full_name'] ?? null, $f['school'] ?? null,
                $f['grade'] ?? null, ($f['role'] ?? '') === 'admin' ? 'admin' : 'student',
                ($f['status'] ?? '') === 'blocked' ? 'blocked' : 'active', !empty($f['must_change_password']) ? 1 : 0,
                json_enc((object)($f['permissions'] ?? [])), in_array($f['preferred_lang'] ?? '', LANGS, true) ? $f['preferred_lang'] : 'kk',
                in_array($f['unt_level'] ?? null, UNT_LEVELS, true) ? $f['unt_level'] : null,
                isset($f['target_score']) && is_numeric($f['target_score']) ? max(0, min(140, (int)$f['target_score'])) : null,
                $f['request_id'] ?? null, $passwordHash, $legacy ? json_enc($legacy) : null,
                (int)($f['login_count'] ?? 0), (int)($f['total_seconds'] ?? 0),
                from_iso($f['created_at'] ?? null) ?? $now, $f['created_by'] ?? null,
                from_iso($f['last_login_at'] ?? null), from_iso($f['last_seen_at'] ?? null), $now,
            ]
        );
        return $id;
    }
}

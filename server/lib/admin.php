<?php
declare(strict_types=1);

/**
 * Administrator API. Every route checks the administrator role on the server; the app's admin
 * screens only decide what to show.
 */
final class Admin
{
    private static function target(string $id): array
    {
        $u = is_uuid($id) ? Auth::userById($id) : null;
        if ($u === null) {
            throw new ApiError('err_USER_NOT_FOUND', 404);
        }
        return $u;
    }

    private static function activeAdmins(): int
    {
        return (int)Db::value("SELECT COUNT(*) FROM users WHERE role = 'admin' AND status = 'active'");
    }

    /** Sanitised permission flags (booleans only). */
    private static function permissions(mixed $p): array
    {
        $out = [];
        foreach (is_array($p) ? $p : [] as $k => $v) {
            if (is_string($k) && preg_match('/^[a-z_]{1,40}$/', $k)) {
                $out[$k] = (bool)$v;
            }
        }
        return $out;
    }

    /**
     * Everything the admin screens show: accounts, sessions, logs, requests, notifications and the
     * learning documents (only those whose revision the device does not already have).
     */
    public static function snapshot(array $in): array
    {
        Auth::requireAdmin();
        $known = is_array($in['known'] ?? null) ? $in['known'] : [];
        $accounts = array_map([Auth::class, 'publicProfile'], Db::all('SELECT * FROM users ORDER BY created_at'));
        $sessions = array_reverse(Db::all('SELECT * FROM sessions ORDER BY started_at DESC LIMIT 5000'));
        $events = array_reverse(Db::all('SELECT * FROM auth_events ORDER BY id DESC LIMIT 5000'));
        $audit = array_reverse(Db::all('SELECT * FROM audit_log ORDER BY at DESC LIMIT 5000'));
        $docs = [];
        $revs = [];
        foreach (Db::all('SELECT user_id, doc_key, revision FROM user_documents') as $r) {
            $k = $r['user_id'] . '|' . $r['doc_key'];
            $revs[$k] = (int)$r['revision'];
            if ((int)($known[$k] ?? -1) !== (int)$r['revision']) {
                $docs[$k] = null;
            }
        }
        if ($docs !== []) {
            foreach (array_chunk(array_keys($docs), 200) as $chunk) {
                $where = implode(' OR ', array_fill(0, count($chunk), '(user_id = ? AND doc_key = ?)'));
                $args = [];
                foreach ($chunk as $k) {
                    array_push($args, ...explode('|', $k, 2));
                }
                foreach (Db::all("SELECT user_id, doc_key, data, revision FROM user_documents WHERE $where", $args) as $r) {
                    $docs[$r['user_id'] . '|' . $r['doc_key']] = ['revision' => (int)$r['revision'], 'data' => json_dec($r['data'])];
                }
            }
        }
        return [
            'accounts' => $accounts,
            'sessions' => array_map(fn($s) => [
                'id' => $s['id'], 'user_id' => $s['user_id'], 'started_at' => iso($s['started_at']),
                'last_heartbeat_at' => iso($s['last_heartbeat_at']), 'ended_at' => iso($s['ended_at']),
                'end_reason' => $s['end_reason'], 'duration_seconds' => (int)$s['duration_seconds'],
                'device' => $s['device'], 'platform' => $s['platform'], 'app_version' => $s['app_version'],
            ], $sessions),
            'auth_events' => array_map(fn($e) => [
                'user_id' => $e['user_id'], 'event' => $e['event'], 'at' => iso($e['at']),
                'device' => $e['device'] ?? '', 'platform' => $e['platform'] ?? '',
            ], $events),
            'audit' => array_map(fn($a) => [
                'id' => $a['id'], 'at' => iso($a['at']), 'admin_id' => $a['admin_id'], 'admin_username' => $a['admin_username'],
                'action' => $a['action'], 'target_user_id' => $a['target_user_id'], 'target_username' => $a['target_username'],
                'details' => json_dec($a['details']) ?? (object)[],
            ], $audit),
            'requests' => array_map([Requests::class, 'publicRequest'], Db::all('SELECT * FROM account_requests ORDER BY created_at')),
            'notifications' => array_map(fn($n) => [
                'id' => $n['id'], 'target_user_id' => $n['target_user_id'], 'title' => json_dec($n['title']),
                'body' => json_dec($n['body']), 'kind' => $n['kind'], 'created_at' => iso($n['created_at']), 'created_by' => $n['created_by'],
            ], Db::all('SELECT * FROM notifications ORDER BY created_at DESC LIMIT 500')),
            'revisions' => (object)$revs,
            'docs' => (object)$docs,
        ];
    }

    public static function createUser(array $in): array
    {
        $me = Auth::requireAdmin();
        $name = username_in($in);
        if (Auth::userByName($name) !== null) {
            throw new ApiError('err_USERNAME_TAKEN', 409);
        }
        $pw = (string)($in['password'] ?? '');
        check_password_policy($pw);
        $id = Auth::insertUser([
            'username' => $name,
            'full_name' => str_in($in, 'full_name', 120),
            'school' => str_in($in, 'school', 160),
            'grade' => str_in($in, 'grade', 40),
            'role' => ($in['role'] ?? '') === 'admin' ? 'admin' : 'student',
            'must_change_password' => true,
            'permissions' => self::permissions($in['permissions'] ?? []),
            'created_by' => $me['id'],
        ], hash_password($pw));
        $u = Auth::userById($id);
        log_audit($me, 'account_created', $u, ['role' => $u['role']]);
        return ['id' => $id, 'username' => $name];
    }

    public static function updateUser(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $name = $u['username'];
        if (isset($in['username']) && trim((string)$in['username']) !== $u['username']) {
            $name = username_in($in);
            $other = Auth::userByName($name);
            if ($other !== null && $other['id'] !== $u['id']) {
                throw new ApiError('err_USERNAME_TAKEN', 409);
            }
        }
        Db::run(
            'UPDATE users SET username = ?, username_key = ?, full_name = ?, school = ?, grade = ?, updated_at = ? WHERE id = ?',
            [$name, mb_strtolower($name), str_in($in, 'full_name', 120), str_in($in, 'school', 160), str_in($in, 'grade', 40), db_now(), $u['id']]
        );
        log_audit($me, 'account_updated', Auth::userById($u['id']));
        return ['ok' => true];
    }

    public static function resetPassword(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $pw = (string)($in['password'] ?? '');
        check_password_policy($pw);
        Db::run(
            'UPDATE users SET password_hash = ?, legacy_hash = NULL, must_change_password = 1, updated_at = ? WHERE id = ?',
            [hash_password($pw), db_now(), $u['id']]
        );
        if ($u['id'] !== $me['id']) {
            Auth::endAllSessions($u['id'], 'password_reset');
        }
        log_audit($me, 'password_reset', $u);
        return ['ok' => true];
    }

    public static function setBlocked(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $blocked = !empty($in['blocked']);
        if ($blocked && $u['id'] === $me['id']) throw new ApiError('err_CANNOT_BLOCK_SELF');
        if ($blocked && $u['role'] === 'admin' && $u['status'] === 'active' && self::activeAdmins() <= 1) throw new ApiError('err_LAST_ADMIN');
        Db::run('UPDATE users SET status = ?, updated_at = ? WHERE id = ?', [$blocked ? 'blocked' : 'active', db_now(), $u['id']]);
        if ($blocked) {
            Auth::endAllSessions($u['id'], 'blocked');
        }
        log_audit($me, $blocked ? 'account_blocked' : 'account_unblocked', $u);
        return ['ok' => true];
    }

    public static function deleteUser(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        if ($u['id'] === $me['id']) throw new ApiError('err_CANNOT_DELETE_SELF');
        if ($u['role'] === 'admin' && $u['status'] === 'active' && self::activeAdmins() <= 1) throw new ApiError('err_LAST_ADMIN');
        Db::run('DELETE FROM users WHERE id = ?', [$u['id']]); // sessions, documents and results cascade
        log_audit($me, 'account_deleted', $u);
        return ['ok' => true];
    }

    public static function setPermissions(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $p = self::permissions($in['permissions'] ?? []);
        Db::run('UPDATE users SET permissions = ?, updated_at = ? WHERE id = ?', [json_enc((object)$p), db_now(), $u['id']]);
        log_audit($me, 'permissions_changed', $u, $p);
        return ['ok' => true];
    }

    public static function setRole(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $role = ($in['role'] ?? '') === 'admin' ? 'admin' : 'student';
        if ($u['id'] === $me['id']) throw new ApiError('err_CANNOT_CHANGE_OWN_ROLE');
        if ($u['role'] === 'admin' && $role !== 'admin' && self::activeAdmins() <= 1) throw new ApiError('err_LAST_ADMIN');
        Db::run('UPDATE users SET role = ?, updated_at = ? WHERE id = ?', [$role, db_now(), $u['id']]);
        log_audit($me, 'role_changed', $u, ['role' => $role]);
        return ['ok' => true];
    }

    public static function setUntLevel(array $in): array
    {
        $me = Auth::requireAdmin();
        $u = self::target((string)($in['user_id'] ?? ''));
        $level = $in['level'] ?? null;
        $score = $in['target_score'] ?? null;
        if ($level !== null && !in_array($level, UNT_LEVELS, true)) throw new ApiError('err_VALIDATION');
        if ($score !== null && (!is_int($score) || $score < 0 || $score > 140)) throw new ApiError('err_VALIDATION');
        Db::run('UPDATE users SET unt_level = ?, target_score = ?, updated_at = ? WHERE id = ?', [$level, $score, db_now(), $u['id']]);
        log_audit($me, 'unt_level_changed', $u, ['level' => $level, 'target_score' => $score]);
        return ['ok' => true];
    }

    private static function pendingRequest(string $id): array
    {
        $r = Db::one('SELECT * FROM account_requests WHERE id = ? FOR UPDATE', [$id]);
        if ($r === null) throw new ApiError('err_REQUEST_NOT_FOUND', 404);
        if ($r['status'] !== 'pending') throw new ApiError('err_REQUEST_DECIDED', 409);
        return $r;
    }

    public static function approveRequest(array $in): array
    {
        $me = Auth::requireAdmin();
        return Db::tx(function () use ($me, $in) {
            $r = self::pendingRequest((string)($in['request_id'] ?? ''));
            if (Auth::userByName($r['username']) !== null) throw new ApiError('err_USERNAME_TAKEN', 409);
            $level = $in['unt_level'] ?? null;
            $id = Auth::insertUser([
                'username' => $r['username'], 'full_name' => $r['full_name'], 'school' => $r['school'], 'grade' => $r['grade'],
                'role' => 'student', 'created_by' => $me['id'], 'request_id' => $r['id'],
                'unt_level' => in_array($level, UNT_LEVELS, true) ? $level : null,
            ], $r['password_hash']);
            Db::run(
                "UPDATE account_requests SET status = 'approved', decided_at = ?, decided_by = ?, account_id = ?, password_hash = NULL WHERE id = ?",
                [db_now(), $me['username'], $id, $r['id']]
            );
            log_audit($me, 'request_approved', Auth::userById($id));
            return ['account_id' => $id];
        });
    }

    public static function rejectRequest(array $in): array
    {
        $me = Auth::requireAdmin();
        return Db::tx(function () use ($me, $in) {
            $r = self::pendingRequest((string)($in['request_id'] ?? ''));
            $reason = str_in($in, 'reason', 500);
            Db::run(
                "UPDATE account_requests SET status = 'rejected', decided_at = ?, decided_by = ?, reason = ?, password_hash = NULL WHERE id = ?",
                [db_now(), $me['username'], $reason, $r['id']]
            );
            log_audit($me, 'request_rejected', ['username' => $r['username']], ['reason' => $reason]);
            return ['ok' => true];
        });
    }

    public static function notify(array $in): array
    {
        $me = Auth::requireAdmin();
        $clean = function ($v): array {
            $out = [];
            foreach (LANGS as $l) {
                $s = is_array($v) && is_string($v[$l] ?? null) ? trim($v[$l]) : '';
                if (mb_strlen($s) > 2000) throw new ApiError('err_VALIDATION');
                if ($s !== '') $out[$l] = $s;
            }
            if ($out === []) throw new ApiError('err_required');
            return $out;
        };
        $title = $clean($in['title'] ?? null);
        $body = $clean($in['body'] ?? null);
        $target = $in['target_user_id'] ?? null;
        $t = $target === null ? null : self::target((string)$target);
        Db::run(
            'INSERT INTO notifications (id, target_user_id, title, body, kind, created_at, created_by) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [uuid4(), $t['id'] ?? null, json_enc($title), json_enc($body), 'admin', db_now(), $me['id']]
        );
        log_audit($me, 'notification_sent', $t, ['title' => $title]);
        return ['ok' => true];
    }

    /**
     * Migration from an offline device: the app's backup file (accounts with PBKDF2 hashes, never
     * plain passwords, and their learning data). New accounts are added; for an account that
     * already exists (same id, or same username) the learning data is merged. Nothing is deleted.
     */
    public static function importBackup(array $in): array
    {
        $me = Auth::requireAdmin();
        $backup = $in['backup'] ?? null;
        if (!is_array($backup) || ($backup['format'] ?? '') !== 'elanplair-up-backup' || !is_array($backup['accounts'] ?? null)) {
            throw new ApiError('err_BACKUP_FORMAT');
        }
        $learning = is_array($backup['learning'] ?? null) ? $backup['learning'] : [];
        $added = $merged = 0;
        $skipped = [];
        foreach ($backup['accounts'] as $a) {
            if (!is_array($a)) continue;
            $oldId = (string)($a['id'] ?? '');
            $name = (string)($a['username'] ?? '');
            if (!is_uuid($oldId) || !preg_match(USERNAME_PATTERN, $name) || !valid_legacy_hash($a['password'] ?? null)) {
                $skipped[] = $name === '' ? '?' : $name;
                continue;
            }
            Db::tx(function () use ($a, $oldId, $name, $me, $learning, &$added, &$merged) {
                $existing = Auth::userById($oldId) ?? Auth::userByName($name);
                if ($existing !== null) {
                    $userId = $existing['id'];
                    $merged++;
                } else {
                    $userId = Auth::insertUser([
                        'id' => $oldId, 'username' => $name, 'full_name' => is_string($a['full_name'] ?? null) ? mb_substr($a['full_name'], 0, 120) : null,
                        'school' => is_string($a['school'] ?? null) ? mb_substr($a['school'], 0, 160) : null,
                        'grade' => is_string($a['grade'] ?? null) ? mb_substr($a['grade'], 0, 40) : null,
                        'role' => $a['role'] ?? 'student', 'status' => $a['status'] ?? 'active',
                        'must_change_password' => !empty($a['must_change_password']),
                        'permissions' => self::permissions($a['permissions'] ?? []), 'preferred_lang' => $a['preferred_lang'] ?? 'kk',
                        'unt_level' => $a['unt_level'] ?? null, 'target_score' => $a['target_score'] ?? null,
                        'login_count' => $a['login_count'] ?? 0, 'total_seconds' => $a['total_seconds'] ?? 0,
                        'created_at' => $a['created_at'] ?? null, 'created_by' => $me['id'],
                        'last_login_at' => $a['last_login_at'] ?? null, 'last_seen_at' => $a['last_seen_at'] ?? null,
                    ], null, $a['password']);
                    $added++;
                }
                $data = $learning[$oldId] ?? null;
                if (is_array($data)) {
                    foreach (Sync::KEYS as $key) {
                        if (is_array($data[$key] ?? null)) {
                            Sync::save($userId, $key, $data[$key], -1); // -1: always merge with what is there
                        }
                    }
                }
            });
        }
        log_audit($me, 'data_imported', null, ['added' => $added, 'merged' => $merged, 'skipped' => count($skipped), 'source' => 'device_backup']);
        return ['added' => $added, 'merged' => $merged, 'skipped' => $skipped];
    }

    public static function bankReport(): array
    {
        Auth::requireAdmin();
        return ['subjects' => Questions::report(), 'revision' => Questions::revision()];
    }

    public static function questionSave(array $in): array
    {
        return Questions::save(Auth::requireAdmin(), $in);
    }

    public static function questionDelete(array $in): array
    {
        return Questions::delete(Auth::requireAdmin(), $in);
    }

    public static function questionsImport(array $in): array
    {
        return Questions::import(Auth::requireAdmin(), $in);
    }
}

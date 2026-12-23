<?php
declare(strict_types=1);

/** Account requests from the login screen, and notifications. */
final class Requests
{
    public const MAX_PENDING = 500;

    public static function publicRequest(array $r): array
    {
        return [
            'id' => $r['id'], 'username' => $r['username'], 'full_name' => $r['full_name'], 'school' => $r['school'],
            'grade' => $r['grade'], 'contact' => $r['contact'], 'message' => $r['message'], 'status' => $r['status'],
            'created_at' => iso($r['created_at']), 'decided_at' => iso($r['decided_at']), 'decided_by' => $r['decided_by'],
            'reason' => $r['reason'], 'account_id' => $r['account_id'],
        ];
    }

    public static function submit(array $in): array
    {
        $name = username_in($in);
        $pw = (string)($in['password'] ?? '');
        check_password_policy($pw);
        $full = str_in($in, 'full_name', 120, true);
        if (mb_strlen($full) < 2) {
            throw new ApiError('err_required');
        }
        $key = mb_strtolower($name);
        if (Auth::userByName($name) !== null) {
            throw new ApiError('err_USERNAME_TAKEN');
        }
        if (Db::value("SELECT COUNT(*) FROM account_requests WHERE username_key = ? AND status = 'pending'", [$key]) > 0) {
            throw new ApiError('err_REQUEST_EXISTS');
        }
        if (Db::value("SELECT COUNT(*) FROM account_requests WHERE status = 'pending'") >= self::MAX_PENDING) {
            throw new ApiError('err_TOO_MANY_REQUESTS', 429);
        }
        $id = uuid4();
        Db::run(
            'INSERT INTO account_requests (id, username, username_key, full_name, school, grade, contact, message, status, password_hash, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [$id, $name, $key, $full, str_in($in, 'school', 160), str_in($in, 'grade', 40), str_in($in, 'contact', 160),
             str_in($in, 'message', 1000), 'pending', hash_password($pw), db_now()]
        );
        log_audit(null, 'request_submitted', ['username' => $name]);
        return ['request' => self::publicRequest(Db::one('SELECT * FROM account_requests WHERE id = ?', [$id]))];
    }

    /**
     * Status of the latest request for a username. The password chosen in the request is required
     * while it is pending, so nobody else can read it.
     */
    public static function status(array $in): array
    {
        $name = username_in($in);
        $r = Db::one('SELECT * FROM account_requests WHERE username_key = ? ORDER BY created_at DESC LIMIT 1', [mb_strtolower($name)]);
        if ($r === null) {
            return ['request' => null];
        }
        if ($r['status'] === 'pending' && !password_verify((string)($in['password'] ?? ''), (string)$r['password_hash'])) {
            return ['request' => null];
        }
        return ['request' => ['status' => $r['status'], 'created_at' => iso($r['created_at']), 'reason' => $r['reason']]];
    }
}

final class Notifications
{
    public static function list(): array
    {
        $u = Auth::require(true);
        $rows = Db::all(
            'SELECT n.*, r.read_at FROM notifications n
               LEFT JOIN notification_reads r ON r.notification_id = n.id AND r.user_id = ?
              WHERE n.target_user_id IS NULL OR n.target_user_id = ?
              ORDER BY n.created_at DESC LIMIT 100',
            [$u['id'], $u['id']]
        );
        return ['notifications' => array_map(fn($n) => [
            'id' => $n['id'], 'target_user_id' => $n['target_user_id'], 'title' => json_dec($n['title']),
            'body' => json_dec($n['body']), 'kind' => $n['kind'], 'created_at' => iso($n['created_at']),
            'read' => $n['read_at'] !== null,
        ], $rows)];
    }

    public static function markRead(array $in): array
    {
        $u = Auth::require(true);
        $ids = array_filter(is_array($in['ids'] ?? null) ? $in['ids'] : [], 'is_uuid');
        foreach (array_slice(array_values($ids), 0, 200) as $id) {
            Db::run(
                'INSERT IGNORE INTO notification_reads (user_id, notification_id, read_at)
                 SELECT ?, id, ? FROM notifications WHERE id = ? AND (target_user_id IS NULL OR target_user_id = ?)',
                [$u['id'], db_now(), $id, $u['id']]
            );
        }
        return ['ok' => true];
    }
}

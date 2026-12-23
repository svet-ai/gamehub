<?php
declare(strict_types=1);

/**
 * Learning data sync. Each user has one JSON document per kind. A device sends its copy with the
 * revision it was based on. If nobody changed the document since, the copy replaces it (so
 * deletions are kept); otherwise both versions are merged without losing results.
 */
final class Sync
{
    public const KEYS = ['attempts', 'bookmarks', 'mistakes', 'question_history', 'study'];
    public const MAX_DOC_BYTES = 8_000_000;

    public static function docs(string $userId, array $known = []): array
    {
        $out = [];
        foreach (Db::all('SELECT doc_key, data, revision, updated_at FROM user_documents WHERE user_id = ?', [$userId]) as $r) {
            $have = $known[$r['doc_key']] ?? null;
            if (is_numeric($have) && (int)$have === (int)$r['revision']) {
                continue;
            }
            $out[$r['doc_key']] = ['revision' => (int)$r['revision'], 'updated_at' => iso($r['updated_at']), 'data' => json_dec($r['data'])];
        }
        return $out;
    }

    public static function pull(array $in): array
    {
        $u = Auth::require();
        $known = is_array($in['known'] ?? null) ? $in['known'] : [];
        return ['docs' => (object)self::docs($u['id'], $known), 'server_time' => iso(db_now())];
    }

    public static function push(array $in): array
    {
        $u = Auth::require();
        $key = (string)($in['key'] ?? '');
        if (!in_array($key, self::KEYS, true)) {
            throw new ApiError('err_VALIDATION', 400, 'unknown document');
        }
        $data = $in['data'] ?? null;
        if (!is_array($data)) {
            throw new ApiError('err_VALIDATION', 400, 'data');
        }
        $base = (int)($in['base_revision'] ?? 0);
        return self::save($u['id'], $key, $data, $base);
    }

    /** Stores a document for [userId]; used by push and by the backup import. */
    public static function save(string $userId, string $key, array $data, int $baseRevision): array
    {
        return Db::tx(function () use ($userId, $key, $data, $baseRevision) {
            $row = Db::one('SELECT data, revision FROM user_documents WHERE user_id = ? AND doc_key = ? FOR UPDATE', [$userId, $key]);
            $merged = false;
            if ($row === null) {
                $result = self::clean($key, $data);
                $revision = 1;
            } else {
                $current = json_dec($row['data']);
                if ($baseRevision === (int)$row['revision']) {
                    $result = self::clean($key, $data);
                } else {
                    $result = self::merge($key, is_array($current) ? $current : [], $data);
                    $merged = true;
                }
                if (json_enc($result) === json_enc($current)) {
                    return ['revision' => (int)$row['revision'], 'data' => $result, 'merged' => $merged];
                }
                $revision = (int)$row['revision'] + 1;
            }
            $json = json_enc($key === 'bookmarks' || $key === 'question_history' || $key === 'study' ? (object)$result : $result);
            if (strlen($json) > self::MAX_DOC_BYTES) {
                throw new ApiError('err_VALIDATION', 413, 'document too large');
            }
            Db::run(
                'INSERT INTO user_documents (user_id, doc_key, data, revision, updated_at) VALUES (?, ?, ?, ?, ?)
                 ON DUPLICATE KEY UPDATE data = VALUES(data), revision = VALUES(revision), updated_at = VALUES(updated_at)',
                [$userId, $key, $json, $revision, db_now()]
            );
            if ($key === 'attempts') {
                self::indexResults($userId, $result);
            }
            return ['revision' => $revision, 'data' => json_dec($json), 'merged' => $merged];
        });
    }

    /** Drops malformed entries so one bad record cannot break other devices. */
    private static function clean(string $key, array $d): array
    {
        switch ($key) {
            case 'attempts':
                $seen = [];
                $out = [];
                foreach ($d as $a) {
                    if (is_array($a) && is_string($a['id'] ?? null) && isset($a['finished_at']) && !isset($seen[$a['id']])) {
                        $seen[$a['id']] = true;
                        $out[] = $a;
                    }
                }
                return $out;
            case 'bookmarks':
                $ids = array_values(array_unique(array_filter(array_map(
                    fn($x) => is_scalar($x) ? (string)$x : null,
                    is_array($d['ids'] ?? null) ? $d['ids'] : []
                ))));
                return ['ids' => $ids];
            case 'mistakes':
                $out = [];
                foreach ($d as $m) {
                    if (is_array($m) && is_string($m['question_id'] ?? null)) {
                        $out[$m['question_id']] = $m;
                    }
                }
                return array_values($out);
            case 'question_history':
                $seen = [];
                foreach (is_array($d['seen'] ?? null) ? $d['seen'] : [] as $k => $v) {
                    if (is_string($v)) {
                        $seen[(string)$k] = $v;
                    }
                }
                return ['seen' => (object)$seen];
            default:
                return $d;
        }
    }

    /** Merges two versions of a document that were changed on different devices. */
    public static function merge(string $key, array $server, array $client): array
    {
        $server = self::clean($key, $server);
        $client = self::clean($key, $client);
        switch ($key) {
            case 'attempts':
                $ids = array_flip(array_map(fn($a) => $a['id'], $server));
                foreach ($client as $a) {
                    if (!isset($ids[$a['id']])) {
                        $server[] = $a;
                    }
                }
                usort($server, fn($x, $y) => strcmp((string)$x['finished_at'], (string)$y['finished_at']));
                return $server;
            case 'bookmarks':
                return ['ids' => array_values(array_unique([...$server['ids'], ...$client['ids']]))];
            case 'mistakes':
                $by = [];
                foreach ([...$server, ...$client] as $m) {
                    $prev = $by[$m['question_id']] ?? null;
                    if ($prev === null || strcmp((string)($m['last_wrong_at'] ?? ''), (string)($prev['last_wrong_at'] ?? '')) > 0
                        || (($m['last_wrong_at'] ?? '') === ($prev['last_wrong_at'] ?? '') && !empty($m['resolved']))) {
                        $by[$m['question_id']] = $m;
                    }
                }
                return array_values($by);
            case 'question_history':
                $seen = (array)$server['seen'];
                foreach ((array)$client['seen'] as $k => $v) {
                    if (!isset($seen[$k]) || strcmp($v, $seen[$k]) > 0) {
                        $seen[$k] = $v;
                    }
                }
                return ['seen' => (object)$seen];
            default:
                return self::mergeStudy($server, $client);
        }
    }

    /**
     * Study data (notes, plans, flashcards, ...): lists of records with an id are joined by id
     * (the newer updated_at wins), maps are merged key by key, other values come from the device.
     */
    private static function mergeStudy(array $server, array $client): array
    {
        $out = $server;
        foreach ($client as $k => $v) {
            $s = $server[$k] ?? null;
            if (is_array($v) && array_is_list($v) && is_array($s) && array_is_list($s)) {
                $withIds = fn(array $l) => $l !== [] && count(array_filter($l, fn($x) => is_array($x) && isset($x['id']))) === count($l);
                if ($withIds($v) && ($s === [] || $withIds($s))) {
                    $by = [];
                    foreach ([...$s, ...$v] as $item) {
                        $prev = $by[$item['id']] ?? null;
                        if ($prev === null || strcmp((string)($item['updated_at'] ?? ''), (string)($prev['updated_at'] ?? '')) >= 0) {
                            $by[$item['id']] = $item;
                        }
                    }
                    $out[$k] = array_values($by);
                } elseif ($v !== [] && !$withIds($v)) {
                    $out[$k] = array_values(array_unique([...$s, ...$v], SORT_REGULAR));
                } else {
                    $out[$k] = $v === [] ? $s : $v;
                }
            } elseif (is_array($v) && !array_is_list($v) && is_array($s) && !array_is_list($s)) {
                $out[$k] = array_replace($s, $v);
            } else {
                $out[$k] = $v;
            }
        }
        return $out;
    }

    /** Keeps one test_results row per finished test (for admin statistics and the leaderboard). */
    public static function indexResults(string $userId, array $attempts): void
    {
        $st = Db::pdo()->prepare(
            'INSERT IGNORE INTO test_results (user_id, attempt_id, mode, score, max_score, correct_count, total_questions, duration_seconds, finished_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        foreach ($attempts as $a) {
            $answers = is_array($a['answers'] ?? null) ? $a['answers'] : [];
            $score = $max = $correct = 0;
            foreach ($answers as $r) {
                $score += (int)($r['points'] ?? 0);
                $max += (int)($r['max_points'] ?? 0);
                $correct += !empty($r['is_correct']) ? 1 : 0;
            }
            $finished = from_iso($a['finished_at'] ?? null);
            if ($finished === null) {
                continue;
            }
            $st->execute([
                $userId, mb_substr((string)$a['id'], 0, 64), mb_substr((string)($a['mode'] ?? 'practice'), 0, 20),
                $score, $max, $correct, count($answers), (int)($a['duration_seconds'] ?? 0), $finished,
            ]);
        }
    }

    /** Ranking by best full-simulation score (accounts that did not opt out). */
    public static function leaderboard(): array
    {
        $me = Auth::require();
        $rows = Db::all(
            "SELECT u.id, u.username, u.full_name, u.permissions, MAX(r.score) AS best, COUNT(*) AS tests, MAX(r.finished_at) AS last_at
               FROM test_results r JOIN users u ON u.id = r.user_id
              WHERE r.mode = 'simulation' AND u.status = 'active'
              GROUP BY u.id, u.username, u.full_name, u.permissions"
        );
        $rows = array_values(array_filter($rows, function ($r) {
            $p = json_dec($r['permissions']);
            return !(is_array($p) && ($p['show_on_leaderboard'] ?? true) === false);
        }));
        usort($rows, fn($a, $b) => ((int)$b['best'] <=> (int)$a['best']) ?: strcmp($a['last_at'], $b['last_at']));
        $out = [];
        $rank = 0;
        $prev = null;
        foreach (array_slice($rows, 0, 100) as $i => $r) {
            if ((int)$r['best'] !== $prev) {
                $rank = $i + 1;
            }
            $prev = (int)$r['best'];
            $out[] = [
                'user_id' => $r['id'], 'username' => $r['username'], 'full_name' => $r['full_name'],
                'best_score' => (int)$r['best'], 'tests' => (int)$r['tests'], 'is_me' => $r['id'] === $me['id'], 'rank' => $rank,
            ];
        }
        return ['rows' => $out];
    }
}

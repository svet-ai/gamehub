<?php
declare(strict_types=1);

/**
 * Question bank in MySQL. Questions bundled with the app are imported with revision 0 (every
 * device already has them); administrator changes get a new revision, and devices download only
 * the changes after the revision they know.
 */
final class Questions
{
    public const DIFFICULTIES = ['easy', 'medium', 'advanced'];

    public static function subjectIds(): array
    {
        return array_column(Db::all('SELECT id FROM subjects ORDER BY sort_order'), 'id');
    }

    /** Same rules as QuestionIO.normalizeItem in the app. */
    public static function normalize(array $m): array
    {
        $correct = array_map('intval', is_array($m['correct'] ?? null) ? $m['correct'] : []);
        $kind = is_string($m['kind'] ?? null) && $m['kind'] !== '' ? $m['kind'] : (count($correct) > 1 ? 'multiple' : 'single');
        $options = array_values(array_filter(
            array_map(fn($o) => trim((string)$o), is_array($m['options'] ?? null) ? $m['options'] : []),
            fn($o) => $o !== ''
        ));
        $topic = trim((string)($m['topic_id'] ?? ''));
        return [
            'id' => is_uuid($m['id'] ?? null) ? strtolower($m['id']) : null,
            'subject_id' => trim((string)($m['subject_id'] ?? '')),
            'topic_id' => $topic === '' ? null : $topic,
            'lang' => trim((string)($m['lang'] ?? '')),
            'difficulty' => trim((string)($m['difficulty'] ?? 'medium')),
            'kind' => $kind,
            'text' => trim((string)($m['text'] ?? '')),
            'options' => $options,
            'correct' => $correct,
            'explanation' => trim((string)($m['explanation'] ?? '')),
            'points' => isset($m['points']) && is_numeric($m['points']) ? (int)$m['points'] : ($kind === 'multiple' ? 2 : 1),
            'translation_group' => is_uuid($m['translation_group'] ?? null) ? strtolower($m['translation_group']) : null,
            'is_active' => !array_key_exists('is_active', $m) || !empty($m['is_active']),
        ];
    }

    /** Same checks as QuestionIO.validate in the app. */
    public static function validate(array $q, array $subjects): array
    {
        $e = [];
        if (!in_array($q['subject_id'], $subjects, true)) $e[] = 'unknown subject ' . $q['subject_id'];
        if (!in_array($q['lang'], LANGS, true)) $e[] = 'invalid lang ' . $q['lang'];
        if (!in_array($q['difficulty'], self::DIFFICULTIES, true)) $e[] = 'invalid difficulty';
        if (!in_array($q['kind'], ['single', 'multiple'], true)) $e[] = 'invalid kind';
        if (mb_strlen($q['text']) < 5) $e[] = 'text too short';
        if (mb_strlen($q['text']) > 4000) $e[] = 'text too long';
        if (mb_strlen($q['explanation']) < 10) $e[] = 'explanation too short';
        $n = count($q['options']);
        if ($n < 2 || $n > 6) $e[] = 'needs 2-6 options';
        if (count(array_unique($q['options'])) !== $n) $e[] = 'options must be unique';
        if ($q['correct'] === [] || count(array_filter($q['correct'], fn($c) => $c < 0 || $c >= $n)) > 0) $e[] = 'correct answer out of range';
        if (count(array_unique($q['correct'])) !== count($q['correct'])) $e[] = 'correct answers repeat';
        if ($q['kind'] === 'single' && count($q['correct']) !== 1) $e[] = 'single question needs exactly one answer';
        if ($q['kind'] === 'multiple' && count($q['correct']) < 2) $e[] = 'multiple question needs 2+ answers';
        if ($q['points'] < 1 || $q['points'] > 5) $e[] = 'invalid points';
        return $e;
    }

    /** Same as QuestionIO.duplicateKey (option order ignored), hashed for the unique index. */
    public static function dupKey(array $q): string
    {
        $opts = array_map('normalize_text', $q['options']);
        sort($opts, SORT_STRING);
        return hash('sha256', $q['subject_id'] . '|' . $q['lang'] . '|' . normalize_text($q['text']) . '|' . implode('|', $opts));
    }

    public static function toApi(array $r): array
    {
        return [
            'id' => $r['id'], 'subject_id' => $r['subject_id'], 'topic_id' => $r['topic_id'], 'lang' => $r['lang'],
            'difficulty' => $r['difficulty'], 'kind' => $r['kind'], 'text' => $r['text'], 'options' => json_dec($r['options']),
            'correct' => json_dec($r['correct']), 'explanation' => $r['explanation'], 'points' => (int)$r['points'],
            'translation_group' => $r['translation_group'], 'is_active' => (bool)$r['is_active'],
        ];
    }

    public static function revision(): int
    {
        return (int)(Db::value("SELECT meta_value FROM app_meta WHERE meta_key = 'question_revision'") ?? 0);
    }

    private static function nextRevision(): int
    {
        $r = self::revision() + 1;
        Db::run(
            "INSERT INTO app_meta (meta_key, meta_value) VALUES ('question_revision', ?) ON DUPLICATE KEY UPDATE meta_value = VALUES(meta_value)",
            [(string)$r]
        );
        return $r;
    }

    /** Questions added, changed or deleted after revision [since]. */
    public static function changes(array $in): array
    {
        Auth::require();
        $since = max(0, (int)($in['since'] ?? 0));
        $rows = Db::all('SELECT * FROM questions WHERE revision > ? ORDER BY revision LIMIT 5001', [$since]);
        $deleted = array_column(Db::all('SELECT id FROM question_deletions WHERE revision > ?', [$since]), 'id');
        return [
            'revision' => self::revision(),
            'items' => array_map([self::class, 'toApi'], $rows),
            'deleted' => $deleted,
        ];
    }

    private static function upsertRow(array $q, int $revision, string $source): void
    {
        Db::run(
            'INSERT INTO questions (id, subject_id, topic_id, lang, difficulty, kind, text, options, correct, explanation, points,
               translation_group, is_active, source, dup_key, revision, updated_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE subject_id = VALUES(subject_id), topic_id = VALUES(topic_id), lang = VALUES(lang),
               difficulty = VALUES(difficulty), kind = VALUES(kind), text = VALUES(text), options = VALUES(options),
               correct = VALUES(correct), explanation = VALUES(explanation), points = VALUES(points),
               translation_group = VALUES(translation_group), is_active = VALUES(is_active), source = VALUES(source),
               dup_key = VALUES(dup_key), revision = VALUES(revision), updated_at = VALUES(updated_at)',
            [
                $q['id'], $q['subject_id'], $q['topic_id'], $q['lang'], $q['difficulty'], $q['kind'], $q['text'],
                json_enc($q['options']), json_enc($q['correct']), $q['explanation'], $q['points'], $q['translation_group'],
                $q['is_active'] ? 1 : 0, $source, self::dupKey($q), $revision, db_now(),
            ]
        );
    }

    /**
     * Imports the bank files shipped with the app (assets/bank). Existing rows keep their id; a row
     * an administrator edited is not overwritten. Returns a validation report.
     */
    public static function importBundled(string $bankDir): array
    {
        $catalog = json_dec((string)@file_get_contents($bankDir . '/catalog.json'));
        if (!is_array($catalog) || !is_array($catalog['subjects'] ?? null)) {
            throw new ApiError('err_server', 500, 'catalog.json missing');
        }
        return Db::tx(function () use ($catalog, $bankDir) {
            foreach ($catalog['subjects'] as $i => $s) {
                $data = $s;
                unset($data['topics_count']);
                Db::run(
                    'INSERT INTO subjects (id, data, sort_order) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data), sort_order = VALUES(sort_order)',
                    [$s['id'], json_enc($data), $i]
                );
            }
            $subjects = array_column($catalog['subjects'], 'id');
            $admin = array_flip(array_column(Db::all("SELECT id FROM questions WHERE source = 'admin'"), 'id'));
            $deleted = array_flip(array_column(Db::all('SELECT id FROM question_deletions'), 'id'));
            $report = [];
            $inFiles = [];
            foreach ($subjects as $sid) {
                $file = $bankDir . "/questions/$sid.json";
                $items = is_file($file) ? json_dec((string)file_get_contents($file)) : [];
                $r = ['subject_id' => $sid, 'file_items' => 0, 'imported' => 0, 'kept_admin_edit' => 0, 'invalid' => [], 'duplicates' => []];
                $keys = [];
                foreach (is_array($items) ? $items : [] as $idx => $raw) {
                    $r['file_items']++;
                    $q = self::normalize(is_array($raw) ? $raw : []);
                    $errors = self::validate($q, $subjects);
                    if ($q['id'] === null) $errors[] = 'missing id';
                    if ($q['subject_id'] !== $sid) $errors[] = 'subject does not match file';
                    if ($errors !== []) {
                        $r['invalid'][] = ['index' => $idx + 1, 'error' => implode('; ', $errors)];
                        continue;
                    }
                    $dup = self::dupKey($q);
                    if (isset($keys[$dup])) {
                        $r['duplicates'][] = ['index' => $idx + 1, 'same_as' => $keys[$dup]];
                        continue;
                    }
                    $keys[$dup] = $q['id'];
                    $inFiles[$q['id']] = true;
                    if (isset($admin[$q['id']])) {
                        $r['kept_admin_edit']++;
                        continue;
                    }
                    if (isset($deleted[$q['id']])) {
                        continue; // deleted by an administrator
                    }
                    $clash = Db::value('SELECT id FROM questions WHERE dup_key = ? AND id <> ?', [$dup, $q['id']]);
                    if ($clash) {
                        $r['duplicates'][] = ['index' => $idx + 1, 'same_as' => $clash];
                        continue;
                    }
                    $prevRow = Db::one('SELECT is_active, revision FROM questions WHERE id = ?', [$q['id']]);
                    // A row that devices saw switched off needs a new revision to come back.
                    $rev = ($prevRow !== null && (int)$prevRow['revision'] > 0 && !(int)$prevRow['is_active']) ? self::nextRevision() : 0;
                    self::upsertRow($q, $rev, 'bundled');
                    $r['imported']++;
                }
                $report[] = $r;
            }
            // Bundled questions that are no longer in the files (rewritten or removed) are switched
            // off, not deleted, so saved results that point at them stay readable. Devices get the
            // change through questions/changes.
            $stale = array_values(array_filter(
                array_column(Db::all("SELECT id FROM questions WHERE source = 'bundled' AND is_active = 1"), 'id'),
                fn($id) => !isset($inFiles[$id])
            ));
            if ($stale !== []) {
                $rev = self::nextRevision();
                foreach (array_chunk($stale, 500) as $chunk) {
                    Db::run(
                        'UPDATE questions SET is_active = 0, revision = ?, updated_at = ? WHERE id IN (' . implode(',', array_fill(0, count($chunk), '?')) . ')',
                        [$rev, db_now(), ...$chunk]
                    );
                }
            }
            $report[] = ['subject_id' => '_all', 'file_items' => 0, 'imported' => 0, 'kept_admin_edit' => 0, 'invalid' => [], 'duplicates' => [], 'disabled_stale' => count($stale)];
            return $report;
        });
    }

    /** Real counts in the database: valid active rows and unique questions (translation groups). */
    public static function report(): array
    {
        $out = [];
        foreach (Db::all('SELECT id, data FROM subjects ORDER BY sort_order') as $subject) {
            $sid = $subject['id'];
            $langs = json_dec($subject['data'])['languages'] ?? LANGS;
            $rows = Db::all('SELECT lang, difficulty, translation_group, id FROM questions WHERE subject_id = ? AND is_active = 1', [$sid]);
            $groups = [];
            $byLang = ['kk' => 0, 'ru' => 0, 'en' => 0];
            $byDiff = ['easy' => 0, 'medium' => 0, 'advanced' => 0];
            foreach ($rows as $r) {
                $groups[$r['translation_group'] ?? $r['id']][$r['lang']] = true;
                $byLang[$r['lang']]++;
                $byDiff[$r['difficulty']]++;
            }
            $complete = count(array_filter($groups, fn($g) => count(array_intersect(array_keys($g), $langs)) === count($langs)));
            $out[] = [
                'subject_id' => $sid,
                'rows' => count($rows),
                'unique_questions' => count($groups),
                'languages' => $langs,
                'complete' => $complete,
                'missing_translation' => count($groups) - $complete,
                'by_lang' => $byLang,
                'by_difficulty' => $byDiff,
                'target' => 2000,
                'meets_target' => $complete >= 2000,
            ];
        }
        return $out;
    }

    // ---------------- administrator changes ----------------

    public static function save(array $admin, array $in): array
    {
        $q = self::normalize(is_array($in['question'] ?? null) ? $in['question'] : []);
        $isNew = !empty($in['is_new']) || $q['id'] === null;
        if ($isNew) {
            $q['id'] = uuid4();
        }
        $errors = self::validate($q, self::subjectIds());
        if ($errors !== []) {
            throw new ApiError('err_VALIDATION', 400, implode('; ', $errors));
        }
        return Db::tx(function () use ($admin, $q, $isNew) {
            $clash = Db::value('SELECT id FROM questions WHERE dup_key = ? AND id <> ?', [self::dupKey($q), $q['id']]);
            if ($clash) {
                throw new ApiError('err_duplicate_question', 409);
            }
            Db::run('DELETE FROM question_deletions WHERE id = ?', [$q['id']]);
            self::upsertRow($q, self::nextRevision(), 'admin');
            log_audit($admin, $isNew ? 'question_created' : 'question_updated', null, ['question_id' => $q['id'], 'subject_id' => $q['subject_id']]);
            return ['question' => self::toApi(Db::one('SELECT * FROM questions WHERE id = ?', [$q['id']]))];
        });
    }

    public static function delete(array $admin, array $in): array
    {
        $id = (string)($in['id'] ?? '');
        if (!is_uuid($id)) {
            throw new ApiError('err_VALIDATION');
        }
        Db::tx(function () use ($admin, $id) {
            $rev = self::nextRevision();
            Db::run('DELETE FROM questions WHERE id = ?', [$id]);
            Db::run(
                'INSERT INTO question_deletions (id, revision, deleted_at) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE revision = VALUES(revision)',
                [$id, $rev, db_now()]
            );
            log_audit($admin, 'question_deleted', null, ['question_id' => $id]);
        });
        return ['ok' => true];
    }

    public static function import(array $admin, array $in): array
    {
        $items = is_array($in['items'] ?? null) ? $in['items'] : [];
        if (count($items) > 5000) {
            throw new ApiError('err_VALIDATION', 413, 'at most 5000 questions per import');
        }
        $dry = !empty($in['dry_run']);
        $subjects = self::subjectIds();
        $inFile = [];
        $duplicates = $invalid = $accepted = [];
        foreach ($items as $i => $raw) {
            $q = self::normalize(is_array($raw) ? $raw : []);
            $q['id'] = uuid4();
            $errors = self::validate($q, $subjects);
            if ($errors !== []) {
                $invalid[] = ['index' => $i + 1, 'error' => implode('; ', $errors)];
                continue;
            }
            $key = self::dupKey($q);
            if (Db::value('SELECT 1 FROM questions WHERE dup_key = ?', [$key])) {
                $duplicates[] = ['index' => $i + 1, 'reason' => 'already in bank'];
                continue;
            }
            if (isset($inFile[$key])) {
                $duplicates[] = ['index' => $i + 1, 'reason' => 'duplicate inside file'];
                continue;
            }
            $inFile[$key] = true;
            $accepted[] = $q;
        }
        if (!$dry && $accepted !== []) {
            Db::tx(function () use ($accepted, $admin, $duplicates, $invalid) {
                $rev = self::nextRevision();
                foreach ($accepted as $q) {
                    self::upsertRow($q, $rev, 'admin');
                }
                log_audit($admin, 'questions_imported', null, ['inserted' => count($accepted), 'duplicates' => count($duplicates), 'invalid' => count($invalid)]);
            });
        }
        return ['inserted' => count($accepted), 'duplicates' => $duplicates, 'invalid' => $invalid, 'dry_run' => $dry];
    }
}

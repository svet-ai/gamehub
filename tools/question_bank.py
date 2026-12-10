#!/usr/bin/env python3
"""ELANPLAIR-UP question bank tool.

Content is authored in `content/` (catalog.json, lessons.json, questions/<subject>.json) and compiled into:
  * assets/bank/catalog.json              – subjects, topics, combinations, careers, lessons (bundled in the app)
  * assets/bank/questions/<subject>.json  – flat question rows with stable UUIDs (offline bank)
  * supabase/seed.sql                     – the same data for the database

Commands:
  validate                 validate content (structure, answers, duplicates, near-duplicates)
  build                    validate and write the generated files
  check                    fail if generated files are out of date (used in CI)
  stats                    print counts per subject / language / difficulty
  report                   verified Advanced questions per subject against the 3,000 target
  csv-to-json IN.csv OUT   convert a CSV (see docs/QUESTION_BANK.md) into an import payload for the admin app
  export-csv OUT.csv       export the whole bank as CSV

Only the Python standard library is used.
"""
from __future__ import annotations

import csv
import difflib
import json
import re
import sys
import unicodedata
import uuid
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
ASSETS = ROOT / "assets" / "bank"
SEED = ROOT / "supabase" / "seed.sql"
NAMESPACE = uuid.UUID("6f1c2a8e-3b4d-5e6f-8a9b-0c1d2e3f4a5b")
LANGS = ("kk", "ru", "en")
DIFFICULTIES = ("easy", "medium", "advanced")
KINDS = ("single", "multiple")


def normalize(text: str) -> str:
    text = unicodedata.normalize("NFKC", text).lower()
    text = "".join(" " if unicodedata.category(ch).startswith("P") else ch for ch in text)
    return re.sub(r"\s+", " ", text).strip()


def content_key(text: str, options: list[str]) -> str:
    return normalize(text) + "||" + "|".join(sorted(normalize(o) for o in options))


class Problems:
    legacy_non_advanced = 0

    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, msg: str) -> None:
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)


def load_json(path: Path):
    with path.open(encoding="utf-8") as f:
        return json.load(f)


def load_content():
    catalog = load_json(CONTENT / "catalog.json")
    lessons = load_json(CONTENT / "lessons.json")
    questions = {}
    for subject in catalog["subjects"]:
        path = CONTENT / "questions" / f"{subject['id']}.json"
        questions[subject["id"]] = load_json(path) if path.exists() else []
    return catalog, lessons, questions


def validate(catalog, lessons, questions) -> Problems:
    p = Problems()
    subjects = {s["id"]: s for s in catalog["subjects"]}
    topics = {}
    for s in catalog["subjects"]:
        for lang in LANGS:
            if not s["name"].get(lang):
                p.error(f"subject {s['id']}: missing name.{lang}")
        for t in s["topics"]:
            if t["id"] in topics:
                p.error(f"duplicate topic id {t['id']}")
            topics[t["id"]] = s["id"]
            for lang in LANGS:
                if not t["name"].get(lang):
                    p.error(f"topic {t['id']}: missing name.{lang}")
    for c in catalog["combinations"]:
        for key in ("a", "b"):
            if c[key] not in subjects:
                p.error(f"combination {c['id']}: unknown subject {c[key]}")
        for career in c.get("careers", []):
            for field in ("name", "description", "professions"):
                for lang in LANGS:
                    if not career[field].get(lang):
                        p.error(f"career {career['id']}: missing {field}.{lang}")

    for i, lesson in enumerate(lessons):
        sid = lesson.get("subject")
        if sid not in subjects:
            p.error(f"lesson #{i}: unknown subject {sid}")
            continue
        if lesson.get("topic") and topics.get(lesson["topic"]) != sid:
            p.error(f"lesson #{i}: topic {lesson.get('topic')} not in {sid}")
        for lang in subjects[sid]["languages"]:
            body = lesson.get(lang)
            if not body or len(body.get("title", "")) < 3 or len(body.get("body", "")) < 20:
                p.error(f"lesson #{i} ({sid}): missing or too short in {lang}")

    seen = {}
    for sid, items in questions.items():
        langs = subjects[sid]["languages"]
        texts_by_lang = defaultdict(list)
        for i, q in enumerate(items):
            where = f"{sid} #{i + 1}"
            if q.get("topic") and topics.get(q["topic"]) != sid:
                p.error(f"{where}: topic {q.get('topic')} does not belong to subject")
            if q.get("difficulty") not in DIFFICULTIES:
                p.error(f"{where}: invalid difficulty {q.get('difficulty')}")
            kind = q.get("kind", "single")
            if kind not in KINDS:
                p.error(f"{where}: invalid kind {kind}")
            answer = q.get("answer")
            if not isinstance(answer, list) or not answer or len(set(answer)) != len(answer):
                p.error(f"{where}: answer must be a non-empty list of unique indices")
                continue
            if kind == "single" and len(answer) != 1:
                p.error(f"{where}: single question needs exactly one answer")
            if kind == "multiple" and len(answer) < 2:
                p.error(f"{where}: multiple question needs at least two answers")
            n_opts = None
            for lang in langs:
                body = q.get(lang)
                if not body:
                    p.error(f"{where}: missing language {lang}")
                    continue
                text, opts, expl = body.get("q", ""), body.get("o", []), body.get("e", "")
                if len(text.strip()) < 5:
                    p.error(f"{where}/{lang}: question text too short")
                if len(expl.strip()) < 10:
                    p.error(f"{where}/{lang}: explanation too short")
                if not 2 <= len(opts) <= 6:
                    p.error(f"{where}/{lang}: needs 2-6 options")
                if len({re.sub(r"\s+", " ", o.strip()) for o in opts}) != len(opts):
                    p.error(f"{where}/{lang}: options are not unique")
                if any(not o.strip() for o in opts):
                    p.error(f"{where}/{lang}: empty option")
                if n_opts is None:
                    n_opts = len(opts)
                elif n_opts != len(opts):
                    p.error(f"{where}: option count differs between languages")
                if any(a < 0 or a >= len(opts) for a in answer):
                    p.error(f"{where}/{lang}: answer index out of range")
                key = (sid, lang, content_key(text, opts))
                if key in seen:
                    p.error(f"{where}/{lang}: duplicate of {seen[key]}")
                seen[key] = where
                for other_where, other_text in texts_by_lang[lang]:
                    ratio = difflib.SequenceMatcher(None, normalize(text), normalize(other_text)).ratio()
                    if ratio > 0.92:
                        p.warn(f"{where}/{lang}: very similar to {other_where} ({ratio:.2f})")
                texts_by_lang[lang].append((where, text))
            # Translation check: numbers in an option must be the same in every language, so a
            # translated option cannot silently move the correct answer.
            if len(langs) > 1 and all(isinstance(q.get(l), dict) for l in langs):
                opt_lists = [q[l].get("o", []) for l in langs]
                if len({len(o) for o in opt_lists}) == 1:
                    for k in range(len(opt_lists[0])):
                        nums = [tuple(sorted(re.findall(r"\d+", o[k]))) for o in opt_lists]
                        if all(nums) and len(set(nums)) > 1:
                            p.error(f"{where}: option {k + 1} has different numbers across languages {nums}")
            if q.get("difficulty") != "advanced":
                p.legacy_non_advanced += 1
            if n_opts is not None and n_opts != 4:
                p.warn(f"{where}: UNT format uses 4 options (has {n_opts})")
            extra = set(q) - {"topic", "difficulty", "kind", "answer", "id", *LANGS}
            if extra:
                p.error(f"{where}: unknown keys {sorted(extra)}")
    return p


def flatten(catalog, questions):
    """Expand authored items into one row per language with stable ids."""
    rows = defaultdict(list)
    for s in catalog["subjects"]:
        sid = s["id"]
        for i, q in enumerate(questions[sid]):
            base = q.get("id") or f"{sid}:{normalize(next(q[l]['q'] for l in s['languages'] if l in q))}"
            group = uuid.uuid5(NAMESPACE, "group:" + base)
            for lang in s["languages"]:
                body = q[lang]
                kind = q.get("kind", "single")
                rows[sid].append({
                    "id": str(uuid.uuid5(NAMESPACE, f"q:{base}:{lang}")),
                    "subject_id": sid,
                    "topic_id": q.get("topic"),
                    "lang": lang,
                    "difficulty": q["difficulty"],
                    "kind": kind,
                    "text": body["q"],
                    "options": body["o"],
                    "correct": sorted(q["answer"]),
                    "explanation": body["e"],
                    "points": 2 if kind == "multiple" else 1,
                    "translation_group": str(group),
                })
    return rows


def lesson_rows(lessons, subjects):
    out = []
    for i, lesson in enumerate(lessons):
        for lang in subjects[lesson["subject"]]["languages"]:
            body = lesson[lang]
            out.append({
                "id": str(uuid.uuid5(NAMESPACE, f"lesson:{lesson['subject']}:{lesson.get('topic')}:{lang}:{i}")),
                "subject_id": lesson["subject"],
                "topic_id": lesson.get("topic"),
                "lang": lang,
                "title": body["title"],
                "body": body["body"],
                "sort_order": i,
            })
    return out


def sql_str(v) -> str:
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, (dict, list)):
        return sql_str(json.dumps(v, ensure_ascii=False)) + "::jsonb"
    return "'" + str(v).replace("'", "''") + "'"


def render_outputs(catalog, lessons, questions):
    subjects = {s["id"]: s for s in catalog["subjects"]}
    rows = flatten(catalog, questions)
    lrows = lesson_rows(lessons, subjects)
    outputs: dict[Path, str] = {}

    bundled_catalog = {
        "exam": catalog["exam"],
        "subjects": [{k: v for k, v in s.items()} for s in catalog["subjects"]],
        "combinations": catalog["combinations"],
        "lessons": lrows,
    }
    outputs[ASSETS / "catalog.json"] = json.dumps(bundled_catalog, ensure_ascii=False, indent=1) + "\n"
    outputs[ROOT / "docs" / "QUESTION_BANK_STATUS.md"] = render_status(catalog, questions)
    for sid, items in rows.items():
        outputs[ASSETS / "questions" / f"{sid}.json"] = json.dumps(items, ensure_ascii=False, indent=1) + "\n"

    sql = ["-- GENERATED by tools/question_bank.py build — do not edit by hand.",
           "-- Starter content: subjects, topics, combinations, careers, lessons and questions.",
           "begin;"]
    for order, s in enumerate(catalog["subjects"]):
        sql.append(
            "insert into public.subjects(id, kind, name, icon, color, unt_questions, unt_max_points, languages, sort_order) values ("
            + ", ".join([sql_str(s["id"]), sql_str(s["kind"]), sql_str(s["name"]), sql_str(s["icon"]), sql_str(s["color"]),
                         sql_str(s["unt_questions"]), sql_str(s["unt_max_points"]),
                         "array[" + ", ".join(sql_str(l) for l in s["languages"]) + "]", sql_str(order)])
            + ") on conflict (id) do update set kind = excluded.kind, name = excluded.name, icon = excluded.icon, "
              "color = excluded.color, unt_questions = excluded.unt_questions, unt_max_points = excluded.unt_max_points, "
              "languages = excluded.languages, sort_order = excluded.sort_order;")
        for t_order, t in enumerate(s["topics"]):
            sql.append(
                "insert into public.topics(id, subject_id, name, sort_order) values ("
                + ", ".join([sql_str(t["id"]), sql_str(s["id"]), sql_str(t["name"]), sql_str(t_order)])
                + ") on conflict (id) do update set name = excluded.name, sort_order = excluded.sort_order;")
    for order, c in enumerate(catalog["combinations"]):
        sql.append(
            "insert into public.subject_combinations(id, subject_a, subject_b, note, sort_order) values ("
            + ", ".join([sql_str(c["id"]), sql_str(c["a"]), sql_str(c["b"]), sql_str(c.get("note")), sql_str(order)])
            + ") on conflict (id) do update set subject_a = excluded.subject_a, subject_b = excluded.subject_b, "
              "note = excluded.note, sort_order = excluded.sort_order;")
        for k, career in enumerate(c.get("careers", [])):
            sql.append(
                "insert into public.career_directions(id, combination_id, name, description, professions, sort_order) values ("
                + ", ".join([sql_str(career["id"]), sql_str(c["id"]), sql_str(career["name"]), sql_str(career["description"]),
                             sql_str(career["professions"]), sql_str(k)])
                + ") on conflict (id) do update set name = excluded.name, description = excluded.description, "
                  "professions = excluded.professions;")
    for l in lrows:
        sql.append(
            "insert into public.lessons(id, subject_id, topic_id, lang, title, body, sort_order) values ("
            + ", ".join(sql_str(l[k]) for k in ("id", "subject_id", "topic_id", "lang", "title", "body", "sort_order"))
            + ") on conflict (id) do update set title = excluded.title, body = excluded.body;")
    for sid, items in rows.items():
        for q in items:
            sql.append(
                "insert into public.questions(id, subject_id, topic_id, lang, difficulty, kind, text, options, correct, "
                "explanation, points, translation_group, content_hash, source) values ("
                + ", ".join([sql_str(q["id"]), sql_str(q["subject_id"]), sql_str(q["topic_id"]), sql_str(q["lang"]),
                             sql_str(q["difficulty"]), sql_str(q["kind"]), sql_str(q["text"]), sql_str(q["options"]),
                             "array[" + ", ".join(str(c) for c in q["correct"]) + "]::int[]",
                             sql_str(q["explanation"]), sql_str(q["points"]), sql_str(q["translation_group"]),
                             "''", "'starter'"])
                + ") on conflict do nothing;")
    sql.append("commit;")
    outputs[SEED] = "\n".join(sql) + "\n"
    return outputs, rows


def cmd_validate() -> int:
    catalog, lessons, questions = load_content()
    p = validate(catalog, lessons, questions)
    for w in p.warnings:
        print("WARN ", w)
    for e in p.errors:
        print("ERROR", e)
    print(f"{len(p.errors)} error(s), {len(p.warnings)} warning(s)")
    return 1 if p.errors else 0


def cmd_build(check_only=False) -> int:
    if cmd_validate():
        return 1
    catalog, lessons, questions = load_content()
    outputs, rows = render_outputs(catalog, lessons, questions)
    stale = []
    for path, text in outputs.items():
        if check_only:
            if not path.exists() or path.read_text(encoding="utf-8") != text:
                stale.append(path)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
    if check_only:
        for s in stale:
            print("STALE", s.relative_to(ROOT))
        if stale:
            print("Run: python3 tools/question_bank.py build")
            return 1
        print("Generated files are up to date.")
        return 0
    total = sum(len(v) for v in rows.values())
    print(f"Wrote {len(outputs)} files, {total} question rows.")
    return 0


def bank_progress(catalog, questions):
    """Per subject: unique items, advanced items, advanced items complete in every subject language."""
    target = int(catalog["exam"].get("bank_target_per_subject", 3000))
    out = []
    for s in catalog["subjects"]:
        items = questions.get(s["id"], [])
        adv = [q for q in items if q.get("difficulty") == "advanced"]
        complete = [q for q in adv if all(isinstance(q.get(l), dict) and q[l].get("q") for l in s["languages"])]
        out.append({"subject": s["id"], "languages": s["languages"], "unique": len(items),
                    "advanced": len(adv), "advanced_complete": len(complete), "target": target})
    return out


def render_status(catalog, questions) -> str:
    prog = bank_progress(catalog, questions)
    lines = [
        "# Question bank status",
        "",
        "GENERATED by `tools/question_bank.py build` from `content/` after validation; do not edit by hand.",
        "",
        "Target: **{:,} unique Advanced questions per subject** ({:,} in total). A question counts only when it",
        "passes validation (answers, options, explanation, duplicates) and exists in every language of the subject.",
        "",
        "| Subject | Languages | Verified Advanced | Target | Remaining | Other levels (kept, not counted) |",
        "|---|---|---:|---:|---:|---:|",
    ]
    lines[4] = lines[4].format(prog[0]["target"] if prog else 3000, sum(p["target"] for p in prog))
    for p in prog:
        lines.append(f"| {p['subject']} | {'/'.join(p['languages'])} | {p['advanced_complete']} | {p['target']} | "
                     f"{max(p['target'] - p['advanced_complete'], 0)} | {p['unique'] - p['advanced']} |")
    done = sum(p["advanced_complete"] for p in prog)
    total = sum(p["target"] for p in prog)
    lines += ["", f"**Total verified Advanced: {done:,} of {total:,} ({done / total * 100:.1f}%).** "
              "The target is not complete.", ""] if done < total else ["", f"**Total verified Advanced: {done:,} of {total:,}.**", ""]
    return "\n".join(lines)


def cmd_report() -> int:
    catalog, lessons, questions = load_content()
    p = validate(catalog, lessons, questions)
    if p.errors:
        print("Validation failed; fix errors first (run validate).")
        return 1
    print(f"{'subject':22} {'verified adv':>12} {'target':>7} {'remaining':>9} {'other levels':>12}")
    for r in bank_progress(catalog, questions):
        print(f"{r['subject']:22} {r['advanced_complete']:12} {r['target']:7} "
              f"{max(r['target'] - r['advanced_complete'], 0):9} {r['unique'] - r['advanced']:12}")
    return 0


def cmd_stats() -> int:
    catalog, _, questions = load_content()
    rows = flatten(catalog, questions)
    total = 0
    print(f"{'subject':22} {'items':>5} {'rows':>5}  kk  ru  en  easy med adv  multi")
    for s in catalog["subjects"]:
        items = rows[s["id"]]
        lang = Counter(r["lang"] for r in items)
        diff = Counter(r["difficulty"] for r in items)
        multi = sum(1 for r in items if r["kind"] == "multiple")
        total += len(items)
        print(f"{s['id']:22} {len(questions[s['id']]):5} {len(items):5} {lang['kk']:3} {lang['ru']:3} {lang['en']:3} "
              f"{diff['easy']:5} {diff['medium']:3} {diff['advanced']:3} {multi:6}")
    print(f"TOTAL question rows: {total}; authored items: {sum(len(v) for v in questions.values())}")
    return 0


CSV_FIELDS = ["subject_id", "topic_id", "lang", "difficulty", "kind", "text",
              "option_1", "option_2", "option_3", "option_4", "option_5", "option_6", "correct", "explanation"]


def cmd_csv_to_json(src: str, dst: str) -> int:
    items, errors = [], []
    with open(src, encoding="utf-8-sig", newline="") as f:
        for n, row in enumerate(csv.DictReader(f), start=2):
            opts = [row.get(f"option_{i}", "").strip() for i in range(1, 7)]
            opts = [o for o in opts if o]
            try:
                correct = [int(x) - 1 for x in re.split(r"[;, ]+", row["correct"].strip()) if x]
            except ValueError:
                errors.append(f"line {n}: correct must be 1-based numbers like 2 or 1;3")
                continue
            kind = row.get("kind") or ("multiple" if len(correct) > 1 else "single")
            items.append({
                "subject_id": row["subject_id"].strip(), "topic_id": (row.get("topic_id") or "").strip() or None,
                "lang": row["lang"].strip(), "difficulty": (row.get("difficulty") or "medium").strip(),
                "kind": kind, "text": row["text"].strip(), "options": opts, "correct": correct,
                "explanation": row["explanation"].strip(), "points": 2 if kind == "multiple" else 1,
            })
    for e in errors:
        print("ERROR", e)
    Path(dst).write_text(json.dumps(items, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Wrote {len(items)} questions to {dst}")
    return 1 if errors else 0


def cmd_export_csv(dst: str) -> int:
    catalog, _, questions = load_content()
    rows = flatten(catalog, questions)
    with open(dst, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=CSV_FIELDS)
        w.writeheader()
        for items in rows.values():
            for q in items:
                rec = {k: q.get(k) for k in ("subject_id", "topic_id", "lang", "difficulty", "kind", "text", "explanation")}
                for i, o in enumerate(q["options"], start=1):
                    rec[f"option_{i}"] = o
                rec["correct"] = ";".join(str(c + 1) for c in q["correct"])
                w.writerow(rec)
    print(f"Exported to {dst}")
    return 0


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    cmd, args = argv[0], argv[1:]
    if cmd == "validate":
        return cmd_validate()
    if cmd == "build":
        return cmd_build()
    if cmd == "check":
        return cmd_build(check_only=True)
    if cmd == "report":
        return cmd_report()
    if cmd == "stats":
        return cmd_stats()
    if cmd == "csv-to-json" and len(args) == 2:
        return cmd_csv_to_json(*args)
    if cmd == "export-csv" and len(args) == 1:
        return cmd_export_csv(args[0])
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

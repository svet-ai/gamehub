#!/usr/bin/env python3
"""Append authored batches to content/questions/<subject>.json with shuffled option order."""
import hashlib
import importlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import lib  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
for mod in sys.argv[1:]:
    importlib.import_module(mod)

for subject, items in lib.ITEMS.items():
    path = ROOT / "content" / "questions" / f"{subject}.json"
    original = path.read_text(encoding="utf-8")
    existing = json.loads(original)
    new_items = []
    known = {json.dumps({k: v for k, v in q.items() if k in ("kk", "ru", "en")}, sort_keys=True) for q in existing}
    added = 0
    for item in items:
        langs = [l for l in ("kk", "ru", "en") if l in item]
        n = len(item[langs[0]]["o"])
        seed = hashlib.sha256(item[langs[0]]["q"].encode()).hexdigest()
        perm = list(range(n))
        random.Random(seed).shuffle(perm)            # perm[new_pos] = old_index
        out = {k: v for k, v in item.items() if k not in langs}
        out["answer"] = sorted(perm.index(a) for a in item["answer"])
        for l in langs:
            body = item[l]
            out[l] = {"q": body["q"], "o": [body["o"][i] for i in perm], "e": body["e"]}
        key = json.dumps({l: out[l] for l in langs}, sort_keys=True)
        if key in known:
            continue
        existing.append(out)
        new_items.append(out)
        known.add(key)
        added += 1
    if new_items:
        # Append without reformatting the existing items.
        body = original.rstrip()
        assert body.endswith("]")
        body = body[:-1].rstrip()
        text = body + ",\n" + ",\n".join("  " + json.dumps(q, ensure_ascii=False) for q in new_items) + "\n]\n"
        json.loads(text)
        path.write_text(text, encoding="utf-8")
    print(f"{subject}: +{added} (now {len(existing)})")

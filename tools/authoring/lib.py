"""Helpers for authoring batches: write the correct option(s) first; merge.py shuffles options
deterministically (same order in every language) and remaps the answer indexes."""
ITEMS = {}


def Q(subject, topic, n_correct=1, **langs):
    item = {"topic": topic, "difficulty": "advanced", "kind": "multiple" if n_correct > 1 else "single",
            "answer": list(range(n_correct))}
    for lang, (q, o, e) in langs.items():
        item[lang] = {"q": q, "o": o, "e": e}
    ITEMS.setdefault(subject, []).append(item)

"""Helpers for authoring batches: write the correct option(s) first; merge.py shuffles options
deterministically (same order in every language) and remaps the answer indexes."""
ITEMS = {}


def Q(subject, topic, n_correct=1, **langs):
    item = {"topic": topic, "difficulty": "advanced", "kind": "multiple" if n_correct > 1 else "single",
            "answer": list(range(n_correct))}
    for lang, (q, o, e) in langs.items():
        item[lang] = {"q": q, "o": o, "e": e}
    ITEMS.setdefault(subject, []).append(item)


# --- Helpers used by the batches from December 2026 on -------------------------------------------
# Every item records how its answer key was established; merge.py stores it in content/verification.json:
#   computed  the answer is recalculated by code in the batch file, and no other option equals it
#   source    the answer was checked against a cited document
#   reviewed  written and re-read by the author only (still needs a subject teacher)
def _num(x, lang):
    s = f"{x:g}" if isinstance(x, float) else str(x)
    s = s.replace("-", "−")
    return s if lang == "en" else s.replace(".", ",")


def U(values, kk="", ru=None, en=None):
    """Numeric options with a unit per language; the correct value comes first."""
    ru = kk if ru is None else ru
    en = ru if en is None else en
    units = {"kk": kk, "ru": ru, "en": en}
    out = {l: [_num(v, l) + (u if u in ("%", "°", "‰") else f" {u}" if u else "") for v in values]
           for l, u in units.items()}
    out["_values"] = values
    return out


def T(subject, topic, difficulty, kk, ru, en, options, n_correct=1, value=None, source=None):
    """Trilingual item: kk/ru/en are (question, explanation); options is a shared list, a dict per
    language, or U(...). `value` is the independently calculated answer."""
    if isinstance(options, list):
        options = {l: options for l in ("kk", "ru", "en")}
    if value is not None:
        given = options.get("_values", options["en"])
        same = [abs(g - value) < 1e-9 if isinstance(g, (int, float)) else g == value for g in given]
        assert same[0] and sum(same) == 1, f"computed answer {value!r} does not match options {given}: {en[0]}"
    _add(subject, topic, difficulty, n_correct,
         {l: {"q": b[0], "o": options[l], "e": b[1]} for l, b in (("kk", kk), ("ru", ru), ("en", en))}, value, source)


def S(subject, lang, topic, difficulty, q, options, e, n_correct=1, source=None):
    """Single-language item (language and literature subjects)."""
    _add(subject, topic, difficulty, n_correct, {lang: {"q": q, "o": options, "e": e}}, None, source)


def _add(subject, topic, difficulty, n_correct, bodies, value, source):
    item = {"topic": topic, "difficulty": difficulty, "kind": "multiple" if n_correct > 1 else "single",
            "answer": list(range(n_correct)), **bodies}
    item["_check"] = {"method": "source", "source": source} if source else \
        {"method": "computed" if value is not None else "reviewed"}
    ITEMS.setdefault(subject, []).append(item)

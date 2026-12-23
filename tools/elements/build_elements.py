#!/usr/bin/env python3
"""Builds assets/study/elements.json (all 118 elements) from data1.txt and data2.txt.

Each data line: Z|symbol|en|ru|kk|mass|uses_en|uses_ru|uses_kk|desc_en|desc_ru|desc_kk
Period, group, category and the ground-state electron configuration are computed here
(Madelung order with the known exceptions); configurations from Z = 104 are predictions.
"""
import json
import pathlib

HERE = pathlib.Path(__file__).parent
ROOT = HERE.parent.parent

ORDER = ["1s", "2s", "2p", "3s", "3p", "4s", "3d", "4p", "5s", "4d", "5p", "6s", "4f", "5d", "6p", "7s", "5f", "6d", "7p"]
CAP = {"s": 2, "p": 6, "d": 10, "f": 14}
L = {"s": 0, "p": 1, "d": 2, "f": 3}
NOBLE = {2: "He", 10: "Ne", 18: "Ar", 36: "Kr", 54: "Xe", 86: "Rn"}

# Ground states that differ from the Madelung order (valence part after the noble-gas core).
EXCEPTIONS = {
    24: "3d5 4s1", 29: "3d10 4s1", 41: "4d4 5s1", 42: "4d5 5s1", 44: "4d7 5s1", 45: "4d8 5s1",
    46: "4d10", 47: "4d10 5s1", 57: "5d1 6s2", 58: "4f1 5d1 6s2", 64: "4f7 5d1 6s2",
    78: "4f14 5d9 6s1", 79: "4f14 5d10 6s1", 89: "6d1 7s2", 90: "6d2 7s2", 91: "5f2 6d1 7s2",
    92: "5f3 6d1 7s2", 93: "5f4 6d1 7s2", 96: "5f7 6d1 7s2", 103: "5f14 7s2 7p1",
}


def fill(z):
    out, left = [], z
    for sub in ORDER:
        if left <= 0:
            break
        n = min(CAP[sub[-1]], left)
        out.append((sub, n))
        left -= n
    return out


def key(sub):
    return (int(sub[:-1]), L[sub[-1]])


def config(z):
    core = max([c for c in NOBLE if c < z], default=0)
    if z in EXCEPTIONS:
        valence = EXCEPTIONS[z]
    else:
        full_core = dict(fill(core))
        val = [(s, n) for s, n in fill(z) if not (s in full_core and full_core[s] == n)]
        val.sort(key=lambda x: key(x[0]))
        valence = " ".join(f"{s}{n}" for s, n in val)
    prefix = f"[{NOBLE[core]}] " if core else ""
    return (prefix + valence).strip()


def electrons(cfg):
    total = 0
    for part in cfg.split():
        if part.startswith("["):
            total += {v: k for k, v in NOBLE.items()}[part[1:-1]]
        else:
            total += int(part[2:])
    return total


STARTS = [(1, 1), (3, 2), (11, 3), (19, 4), (37, 5), (55, 6), (87, 7)]


def period_of(z):
    return max(p for s, p in STARTS if z >= s)


def group_of(z):
    p = period_of(z)
    start = dict((pp, s) for s, pp in STARTS)[p]
    i = z - start
    if p == 1:
        return 1 if z == 1 else 18
    if p in (2, 3):
        return i + 1 if i < 2 else i + 11
    if p in (4, 5):
        return i + 1
    # periods 6 and 7: s-block, f-block (no group), then groups 4..18
    if i < 2:
        return i + 1
    if i == 2:
        return 3  # La and Ac head the f-block and are placed in group 3, as in school tables
    if i < 17:
        return None  # Ce–Lu, Th–Lr
    return i - 13


def category(z, sym):
    if 57 <= z <= 71:
        return "lanthanide"
    if 89 <= z <= 103:
        return "actinide"
    if z >= 109:
        return "unknown"
    cats = {
        "alkali": "Li Na K Rb Cs Fr", "alkaline_earth": "Be Mg Ca Sr Ba Ra",
        "nonmetal": "H C N O P S Se", "halogen": "F Cl Br I At", "noble_gas": "He Ne Ar Kr Xe Rn",
        "metalloid": "B Si Ge As Sb Te", "post_transition": "Al Ga In Sn Tl Pb Bi Po",
    }
    for c, syms in cats.items():
        if sym in syms.split():
            return c
    return "transition"


def main():
    rows = []
    for name in ("data1.txt", "data2.txt"):
        for line in (HERE / name).read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            parts = line.split("|")
            assert len(parts) == 12, line[:40]
            z, sym, en, ru, kk, mass, ue, ur, uk, de, dr, dk = parts
            z = int(z)
            cfg = config(z)
            assert electrons(cfg) == z, (z, cfg)
            radioactive_mass = mass.startswith("[")
            rows.append({
                "z": z, "symbol": sym,
                "name": {"kk": kk, "ru": ru, "en": en},
                "mass": mass.strip("[]"), "mass_number_only": radioactive_mass,
                "period": period_of(z), "group": group_of(z), "category": category(z, sym),
                "config": cfg, "config_predicted": z >= 104,
                "uses": {"kk": uk, "ru": ur, "en": ue},
                "description": {"kk": dk, "ru": dr, "en": de},
            })
    assert [r["z"] for r in rows] == list(range(1, 119)), "need Z = 1..118 in order"
    assert len({r["symbol"] for r in rows}) == 118
    out = ROOT / "assets" / "study" / "elements.json"
    out.write_text(json.dumps(rows, ensure_ascii=False, indent=0) + "\n", encoding="utf-8")
    print(f"{len(rows)} elements -> {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()

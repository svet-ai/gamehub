#!/usr/bin/env python3
"""One-off corrections made while auditing the first 351 questions (December 2026). Run once, before merging batch_w1_*.

* law / history: answers that became wrong when the Constitution of 15.03.2026 came into force on 01.07.2026
  (one-chamber Kurultai instead of the Senate and Mazhilis, new article numbers)
* repeats: questions that asked the same thing as another question in the same subject are removed
* one mistyped letter in a Kazakh option
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REMOVE = {  # subject: 1-based positions; the question that already covers the same fact is in the comment
    "history_kz": [5],        # 21
    "law": [3, 22],           # 21, 6
    "biology": [18],          # 22
    "math_literacy": [17, 19],  # 12, 7
    "russian_literature": [22],  # 11
    "informatics": [2],       # 22
    "physics": [23],          # 6
}


def item(topic, difficulty, answer, kk, ru, en, kind="single"):
    out = {"topic": topic, "difficulty": difficulty, "kind": kind, "answer": answer}
    for lang, (q, o, e) in (("kk", kk), ("ru", ru), ("en", en)):
        out[lang] = {"q": q, "o": o, "e": e}
    return out


C = "law_constitution"
REPLACE = {
    ("history_kz", 8): item("hkz_modern", "easy", [2],
        ("Қазақстан Республикасының қазіргі қолданыстағы Конституциясы қай референдумда қабылданды?", ["1995 жылғы 30 тамыздағы", "2022 жылғы 5 маусымдағы", "2026 жылғы 15 наурыздағы", "2024 жылғы 6 қазандағы"], "Жаңа Конституция 2026 жылы 15 наурызда қабылданып, 1 шілдеде күшіне енді. 1995 жылғы Конституция соған дейін қолданылды; 2022 жылы оған түзетулер енгізілді, 2024 жылғы референдум АЭС құрылысы туралы болды."),
        ("На каком референдуме была принята действующая Конституция Республики Казахстан?", ["30 августа 1995 года", "5 июня 2022 года", "15 марта 2026 года", "6 октября 2024 года"], "Новая Конституция принята 15 марта 2026 года и вступила в силу 1 июля. До этого действовала Конституция 1995 года; в 2022 году в неё внесли поправки, а референдум 2024 года был о строительстве АЭС."),
        ("At which referendum was the current Constitution of Kazakhstan adopted?", ["30 August 1995", "5 June 2022", "15 March 2026", "6 October 2024"], "The new Constitution was adopted on 15 March 2026 and took effect on 1 July. The 1995 Constitution applied until then; it was amended in 2022, and the 2024 referendum was about a nuclear power plant.")),
    ("law", 4): item(C, "easy", [3],
        ("2026 жылғы Конституция бойынша Қазақстанның жоғары өкілді органы – Құрылтай неше палатадан тұрады?", ["Екі палатадан: Сенат пен Мәжілістен", "Үш палатадан", "Екі палатадан: Құрылтай мен Халық Кеңесінен", "Ол бір палаталы"], "2026 жылғы 1 шілдеден бастап екі палаталы Парламенттің (Сенат пен Мәжіліс) орнына бір палаталы Құрылтай жұмыс істейді. Халық Кеңесі – палата емес, консультативтік орган."),
        ("Сколько палат имеет Курултай — высший представительный орган Казахстана по Конституции 2026 года?", ["Две: Сенат и Мажилис", "Три палаты", "Две: Курултай и Халық Кеңесі", "Он однопалатный"], "С 1 июля 2026 года вместо двухпалатного Парламента (Сенат и Мажилис) действует однопалатный Курултай. Халық Кеңесі — не палата, а консультативный орган."),
        ("How many chambers does the Kurultai, Kazakhstan's highest representative body under the 2026 Constitution, have?", ["Two: the Senate and the Mazhilis", "Three", "Two: the Kurultai and the Halyk Kenesi", "It has a single chamber"], "Since 1 July 2026 a one-chamber Kurultai has replaced the two-chamber Parliament (Senate and Mazhilis). The Halyk Kenesi is a consultative body, not a chamber.")),
    ("law", 12): item(C, "medium", [3],
        ("Құрылтай депутаттарының өкілеттік мерзімі қанша?", ["4 жыл", "6 жыл", "7 жыл", "5 жыл"], "Конституцияның 53-бабы: Құрылтай депутаттарының өкілеттік мерзімі – бес жыл. Жеті жыл – Президенттің өкілеттік мерзімі."),
        ("Каков срок полномочий депутатов Курултая?", ["4 года", "6 лет", "7 лет", "5 лет"], "Статья 53 Конституции: срок полномочий депутатов Курултая — пять лет. Семь лет — срок полномочий Президента."),
        ("What is the term of office of deputies of the Kurultai?", ["4 years", "6 years", "7 years", "5 years"], "Article 53 of the Constitution: Kurultai deputies serve five years. Seven years is the President's term.")),
    ("law", 14): item(C, "easy", [0, 1],
        ("2026 жылғы конституциялық реформамен таратылған органдарды таңдаңыз (бірнеше дұрыс жауап).", ["Сенат", "Мәжіліс", "Үкімет", "Конституциялық Сот"], "Екі палаталы Парламенттің орнына бір палаталы Құрылтай келді, сондықтан Сенат пен Мәжіліс жойылды. Үкімет пен Конституциялық Сот сақталды."),
        ("Выберите органы, упразднённые конституционной реформой 2026 года (несколько правильных ответов).", ["Сенат", "Мажилис", "Правительство", "Конституционный Суд"], "Двухпалатный Парламент заменён однопалатным Курултаем, поэтому Сенат и Мажилис упразднены. Правительство и Конституционный Суд сохранились."),
        ("Select the bodies abolished by the 2026 constitutional reform (more than one answer is correct).", ["Senate", "Mazhilis", "Government", "Constitutional Court"], "A one-chamber Kurultai replaced the two-chamber Parliament, so the Senate and the Mazhilis were abolished. The Government and the Constitutional Court remain."), "multiple"),
    ("law", 16): item(C, "advanced", [0],
        ("Конституция бойынша Құрылтай депутаты болу үшін азамат кемінде неше жасқа толуы тиіс?", ["25 жас", "30 жас", "18 жас", "21 жас"], "54-бап: Құрылтай депутаты – жиырма бес жасқа толған, Қазақстанда соңғы он жыл тұрақты тұратын ҚР азаматы. Сайлау құқығы 18 жастан басталады."),
        ("Какого минимального возраста должен достичь гражданин, чтобы стать депутатом Курултая?", ["25 лет", "30 лет", "18 лет", "21 год"], "Статья 54: депутатом Курултая может быть гражданин РК, достигший двадцати пяти лет и постоянно проживающий в стране последние десять лет. Право избирать наступает с 18 лет."),
        ("What is the minimum age to become a deputy of the Kurultai?", ["25", "30", "18", "21"], "Article 54: a deputy must be a citizen who has reached 25 and has lived permanently in Kazakhstan for the last ten years. The right to vote starts at 18.")),
    ("law", 21): item(C, "advanced", [3],
        ("Қазақстан Республикасының Президенті қандай мерзімге сайланады?", ["5 жылға, екі реттен артық емес", "4 жылға, шектеусіз", "7 жылға, екі реттен артық емес", "7 жылға, тек бір рет"], "Конституцияның 43-бабы: Президент жеті жыл мерзімге сайланады, бір адам бір реттен артық сайлана алмайды."),
        ("На какой срок избирается Президент Республики Казахстан?", ["На 5 лет, не более двух раз", "На 4 года, без ограничений", "На 7 лет, не более двух раз", "На 7 лет, только один раз"], "Статья 43 Конституции: Президент избирается сроком на семь лет, одно и то же лицо не может быть избрано более одного раза."),
        ("For how long is the President of Kazakhstan elected?", ["5 years, at most twice", "4 years, without limits", "7 years, at most twice", "7 years, once only"], "Article 43 of the Constitution: the President is elected for seven years, and the same person cannot be elected more than once.")),
}
# (subject, position, language, old text, new text)
EDIT = [
    ("law", 1, "kk", "Конституцияның 4-бабына", "Конституцияның 5-бабына"),
    ("law", 1, "ru", "статье 4", "статье 5"),
    ("law", 1, "en", "Article 4", "Article 5"),
    ("law", 2, "kk", "Конституцияның 40-бабы бойынша", "Конституция бойынша"),
    ("law", 2, "ru", "Согласно статье 40 Конституции", "Согласно Конституции"),
    ("law", 2, "en", "Under Article 40", "Under the Constitution"),
    ("law", 2, "kk", "Сенат Төрағасы", "Құрылтай Төрағасы"), ("law", 2, "kk", "Мәжіліс Төрағасы", "Жоғарғы Сот Төрағасы"),
    ("law", 2, "ru", "Председатель Сената", "Председатель Курултая"), ("law", 2, "ru", "Председатель Мажилиса", "Председатель Верховного Суда"),
    ("law", 2, "en", "The Chair of the Senate", "The Chair of the Kurultai"), ("law", 2, "en", "The Chair of the Mazhilis", "The Chair of the Supreme Court"),
    ("law", 10, "kk", "Конституцияның 7-бабы", "Конституцияның 9-бабы"), ("law", 10, "kk", "қазақ тілімен тең ресми", "қазақ тілімен қатар ресми"),
    ("law", 10, "ru", "Статья 7", "Статья 9"), ("law", 10, "ru", "наравне с казахским", "наряду с казахским"),
    ("law", 10, "en", "Article 7", "Article 9"), ("law", 10, "en", "on an equal basis with Kazakh", "alongside Kazakh"),
    ("law", 11, "kk", "Конституцияның 33-бабына сәйкес", "Конституция мен сайлау туралы заңға сәйкес"),
    ("law", 11, "ru", "Согласно статье 33 Конституции", "Согласно Конституции и закону о выборах"),
    ("law", 11, "en", "Under Article 33", "Under the Constitution and the election law"),
    ("law", 13, "kk", "Конституцияның 3-бабы бойынша", "Конституция бойынша"),
    ("law", 13, "ru", "По статье 3 Конституции", "По Конституции"),
    ("law", 13, "en", "Under Article 3", "Under the Constitution"),
    ("kazakh_language", 22, "kk", "мектепкӗн", "мектепге"),
]


def spans(text):
    """Start/end of every item, so untouched items keep their formatting."""
    dec, pos, out = json.JSONDecoder(), text.index("[") + 1, []
    while True:
        while text[pos] in " \n\t,":
            pos += 1
        if text[pos] == "]":
            return out
        obj, end = dec.raw_decode(text, pos)
        out.append((pos, end, obj))
        pos = end


subjects = {s for s, *_ in REPLACE} | set(REMOVE) | {e[0] for e in EDIT}
for sid in sorted(subjects):
    path = ROOT / "content" / "questions" / f"{sid}.json"
    text = path.read_text(encoding="utf-8")
    parts = []
    for n, (a, b, obj) in enumerate(spans(text), start=1):
        if n in REMOVE.get(sid, []):
            continue
        raw = text[a:b]
        if (sid, n) in REPLACE:
            raw = json.dumps(REPLACE[sid, n], ensure_ascii=False)
        edits = [e for e in EDIT if e[0] == sid and e[1] == n]
        for _, _, lang, old, new in edits:
            body = json.dumps(obj[lang], ensure_ascii=False)
            assert old in body, (sid, n, lang, old)
            obj[lang] = json.loads(body.replace(old, new))
        if edits:
            raw = json.dumps(obj, ensure_ascii=False)
        parts.append("  " + raw)
    path.write_text("[\n" + ",\n".join(parts) + "\n]\n", encoding="utf-8")
    print(sid, len(parts))

# The rewritten items were checked against the published text of the Constitution.
import sys  # noqa: E402
sys.path.insert(0, str(ROOT / "tools"))
import question_bank  # noqa: E402

data = question_bank.load_verification()
for (sid, _), q in REPLACE.items():
    data[question_bank.group_id(sid, ["kk", "ru", "en"], q)] = {
        "method": "source", "source": "Constitution of the Republic of Kazakhstan, adopted 15.03.2026, in force 01.07.2026"}
question_bank.save_verification(data)

# Question bank

## Model

Each question row has: subject, optional topic, language (`kk`, `ru`, `en`), difficulty
(`easy`, `medium`, `advanced`), kind (`single` or `multiple`), text, 2–6 options (4 is standard),
correct option indexes, explanation, points (1 for single, 2 for multiple) and an optional
translation group linking the same question across languages.

The database validates every row (trigger) and rejects duplicates with a hash of normalised text and
options, ignoring option order. A trigram index supports search and the "similar questions" check.
The app downloads the bank per subject and language in pages of 1000 and caches it for offline use,
so it scales to 10k+ questions per subject.

## Target and verification

The target is **3,000 unique Advanced questions per subject**. A question counts towards it only when:

* it passes validation: 2–6 options (4 is the UNT format), a valid correct answer, an explanation,
  no duplicate (text + options, option order ignored) and no near-duplicate;
* it exists in every language of the subject (kk/ru/en, or the single language of a language subject);
* numbers in each option are identical across languages (catches a translated option moving the answer);
* its difficulty is `advanced`. Existing Easy/Medium questions are kept for practice but not counted.

```bash
python3 tools/question_bank.py report    # verified Advanced per subject vs. 3,000
```

`build` regenerates [QUESTION_BANK_STATUS.md](QUESTION_BANK_STATUS.md), and CI fails if it is stale.
Admins see the same numbers, counted by the database, under Admin → "Question bank: target 3,000".

## Adding questions

**From the app (admins):** Admin → Questions → Import. Pick a `.json` or `.csv` file; the app validates
it, then the server performs a dry run that reports invalid rows and duplicates (in the bank and in
the file) before anything is saved. Export downloads the filtered bank as CSV or JSON.

**In the repository:** edit `content/questions/<subject>.json`, then

```bash
python3 tools/question_bank.py validate
python3 tools/question_bank.py build     # regenerates assets/bank and supabase/seed.sql
```

Authored item format (one item = the same question in each language):

```json
{"topic": "algebra", "difficulty": "medium", "kind": "single", "answer": [1],
 "kk": {"q": "...", "o": ["...","...","...","..."], "e": "..."},
 "ru": {"q": "...", "o": [...], "e": "..."},
 "en": {"q": "...", "o": [...], "e": "..."}}
```

## CSV format

```
subject_id,topic_id,lang,difficulty,kind,text,option_1,option_2,option_3,option_4,option_5,option_6,correct,explanation
mathematics,,en,easy,single,"What is 2+2?",3,4,5,6,2,"Two plus two equals four."
physics,,ru,medium,multiple,"Какие величины векторные?",Скорость,Масса,Сила,Время,"1;3","Скорость и сила имеют направление."
```

`correct` is 1-based; separate several answers with `;`. Files are UTF-8 (a BOM is accepted).
`python3 tools/question_bank.py csv-to-json in.csv out.json` converts a CSV to the import format.

Subject ids: history_kz, reading_literacy, math_literacy, mathematics, physics, chemistry, biology,
geography, world_history, law, informatics, english, kazakh_language, kazakh_literature,
russian_language, russian_literature.

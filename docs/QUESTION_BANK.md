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

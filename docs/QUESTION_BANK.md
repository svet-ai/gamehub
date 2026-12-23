# Question bank

## Model

Each question row has: subject, optional topic, language (`kk`, `ru`, `en`), difficulty
(`easy`, `medium`, `advanced`), kind (`single` or `multiple`), text, 2–6 options (4 is standard),
correct option indexes, explanation, points (1 for single, 2 for multiple) and an optional
translation group linking the same question across languages.

The app validates every question it saves or imports and rejects duplicates by normalised text and
options, ignoring option order; a word-overlap check warns about similar questions. The bank ships in
the app, and questions that admins add, edit, import or delete are stored on the device and merged on
top of it.

## Target and verification

The target is **2,000 valid unique questions per subject**, all difficulty levels together. A question counts only when:

* it passes validation: 2–6 options (4 is the UNT format), a valid correct answer and an explanation;
* it does not repeat another question in the subject. The same sentence with other numbers is a repeat too;
* it exists in every language of the subject (kk/ru/en, or the single language of a language subject);
* numbers in each option are identical across languages (catches a translated option moving the answer).

```bash
python3 tools/question_bank.py report    # valid questions per subject vs. 2,000
```

`content/verification.json` records how each answer key was checked, keyed by `translation_group`:
`computed` (recalculated by code), `source` (checked against a cited document) or `reviewed` (written and
re-read by Claude only; questions missing from the file count as this). `build` regenerates the
[validation report](QUESTION_BANK_STATUS.md), and CI fails if it is stale.

### Writing a batch

Batches live in `tools/authoring/batch_*.py` and use the helpers in `lib.py`. Give `value=` a calculation for
every numeric answer; the batch fails if it does not match the marked option. Do not refer to options by
position in an explanation, because `merge.py` shuffles them.

```bash
cd tools/authoring && python3 merge.py batch_name && cd ../.. && python3 tools/question_bank.py build
```

## Adding questions

**From the app (admins):** Admin → Questions → Import. Pick a `.json` or `.csv` file; the app validates
it, then the app performs a dry run that reports invalid rows and duplicates (in the bank and in
the file) before anything is saved. Export downloads the filtered bank as CSV or JSON.

**In the repository:** edit `content/questions/<subject>.json`, then

```bash
python3 tools/question_bank.py validate
python3 tools/question_bank.py build     # regenerates assets/bank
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

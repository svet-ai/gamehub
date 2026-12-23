# Changelog

The newest version is at the top. Every section is `## [MAJOR.MINOR.PATCH] (build N) - date` and
must match the `version:` line of `pubspec.yaml` (checked by `tools/version.py check` in CI).
Notes may be written per language with `[kk]`, `[ru]` and `[en]` lines; the in-app updater shows
the section in the user's language.

## [1.3.0] (build 4) - 2026-12-23

[kk]
- Онлайн нұсқа: сайт пен Android қосымшасы бір аккаунтпен және бір MySQL базасымен жұмыс істейді. Нәтижелер, прогресс, бетбелгілер, қателер дәптері, жазбалар мен хабарландырулар барлық құрылғыда бірдей.
- Интернет жоқта қосымша ашыла береді, өзгерістер кейін автоматты түрде жіберіледі.
- Әкімші панелі ортақ базамен жұмыс істейді; офлайн нұсқадағы аккаунттар мен нәтижелерді жүктеу батырмасы.
- Сұрақ банкінің мақсаты: әр пәнге 2000 сұрақ.
[ru]
- Онлайн-версия: сайт и приложение для Android работают с одним аккаунтом и одной базой MySQL. Результаты, прогресс, закладки, тетрадь ошибок, заметки и уведомления одинаковы на всех устройствах.
- Без интернета приложение открывается, изменения отправляются автоматически позже.
- Панель администратора работает с общей базой; кнопка загрузки аккаунтов и результатов из офлайн-версии.
- Цель банка вопросов: 2000 вопросов на предмет.
[en]
- Online version: the website and the Android app share one account and one MySQL database. Results, progress, bookmarks, the mistakes notebook, notes and notifications are the same on every device.
- Without internet the app still opens; changes are uploaded automatically later.
- The admin panel works on the shared database; a button uploads accounts and results from the offline version.
- Question bank target: 2,000 questions per subject.

## [1.2.0] (build 3) - 2026-12-23

[kk]
- Калькулятор: +, −, ×, ÷, пайыз, жақшалар, ондық бөлшектер, түбір, есептеу тарихы; нөлге бөлу мен қате өрнектер қауіпсіз өңделеді.
- Интерактивті периодтық кесте: 118 элемент, санаттар бойынша түстер, атауы/таңбасы/нөмірі бойынша іздеу, сүзгілер және әр элемент туралы толық ақпарат (қазақша, орысша, ағылшынша).
[ru]
- Калькулятор: +, −, ×, ÷, проценты, скобки, десятичные дроби, корень, история вычислений; деление на ноль и неверные выражения обрабатываются безопасно.
- Интерактивная периодическая таблица: 118 элементов, цвета по категориям, поиск по названию/символу/номеру, фильтры и подробная карточка элемента (на казахском, русском и английском).
[en]
- Calculator: +, −, ×, ÷, percent, brackets, decimals, square root and calculation history; division by zero and invalid expressions are handled safely.
- Interactive periodic table: all 118 elements, category colours, search by name/symbol/number, filters and a detailed element card (in Kazakh, Russian and English).

## [1.1.0] (build 2) - 2026-12-11

[kk]
- Кіру бетінде «Аккаунт сұрау»: әкімші сұранысты мақұлдағанда оқушы аккаунты автоматты түрде құрылады.
- Әкімші: сұраныстар, ҰБТ деңгейі мен мақсатты балл, аккаунттар мен оқу деректерін импорт/экспорттау.
- 21 офлайн құрал: ой карталары, жауап парағы, кері санақ, кітапхана, жылдам жауап, оқу трекері, бейімделгіш қиындық, қадамдық шешім, балл болжамы, бетбелгілер, 50/50, күнтізбе, пәндерді салыстыру, тест құрастырғыш, есептер, қателер дәптері, флэш-карталар, формулалар, күнделікті тапсырма, жазбалар, арена.
- Параметрлерде «Қосымша туралы»: нұсқа және құрастыру нөмірі.
[ru]
- На экране входа «Запросить аккаунт»: после одобрения администратором аккаунт ученика создаётся автоматически.
- Администратор: заявки, уровень ЕНТ и целевой балл, импорт и экспорт аккаунтов и данных обучения.
- 21 офлайн-инструмент: ментальные карты, бланк ответов, обратный отсчёт, библиотека, скоростной режим, трекер учёбы, адаптивная сложность, пошаговые решения, прогноз балла, закладки, 50/50, календарь, сравнение предметов, конструктор теста, отчёты, тетрадь ошибок, карточки, формулы, задание дня, заметки, арена.
- В настройках раздел «О приложении»: версия и номер сборки.
[en]
- "Request an account" on the sign-in screen: when an administrator approves, the student account is created automatically.
- Admin: requests, UNT level and target score, import and export of accounts and learning data.
- 21 offline tools: mind maps, answer sheet, countdown, e-library, speed mode, study tracker, adaptive difficulty, step-by-step solutions, predicted score, bookmarks, 50/50, calendar, subject comparison, custom test builder, reports, mistakes notebook, flashcards, formulas, daily challenge, notes, exam arena.
- Settings → About shows the version and build number.

## [1.0.0] (build 1) - 2026-12-10

[en]
- First version: UNT practice tests and simulation, lessons, statistics, leaderboard, offline accounts managed by an administrator, 7-day question rotation and Android in-app updates.

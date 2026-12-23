// Strings for account requests, admin backup/UNT levels, the offline study tools and the About
// section, in Kazakh, Russian and English. Merged into [strings] in strings.dart.

const Map<String, Map<String, String>> featureStrings = {
  // ---------------- generic ----------------
  'done': {'kk': 'Дайын', 'ru': 'Готово', 'en': 'Done'},
  'check': {'kk': 'Тексеру', 'ru': 'Проверить', 'en': 'Check'},
  'reason': {'kk': 'Себебі', 'ru': 'Причина', 'en': 'Reason'},
  'copy': {'kk': 'Көшіру', 'ru': 'Копировать', 'en': 'Copy'},
  'copied': {'kk': 'Көшірілді', 'ru': 'Скопировано', 'en': 'Copied'},
  'favorites': {'kk': 'Таңдаулылар', 'ru': 'Избранное', 'en': 'Favourites'},
  'expand_all': {'kk': 'Барлығын ашу', 'ru': 'Раскрыть всё', 'en': 'Expand all'},
  'collapse_all': {'kk': 'Барлығын жабу', 'ru': 'Свернуть всё', 'en': 'Collapse all'},
  'days': {'kk': 'күн', 'ru': 'дн.', 'en': 'days'},
  'hours': {'kk': 'сағат', 'ru': 'ч', 'en': 'hours'},
  'minutes': {'kk': 'минут', 'ru': 'мин', 'en': 'minutes'},
  'n_minutes': {'kk': '{n} мин', 'ru': '{n} мин', 'en': '{n} min'},
  'no_limit': {'kk': 'Шектеусіз', 'ru': 'Без лимита', 'en': 'No limit'},
  'play_again': {'kk': 'Қайта ойнау', 'ru': 'Ещё раз', 'en': 'Play again'},
  'answer': {'kk': 'Жауап', 'ru': 'Ответ', 'en': 'Answer'},

  // ---------------- account requests ----------------
  'request_account': {'kk': 'Аккаунт сұрау', 'ru': 'Запросить аккаунт', 'en': 'Request an account'},
  'request_hint': {
    'kk': 'Деректеріңізді толтырыңыз. Сұраныс осы құрылғыда сақталады, әкімші мақұлдағаннан кейін осы логин мен құпиясөзбен кіре аласыз.',
    'ru': 'Заполните данные. Заявка сохраняется на этом устройстве; после одобрения администратором вы войдёте с этим логином и паролем.',
    'en': 'Fill in your details. The request is saved on this device; after an administrator approves it, you sign in with this username and password.',
  },
  'request_contact': {
    'kk': 'Байланыс (телефон, Telegram)',
    'ru': 'Контакт (телефон, Telegram)',
    'en': 'Contact (phone, Telegram)',
  },
  'request_message': {
    'kk': 'Әкімшіге хабарлама',
    'ru': 'Сообщение администратору',
    'en': 'Message to the administrator',
  },
  'request_submit': {'kk': 'Сұраныс жіберу', 'ru': 'Отправить заявку', 'en': 'Send request'},
  'request_sent': {'kk': 'Сұраныс жіберілді', 'ru': 'Заявка отправлена', 'en': 'Request sent'},
  'request_sent_hint': {
    'kk': '«{u}» сұранысы әкімшінің шешімін күтуде. Күйін осы бетте тексере аласыз.',
    'ru': 'Заявка «{u}» ждёт решения администратора. Статус можно проверить на этой странице.',
    'en': 'The request for "{u}" is waiting for an administrator. You can check its status on this page.',
  },
  'back_to_login': {'kk': 'Кіру бетіне оралу', 'ru': 'Вернуться ко входу', 'en': 'Back to sign in'},
  'request_check_status': {
    'kk': 'Сұраныс күйін тексеру',
    'ru': 'Проверить статус заявки',
    'en': 'Check request status',
  },
  'request_none': {
    'kk': 'Бұл логинмен сұраныс табылмады.',
    'ru': 'Заявка с таким логином не найдена.',
    'en': 'No request found for this username.',
  },
  'request_status_pending': {'kk': 'Күтуде', 'ru': 'Ожидает', 'en': 'Pending'},
  'request_status_approved': {'kk': 'Мақұлданды', 'ru': 'Одобрена', 'en': 'Approved'},
  'request_status_rejected': {'kk': 'Қабылданбады', 'ru': 'Отклонена', 'en': 'Rejected'},
  'request_approve': {'kk': 'Мақұлдау', 'ru': 'Одобрить', 'en': 'Approve'},
  'request_reject': {'kk': 'Қабылдамау', 'ru': 'Отклонить', 'en': 'Reject'},
  'request_approve_confirm': {
    'kk': '«{u}» үшін оқушы аккаунты құрылады.',
    'ru': 'Будет создан аккаунт ученика «{u}».',
    'en': 'A student account "{u}" will be created.',
  },
  'request_approved_done': {'kk': 'Аккаунт құрылды', 'ru': 'Аккаунт создан', 'en': 'Account created'},
  'request_rejected_done': {'kk': 'Сұраныс қабылданбады', 'ru': 'Заявка отклонена', 'en': 'Request rejected'},
  'admin_requests': {'kk': 'Сұраныстар', 'ru': 'Заявки', 'en': 'Requests'},
  'requests_empty': {'kk': 'Сұраныстар жоқ', 'ru': 'Заявок нет', 'en': 'No requests'},
  'requests_device_note': {
    'kk': 'Мұнда осы құрылғыдан жіберілген сұраныстар ғана көрінеді.',
    'ru': 'Здесь видны только заявки, отправленные с этого устройства.',
    'en': 'Only requests sent from this device are shown here.',
  },
  'err_REQUEST_EXISTS': {
    'kk': 'Бұл логинмен сұраныс әкімшінің шешімін күтуде.',
    'ru': 'Заявка с этим логином уже ждёт решения администратора.',
    'en': 'A request for this username is already waiting for an administrator.',
  },
  'err_TOO_MANY_REQUESTS': {
    'kk': 'Күтудегі сұраныстар тым көп. Кейінірек қайталаңыз.',
    'ru': 'Слишком много ожидающих заявок. Попробуйте позже.',
    'en': 'Too many requests are waiting. Try again later.',
  },
  'err_REQUEST_DECIDED': {
    'kk': 'Бұл сұраныс бойынша шешім қабылданған.',
    'ru': 'По этой заявке уже принято решение.',
    'en': 'This request has already been decided.',
  },
  'err_REQUEST_NOT_FOUND': {'kk': 'Сұраныс табылмады.', 'ru': 'Заявка не найдена.', 'en': 'Request not found.'},
  'audit_request_submitted': {'kk': 'Аккаунт сұранысы', 'ru': 'Заявка на аккаунт', 'en': 'Account request'},
  'audit_request_approved': {'kk': 'Сұраныс мақұлданды', 'ru': 'Заявка одобрена', 'en': 'Request approved'},
  'audit_request_rejected': {'kk': 'Сұраныс қабылданбады', 'ru': 'Заявка отклонена', 'en': 'Request rejected'},

  // ---------------- UNT level, backup ----------------
  'unt_level': {'kk': 'ҰБТ деңгейі', 'ru': 'Уровень ЕНТ', 'en': 'UNT level'},
  'unt_level_none': {'kk': 'Белгіленбеген', 'ru': 'Не задан', 'en': 'Not set'},
  'unt_level_beginner': {'kk': 'Бастапқы', 'ru': 'Начальный', 'en': 'Beginner'},
  'unt_level_intermediate': {'kk': 'Орта', 'ru': 'Средний', 'en': 'Intermediate'},
  'unt_level_advanced': {'kk': 'Жоғары', 'ru': 'Продвинутый', 'en': 'Advanced'},
  'target_score': {'kk': 'Мақсатты балл', 'ru': 'Целевой балл', 'en': 'Target score'},
  'target_score_is': {'kk': 'Мақсат: {n} балл', 'ru': 'Цель: {n} баллов', 'en': 'Target: {n} points'},
  'audit_unt_level_changed': {'kk': 'ҰБТ деңгейі өзгерді', 'ru': 'Изменён уровень ЕНТ', 'en': 'UNT level changed'},
  'audit_data_exported': {'kk': 'Деректер экспорты', 'ru': 'Экспорт данных', 'en': 'Data exported'},
  'audit_data_imported': {'kk': 'Деректер импорты', 'ru': 'Импорт данных', 'en': 'Data imported'},
  'export_learning': {'kk': 'Оқу деректерін экспорттау', 'ru': 'Экспорт данных обучения', 'en': 'Export learning data'},
  'admin_backup': {'kk': 'Импорт / экспорт', 'ru': 'Импорт / экспорт', 'en': 'Import / export'},
  'backup_export_title': {
    'kk': 'Аккаунттар мен оқу деректерін экспорттау',
    'ru': 'Экспорт аккаунтов и данных обучения',
    'en': 'Export accounts and learning data',
  },
  'backup_export_hint': {
    'kk': 'JSON файлы: аккаунттар, нәтижелер, бетбелгілер, қателер, сұрақ тарихы, жазбалар.',
    'ru': 'Файл JSON: аккаунты, результаты, закладки, ошибки, история вопросов, заметки.',
    'en': 'A JSON file: accounts, results, bookmarks, mistakes, question history, notes.',
  },
  'backup_include_learning': {
    'kk': 'Оқу деректерін қосу',
    'ru': 'Включить данные обучения',
    'en': 'Include learning data',
  },
  'backup_exported': {
    'kk': '{n} аккаунт экспортталды',
    'ru': 'Экспортировано аккаунтов: {n}',
    'en': '{n} accounts exported',
  },
  'backup_import_title': {'kk': 'Файлдан импорттау', 'ru': 'Импорт из файла', 'en': 'Import from a file'},
  'backup_import_hint': {
    'kk': 'Жаңа аккаунттар қосылады; бар аккаунттың оқу деректері біріктіріледі. Ештеңе өшірілмейді.',
    'ru': 'Новые аккаунты добавляются, данные обучения существующих объединяются. Ничего не удаляется.',
    'en': 'New accounts are added and learning data of existing ones is merged. Nothing is deleted.',
  },
  'backup_import_confirm': {'kk': 'Файлды импорттау керек пе?', 'ru': 'Импортировать файл?', 'en': 'Import this file?'},
  'backup_import_report': {
    'kk': 'Қосылды: {added}, біріктірілді: {merged}, өткізілді: {skipped}',
    'ru': 'Добавлено: {added}, объединено: {merged}, пропущено: {skipped}',
    'en': 'Added: {added}, merged: {merged}, skipped: {skipped}',
  },
  'backup_security_note': {
    'kk': 'Құпиясөздер файлда тек хеш түрінде болады, бірақ файлды құпия сақтаңыз.',
    'ru': 'Пароли в файле хранятся только как хеши, но храните файл в надёжном месте.',
    'en': 'Passwords are stored in the file only as hashes, but keep the file private.',
  },
  'err_BACKUP_FORMAT': {
    'kk': 'Файл ELANPLAIR-UP көшірмесі емес.',
    'ru': 'Файл не является копией ELANPLAIR-UP.',
    'en': 'This file is not an ELANPLAIR-UP backup.',
  },

  // ---------------- activity log ----------------
  'event_test_practice': {'kk': 'Жаттығу тесті', 'ru': 'Тренировочный тест', 'en': 'Practice test'},
  'event_test_simulation': {'kk': 'ҰБТ симуляциясы', 'ru': 'Симуляция ЕНТ', 'en': 'UNT simulation'},
  'event_test_mistakes': {'kk': 'Қателермен жұмыс', 'ru': 'Работа над ошибками', 'en': 'Mistake practice'},
  'event_test_speed': {'kk': 'Жылдам жауап', 'ru': 'Скоростной режим', 'en': 'Speed mode'},
  'event_test_daily': {'kk': 'Күнделікті тапсырма', 'ru': 'Задание дня', 'en': 'Daily challenge'},
  'event_test_custom': {'kk': 'Жеке тест', 'ru': 'Свой тест', 'en': 'Custom test'},
  'event_test_sheet': {'kk': 'Жауап парағы', 'ru': 'Бланк ответов', 'en': 'Answer sheet'},
  'event_test_arena': {'kk': 'Арена', 'ru': 'Арена', 'en': 'Arena'},
  'mode_speed': {'kk': 'Жылдам жауап', 'ru': 'Скоростной режим', 'en': 'Speed mode'},
  'mode_daily': {'kk': 'Күнделікті тапсырма', 'ru': 'Задание дня', 'en': 'Daily challenge'},
  'mode_custom': {'kk': 'Жеке тест', 'ru': 'Свой тест', 'en': 'Custom test'},
  'mode_sheet': {'kk': 'Жауап парағы', 'ru': 'Бланк ответов', 'en': 'Answer sheet'},
  'mode_arena': {'kk': 'Арена', 'ru': 'Арена', 'en': 'Arena'},

  // ---------------- study tools hub ----------------
  'study_tools': {'kk': 'Оқу құралдары', 'ru': 'Учебные инструменты', 'en': 'Study tools'},
  'daily_challenge': {'kk': 'Күнделікті тапсырма', 'ru': 'Задание дня', 'en': 'Daily challenge'},
  'mind_maps': {'kk': 'Ой карталары', 'ru': 'Ментальные карты', 'en': 'Mind maps'},
  'answer_sheet': {'kk': 'ҰБТ жауап парағы', 'ru': 'Бланк ответов ЕНТ', 'en': 'UNT answer sheet'},
  'e_library': {'kk': 'Офлайн кітапхана', 'ru': 'Офлайн-библиотека', 'en': 'Offline e-library'},
  'speed_mode': {'kk': 'Жылдам жауап', 'ru': 'Скоростной режим', 'en': 'Speed answer'},
  'study_tracker': {'kk': 'Оқу трекері', 'ru': 'Трекер учёбы', 'en': 'Study tracker'},
  'adaptive_practice': {'kk': 'Бейімделгіш қиындық', 'ru': 'Адаптивная сложность', 'en': 'Adaptive difficulty'},
  'predicted_score': {'kk': 'Болжамды ҰБТ балы', 'ru': 'Прогноз балла ЕНТ', 'en': 'Predicted UNT score'},
  'fifty_fifty_mode': {'kk': '50/50 режимі', 'ru': 'Режим 50/50', 'en': '50/50 mode'},
  'study_calendar': {'kk': 'Оқу күнтізбесі', 'ru': 'Календарь учёбы', 'en': 'Study calendar'},
  'subject_compare': {'kk': 'Пәндерді салыстыру', 'ru': 'Сравнение предметов', 'en': 'Subject comparison'},
  'custom_test': {'kk': 'Тест құрастырғыш', 'ru': 'Конструктор теста', 'en': 'Custom test builder'},
  'reports': {'kk': 'Апталық және айлық есеп', 'ru': 'Отчёты за неделю и месяц', 'en': 'Weekly & monthly reports'},
  'flashcards': {'kk': 'Флэш-карталар', 'ru': 'Карточки', 'en': 'Flashcards'},
  'formulas': {'kk': 'Формулалар жинағы', 'ru': 'Сборник формул', 'en': 'Formula collection'},
  'notes': {'kk': 'Жеке жазбалар', 'ru': 'Личные заметки', 'en': 'Personal notes'},
  'exam_arena': {'kk': 'Емтихан аренасы', 'ru': 'Экзаменационная арена', 'en': 'Exam arena'},

  // ---------------- countdown ----------------
  'countdown_set': {
    'kk': 'ҰБТ күнін белгілеңіз — кері санақ басталады',
    'ru': 'Укажите дату ЕНТ — начнётся обратный отсчёт',
    'en': 'Set your UNT date to start the countdown',
  },
  'countdown_title': {'kk': 'ҰБТ-ға дейін ({d})', 'ru': 'До ЕНТ ({d})', 'en': 'Until the UNT ({d})'},
  'countdown_today': {
    'kk': 'ҰБТ күні келді. Сәттілік!',
    'ru': 'День ЕНТ настал. Удачи!',
    'en': 'UNT day is here. Good luck!',
  },

  // ---------------- adaptive, 50/50, steps ----------------
  'adaptive_hint': {
    'kk': 'Қиындық соңғы нәтижелеріңізге қарай таңдалады.',
    'ru': 'Сложность подбирается по вашим последним результатам.',
    'en': 'Difficulty is chosen from your recent results.',
  },
  'adaptive_level': {'kk': 'Келесі деңгей: {d}', 'ru': 'Следующий уровень: {d}', 'en': 'Next level: {d}'},
  'fifty_fifty_hint': {
    'kk': 'Тестте 3 рет екі қате жауапты алып тастауға болады.',
    'ru': 'Три раза за тест можно убрать два неверных ответа.',
    'en': 'Three times per test you can remove two wrong answers.',
  },
  'step_by_step': {'kk': 'Қадамдық шешім', 'ru': 'Пошаговое решение', 'en': 'Step-by-step solution'},
  'next_step': {
    'kk': 'Келесі қадам ({n}/{total})',
    'ru': 'Следующий шаг ({n}/{total})',
    'en': 'Next step ({n}/{total})',
  },
  'note': {'kk': 'Жазба', 'ru': 'Заметка', 'en': 'Note'},

  // ---------------- daily challenge ----------------
  'daily_hint': {
    'kk': 'Күн сайын 10 аралас сұрақ. Бір күнге бір әрекет. Қатарынан күндер санын жинаңыз!',
    'ru': 'Каждый день 10 смешанных вопросов, одна попытка в день. Собирайте серию дней подряд!',
    'en': 'Ten mixed questions every day, one attempt per day. Build your streak!',
  },
  'daily_done': {'kk': 'Бүгінгі тапсырма орындалды', 'ru': 'Задание дня выполнено', 'en': "Today's challenge is done"},
  'daily_come_back': {
    'kk': 'Ертең жаңа тапсырма болады.',
    'ru': 'Завтра будет новое задание.',
    'en': 'A new challenge arrives tomorrow.',
  },
  'streak_days': {'kk': 'Қатарынан {n} күн', 'ru': 'Серия: {n} дн.', 'en': '{n}-day streak'},

  // ---------------- speed mode ----------------
  'speed_hint': {
    'kk': '60 секундта мүмкіндігінше көп сұраққа жауап беріңіз. Қате жауап 3 секунд алады.',
    'ru': 'Ответьте на как можно больше вопросов за 60 секунд. Ошибка отнимает 3 секунды.',
    'en': 'Answer as many questions as you can in 60 seconds. A wrong answer costs 3 seconds.',
  },
  'speed_result': {'kk': 'Дұрыс жауаптар', 'ru': 'Верных ответов', 'en': 'Correct answers'},
  'speed_answered': {'kk': 'Барлығы жауап: {n}', 'ru': 'Всего ответов: {n}', 'en': 'Answered: {n}'},
  'speed_best': {'kk': 'Рекорд: {n}', 'ru': 'Рекорд: {n}', 'en': 'Record: {n}'},
  'new_record': {'kk': 'Жаңа рекорд!', 'ru': 'Новый рекорд!', 'en': 'New record!'},

  // ---------------- answer sheet ----------------
  'answer_sheet_hint': {
    'kk': 'Сұрақтарды «Кітапша» бетінен оқып, жауаптарды нақты ҰБТ-дағыдай жауап парағында белгілеңіз.',
    'ru': 'Читайте вопросы во вкладке «Буклет» и отмечайте ответы на бланке, как на настоящем ЕНТ.',
    'en': 'Read the questions in the Booklet tab and fill in the bubbles on the answer sheet, as in the real UNT.',
  },
  'booklet': {'kk': 'Кітапша', 'ru': 'Буклет', 'en': 'Booklet'},

  // ---------------- tracker ----------------
  'session_start_btn': {'kk': 'Оқуды бастау', 'ru': 'Начать занятие', 'en': 'Start studying'},
  'session_stop_btn': {'kk': 'Тоқтату және сақтау', 'ru': 'Остановить и сохранить', 'en': 'Stop and save'},
  'session_saved': {'kk': 'Сабақ уақыты сақталды', 'ru': 'Время занятия сохранено', 'en': 'Study session saved'},
  'daily_goal': {'kk': 'Күнделікті мақсат', 'ru': 'Цель на день', 'en': 'Daily goal'},
  'daily_goal_progress': {'kk': 'Бүгін: {m} / {g} мин', 'ru': 'Сегодня: {m} / {g} мин', 'en': 'Today: {m} / {g} min'},
  'goal_streak': {
    'kk': 'Мақсат орындалған күндер қатары: {n}',
    'ru': 'Дней подряд с выполненной целью: {n}',
    'en': 'Goal streak: {n} days',
  },
  'minutes_per_day': {'kk': 'Күніне минут (14 күн)', 'ru': 'Минут в день (14 дней)', 'en': 'Minutes per day (14 days)'},

  // ---------------- calendar ----------------
  'plan_add': {'kk': 'Жоспар қосу', 'ru': 'Добавить план', 'en': 'Add plan'},
  'plan_title': {'kk': 'Не оқимын?', 'ru': 'Что изучить?', 'en': 'What to study?'},
  'plans_empty': {
    'kk': 'Бұл күнге жоспар жоқ. + батырмасымен қосыңыз.',
    'ru': 'На этот день планов нет. Добавьте кнопкой +.',
    'en': 'No plans for this day. Add one with +.',
  },
  'legend_plan': {'kk': 'жоспар', 'ru': 'план', 'en': 'plan'},
  'legend_tests': {'kk': 'тест тапсырылды', 'ru': 'были тесты', 'en': 'tests done'},
  'legend_exam': {'kk': 'ҰБТ күні', 'ru': 'день ЕНТ', 'en': 'UNT day'},
  'month_1': {'kk': 'Қаңтар', 'ru': 'Январь', 'en': 'January'},
  'month_2': {'kk': 'Ақпан', 'ru': 'Февраль', 'en': 'February'},
  'month_3': {'kk': 'Наурыз', 'ru': 'Март', 'en': 'March'},
  'month_4': {'kk': 'Сәуір', 'ru': 'Апрель', 'en': 'April'},
  'month_5': {'kk': 'Мамыр', 'ru': 'Май', 'en': 'May'},
  'month_6': {'kk': 'Маусым', 'ru': 'Июнь', 'en': 'June'},
  'month_7': {'kk': 'Шілде', 'ru': 'Июль', 'en': 'July'},
  'month_8': {'kk': 'Тамыз', 'ru': 'Август', 'en': 'August'},
  'month_9': {'kk': 'Қыркүйек', 'ru': 'Сентябрь', 'en': 'September'},
  'month_10': {'kk': 'Қазан', 'ru': 'Октябрь', 'en': 'October'},
  'month_11': {'kk': 'Қараша', 'ru': 'Ноябрь', 'en': 'November'},
  'month_12': {'kk': 'Желтоқсан', 'ru': 'Декабрь', 'en': 'December'},
  'weekday_1': {'kk': 'Дс', 'ru': 'Пн', 'en': 'Mo'},
  'weekday_2': {'kk': 'Сс', 'ru': 'Вт', 'en': 'Tu'},
  'weekday_3': {'kk': 'Ср', 'ru': 'Ср', 'en': 'We'},
  'weekday_4': {'kk': 'Бс', 'ru': 'Чт', 'en': 'Th'},
  'weekday_5': {'kk': 'Жм', 'ru': 'Пт', 'en': 'Fr'},
  'weekday_6': {'kk': 'Сн', 'ru': 'Сб', 'en': 'Sa'},
  'weekday_7': {'kk': 'Жс', 'ru': 'Вс', 'en': 'Su'},

  // ---------------- comparison, prediction, reports ----------------
  'compare_pick': {
    'kk': 'Салыстыру үшін екі пәнді таңдаңыз',
    'ru': 'Выберите два предмета для сравнения',
    'en': 'Choose two subjects to compare',
  },
  'compare_need_data': {
    'kk': 'Бір пән бойынша әлі жауап жоқ. Салыстыру үшін екі пәннен де тест тапсырыңыз.',
    'ru': 'По одному из предметов ещё нет ответов. Пройдите тесты по обоим.',
    'en': 'One subject has no answers yet. Take tests in both to compare.',
  },
  'avg_time_question': {
    'kk': 'Бір сұраққа орташа уақыт',
    'ru': 'Среднее время на вопрос',
    'en': 'Average time per question',
  },
  'predicted_points': {'kk': 'Болжамды балл', 'ru': 'Прогноз баллов', 'en': 'Predicted points'},
  'predicted_range': {
    'kk': 'Ықтимал аралық: {lo}–{hi}',
    'ru': 'Вероятный диапазон: {lo}–{hi}',
    'en': 'Likely range: {lo}–{hi}',
  },
  'predicted_low_data': {
    'kk': 'Деректер аз — болжам дәл емес. Көбірек тест тапсырыңыз.',
    'ru': 'Мало данных — прогноз неточный. Пройдите больше тестов.',
    'en': 'Not much data yet, so the prediction is rough. Take more tests.',
  },
  'predicted_note': {
    'kk': 'Болжам осы құрылғыдағы нәтижелеріңізден есептеледі. * — бұл пән бойынша жауап жоқ, жалпы дәлдік алынды.',
    'ru':
        'Прогноз считается по вашим результатам на этом устройстве. * — по предмету нет ответов, взята общая точность.',
    'en': 'Calculated from your results on this device. * means no answers yet in that subject, so overall accuracy is used.',
  },
  'report_weekly': {'kk': 'Апта', 'ru': 'Неделя', 'en': 'Week'},
  'report_monthly': {'kk': 'Ай', 'ru': 'Месяц', 'en': 'Month'},
  'active_days': {'kk': 'Белсенді күндер', 'ru': 'Активных дней', 'en': 'Active days'},
  'answers_per_day': {'kk': 'Күніне жауаптар', 'ru': 'Ответов в день', 'en': 'Answers per day'},
  'strongest_subject': {'kk': 'Ең күшті пән', 'ru': 'Сильнейший предмет', 'en': 'Strongest subject'},
  'weakest_subject': {'kk': 'Ең әлсіз пән', 'ru': 'Слабейший предмет', 'en': 'Weakest subject'},
  'report_focus': {
    'kk': 'Келесі кезеңде «{s}» пәніне көбірек көңіл бөліңіз.',
    'ru': 'В следующем периоде уделите больше внимания предмету «{s}».',
    'en': 'Next period, focus more on {s}.',
  },

  // ---------------- custom test ----------------
  'custom_subjects': {
    'kk': 'Пәндер және сұрақ саны',
    'ru': 'Предметы и число вопросов',
    'en': 'Subjects and question counts',
  },
  'question_type': {'kk': 'Сұрақ түрі', 'ru': 'Тип вопросов', 'en': 'Question type'},
  'time_limit': {'kk': 'Уақыт шегі', 'ru': 'Ограничение времени', 'en': 'Time limit'},
  'instant_feedback': {
    'kk': 'Жауапты бірден көрсету',
    'ru': 'Сразу показывать ответ',
    'en': 'Show answers immediately',
  },
  'custom_fewer': {
    'kk': 'Кейбір пәндерде сүзгіге сай сұрақ аз, бар сұрақтар алынды.',
    'ru': 'По некоторым предметам подходящих вопросов меньше, взяты все доступные.',
    'en': 'Some subjects have fewer matching questions; all available ones were used.',
  },
  'templates': {'kk': 'Сақталған үлгілер', 'ru': 'Сохранённые шаблоны', 'en': 'Saved templates'},
  'template_save': {'kk': 'Үлгі ретінде сақтау', 'ru': 'Сохранить как шаблон', 'en': 'Save as template'},
  'template_name': {'kk': 'Үлгі атауы', 'ru': 'Название шаблона', 'en': 'Template name'},

  // ---------------- flashcards ----------------
  'flashcards_hint': {
    'kk':
        'Карталар сұрақ банкінен жасалады, өзіңіз де қоса аласыз. Білгеніңіз 1, 2, 4, 8, 16 күннен кейін қайталанады.',
    'ru':
        'Карточки создаются из банка вопросов, можно добавлять свои. Выученные повторяются через 1, 2, 4, 8, 16 дней.',
    'en':
        'Cards come from the question bank and you can add your own. Known cards return after 1, 2, 4, 8 and 16 days.',
  },
  'card_new': {'kk': 'Жаңа карта', 'ru': 'Новая карточка', 'en': 'New card'},
  'card_new_short': {'kk': 'жаңа', 'ru': 'новые', 'en': 'new'},
  'card_front': {'kk': 'Сұрақ (алдыңғы жағы)', 'ru': 'Вопрос (лицевая сторона)', 'en': 'Question (front)'},
  'card_back': {'kk': 'Жауап (артқы жағы)', 'ru': 'Ответ (оборот)', 'en': 'Answer (back)'},
  'box_n': {'kk': '{n}-қорап', 'ru': 'ящик {n}', 'en': 'box {n}'},
  'cards_due': {'kk': 'Бүгін қайталау: {n}', 'ru': 'К повторению сегодня: {n}', 'en': 'Due today: {n}'},
  'cards_review': {'kk': 'Қайталауды бастау', 'ru': 'Начать повторение', 'en': 'Start review'},
  'cards_mine': {'kk': 'Менің карталарым', 'ru': 'Мои карточки', 'en': 'My cards'},
  'card_show_answer': {'kk': 'Жауапты көрсету', 'ru': 'Показать ответ', 'en': 'Show answer'},
  'card_again': {'kk': 'Білмеймін', 'ru': 'Не знаю', 'en': "Don't know"},
  'card_known': {'kk': 'Білемін', 'ru': 'Знаю', 'en': 'Know it'},
  'cards_done': {
    'kk': 'Қайталау аяқталды: {k} / {n} білесіз',
    'ru': 'Повторение окончено: знаете {k} из {n}',
    'en': 'Review finished: you knew {k} of {n}',
  },

  // ---------------- library, formulas, mind maps ----------------
  'library_read': {'kk': 'Оқылды: {n} / {total}', 'ru': 'Прочитано: {n} из {total}', 'en': 'Read: {n} of {total}'},
  'mind_maps_hint': {
    'kk': 'Әр пәннің картасы: тақырыптар, сабақтар және негізгі фактілер. Кез келген жерге өз түйініңізді қосыңыз.',
    'ru': 'Карта каждого предмета: темы, уроки и ключевые факты. Добавляйте свои узлы в любое место.',
    'en': 'Each subject as a map of topics, lessons and key facts. Add your own nodes anywhere.',
  },
  'mind_map_topics': {'kk': '{n} тақырып', 'ru': 'Тем: {n}', 'en': '{n} topics'},
  'mind_add_node': {'kk': 'Түйін қосу', 'ru': 'Добавить узел', 'en': 'Add node'},
  'mind_node_text': {'kk': 'Мәтін', 'ru': 'Текст', 'en': 'Text'},
  'mind_map_legend': {
    'kk': 'Сары түйіндер — сіздің жазбаларыңыз. Түйінді басып тұрып та қосуға болады.',
    'ru': 'Жёлтые узлы — ваши записи. Узел можно добавить и долгим нажатием.',
    'en': 'Yellow nodes are your own. You can also long-press a node to add one.',
  },

  // ---------------- notes & mistakes ----------------
  'note_new': {'kk': 'Жаңа жазба', 'ru': 'Новая заметка', 'en': 'New note'},
  'note_edit': {'kk': 'Жазбаны өңдеу', 'ru': 'Редактировать заметку', 'en': 'Edit note'},
  'note_title': {'kk': 'Тақырыбы', 'ru': 'Заголовок', 'en': 'Title'},
  'note_body': {'kk': 'Мәтін', 'ru': 'Текст', 'en': 'Text'},
  'note_untitled': {'kk': 'Атаусыз', 'ru': 'Без названия', 'en': 'Untitled'},
  'note_no_subject': {'kk': 'Пәнсіз', 'ru': 'Без предмета', 'en': 'No subject'},
  'note_delete_confirm': {'kk': 'Жазбаны жою керек пе?', 'ru': 'Удалить заметку?', 'en': 'Delete this note?'},
  'notes_empty': {'kk': 'Әзірге жазба жоқ', 'ru': 'Заметок пока нет', 'en': 'No notes yet'},
  'mistake_note': {'kk': 'Қате туралы жазба', 'ru': 'Заметка к ошибке', 'en': 'Note on this mistake'},
  'mistake_note_hint': {
    'kk': 'Неге қателестім, нені есте сақтау керек?',
    'ru': 'Почему ошибся, что запомнить?',
    'en': 'Why was it wrong, what to remember?',
  },
  'bookmark_remove': {'kk': 'Бетбелгіден алу', 'ru': 'Убрать из закладок', 'en': 'Remove bookmark'},

  // ---------------- arena ----------------
  'arena_hint': {
    'kk': 'Бір құрылғыда екі оқушы: бірдей сұрақтарға кезекпен жауап береді. Дұрыс жауап — 100 ұпай, жылдамдық үшін тағы 50-ге дейін.',
    'ru': 'Два ученика на одном устройстве отвечают на одни и те же вопросы по очереди. Верный ответ — 100 очков и до 50 за скорость.',
    'en': 'Two students on one device answer the same questions in turns. A correct answer scores 100 points plus up to 50 for speed.',
  },
  'arena_player': {'kk': '{n}-ойыншы', 'ru': 'Игрок {n}', 'en': 'Player {n}'},
  'arena_rounds': {'kk': 'Сұрақ саны', 'ru': 'Число вопросов', 'en': 'Number of questions'},
  'arena_fill': {
    'kk': 'Екі ойыншының атын енгізіп, пәнді таңдаңыз.',
    'ru': 'Введите имена обоих игроков и выберите предмет.',
    'en': 'Enter both player names and choose a subject.',
  },
  'arena_pass_to': {'kk': 'Телефонды {p} алсын', 'ru': 'Передайте телефон: {p}', 'en': 'Pass the phone to {p}'},
  'arena_other_look_away': {
    'kk': 'Екінші ойыншы экранға қарамасын.',
    'ru': 'Второй игрок не смотрит на экран.',
    'en': 'The other player looks away.',
  },
  'arena_ready': {'kk': 'Дайынмын', 'ru': 'Готов', 'en': 'Ready'},
  'arena_winner': {'kk': 'Жеңімпаз: {p}!', 'ru': 'Победитель: {p}!', 'en': '{p} wins!'},
  'arena_draw': {'kk': 'Тең ойын!', 'ru': 'Ничья!', 'en': "It's a draw!"},
  'arena_history': {'kk': 'Соңғы ойындар', 'ru': 'Последние матчи', 'en': 'Recent matches'},

  // ---------------- about / version ----------------
  'about_app': {'kk': 'Қосымша туралы', 'ru': 'О приложении', 'en': 'About'},
  'build_number': {'kk': 'Құрастыру нөмірі', 'ru': 'Номер сборки', 'en': 'Build number'},
  'app_id': {'kk': 'Қосымша идентификаторы', 'ru': 'Идентификатор приложения', 'en': 'Application ID'},
  'offline_mode_note': {
    'kk': 'Барлық деректер осы құрылғыда сақталады және интернетсіз жұмыс істейді.',
    'ru': 'Все данные хранятся на этом устройстве, приложение работает без интернета.',
    'en': 'All data is stored on this device and the app works without internet.',
  },

  // ---------------- calculator ----------------
  'calculator': {'kk': 'Калькулятор', 'ru': 'Калькулятор', 'en': 'Calculator'},
  'calc_history': {'kk': 'Есептеу тарихы', 'ru': 'История вычислений', 'en': 'History'},
  'calc_history_empty': {'kk': 'Тарих әзірге бос', 'ru': 'История пока пуста', 'en': 'No calculations yet'},
  'calc_err_div_zero': {'kk': 'Нөлге бөлуге болмайды', 'ru': 'Деление на ноль невозможно', 'en': 'Cannot divide by zero'},
  'calc_err_negative_root': {'kk': 'Теріс санның түбірі жоқ', 'ru': 'Нет корня из отрицательного числа', 'en': 'No square root of a negative number'},
  'calc_err_too_large': {'kk': 'Сан тым үлкен', 'ru': 'Слишком большое число', 'en': 'Number too large'},
  'calc_err_invalid': {'kk': 'Өрнек қате', 'ru': 'Неверное выражение', 'en': 'Invalid expression'},

  // ---------------- periodic table ----------------
  'periodic_table': {'kk': 'Периодтық кесте', 'ru': 'Периодическая таблица', 'en': 'Periodic table'},
  'element_search_hint': {'kk': 'Атауы, таңбасы немесе реттік нөмірі', 'ru': 'Название, символ или порядковый номер', 'en': 'Name, symbol or atomic number'},
  'elements_found': {'kk': 'Табылды: {n}', 'ru': 'Найдено: {n}', 'en': 'Found: {n}'},
  'element_names': {'kk': 'Атауы', 'ru': 'Название', 'en': 'Name'},
  'element_symbol': {'kk': 'Таңбасы', 'ru': 'Символ', 'en': 'Symbol'},
  'atomic_number': {'kk': 'Реттік нөмірі', 'ru': 'Порядковый номер', 'en': 'Atomic number'},
  'atomic_mass': {'kk': 'Атомдық массасы', 'ru': 'Атомная масса', 'en': 'Atomic mass'},
  'mass_number_note': {'kk': '(ең тұрақты изотоп)', 'ru': '(самый устойчивый изотоп)', 'en': '(most stable isotope)'},
  'element_group': {'kk': 'Тобы', 'ru': 'Группа', 'en': 'Group'},
  'element_period': {'kk': 'Периоды', 'ru': 'Период', 'en': 'Period'},
  'element_category': {'kk': 'Санаты', 'ru': 'Категория', 'en': 'Category'},
  'electron_config': {'kk': 'Электрондық конфигурациясы', 'ru': 'Электронная конфигурация', 'en': 'Electron configuration'},
  'predicted': {'kk': 'болжам', 'ru': 'прогноз', 'en': 'predicted'},
  'f_block': {'kk': 'f-блок (лантаноидтар/актиноидтар)', 'ru': 'f-блок (лантаноиды/актиноиды)', 'en': 'f-block (lanthanides/actinides)'},
  'element_uses': {'kk': 'Қолданылуы', 'ru': 'Применение', 'en': 'Common uses'},
  'element_about': {'kk': 'Қысқаша сипаттама', 'ru': 'Краткое описание', 'en': 'Description'},
  'cat_alkali': {'kk': 'Сілтілік металдар', 'ru': 'Щелочные металлы', 'en': 'Alkali metals'},
  'cat_alkaline_earth': {'kk': 'Сілтілік жер металдары', 'ru': 'Щёлочноземельные металлы', 'en': 'Alkaline earth metals'},
  'cat_transition': {'kk': 'Ауыспалы металдар', 'ru': 'Переходные металлы', 'en': 'Transition metals'},
  'cat_post_transition': {'kk': 'Ауыспалыдан кейінгі металдар', 'ru': 'Постпереходные металлы', 'en': 'Post-transition metals'},
  'cat_metalloid': {'kk': 'Металлоидтар', 'ru': 'Металлоиды', 'en': 'Metalloids'},
  'cat_nonmetal': {'kk': 'Бейметалдар', 'ru': 'Неметаллы', 'en': 'Non-metals'},
  'cat_halogen': {'kk': 'Галогендер', 'ru': 'Галогены', 'en': 'Halogens'},
  'cat_noble_gas': {'kk': 'Асыл газдар', 'ru': 'Благородные газы', 'en': 'Noble gases'},
  'cat_lanthanide': {'kk': 'Лантаноидтар', 'ru': 'Лантаноиды', 'en': 'Lanthanides'},
  'cat_actinide': {'kk': 'Актиноидтар', 'ru': 'Актиноиды', 'en': 'Actinides'},
  'cat_unknown': {'kk': 'Қасиеттері зерттелмеген', 'ru': 'Свойства не изучены', 'en': 'Properties unknown'},

  // ---------------- online version ----------------
  'request_status_password': {
    'kk': 'Сұраныстағы құпиясөз',
    'ru': 'Пароль из заявки',
    'en': 'Password from the request',
  },
  'offline_upload_title': {
    'kk': 'Офлайн нұсқадағы деректерді жүктеу',
    'ru': 'Загрузить данные офлайн-версии',
    'en': 'Upload data from the offline version',
  },
  'offline_upload_hint': {
    'kk': 'Бұл құрылғыда офлайн нұсқадан {n} аккаунт бар. Оларды нәтижелерімен бірге ортақ базаға жүктеңіз: оқушылар бұрынғы құпиясөзімен сайтқа да, қосымшаға да кіре алады.',
    'ru': 'На этом устройстве {n} аккаунтов из офлайн-версии. Загрузите их вместе с результатами в общую базу: ученики смогут входить на сайт и в приложение со своими прежними паролями.',
    'en': 'This device has {n} accounts from the offline version. Upload them with their results to the shared database, and students can sign in on the website and in the app with their old passwords.',
  },
  'offline_upload_button': {'kk': 'Ортақ базаға жүктеу', 'ru': 'Загрузить в общую базу', 'en': 'Upload to the shared database'},
  'offline_upload_confirm': {
    'kk': '{n} аккаунт пен олардың оқу деректері жүктеледі. Ештеңе өшірілмейді. Жалғастыру керек пе?',
    'ru': 'Будут загружены {n} аккаунтов и их учебные данные. Ничего не удаляется. Продолжить?',
    'en': '{n} accounts and their learning data will be uploaded. Nothing is deleted. Continue?',
  },
  'backup_export_hint_online': {
    'kk': 'Ортақ базадағы аккаунттар мен оқу деректері (құпиясөздерсіз). Сервер әр өзгерістің алдында өз сақтық көшірмесін жасайды.',
    'ru': 'Аккаунты и учебные данные из общей базы (без паролей). Сервер сам делает резервную копию перед каждым обновлением базы.',
    'en': 'Accounts and learning data from the shared database (without passwords). The server makes its own backup before every database update.',
  },
  'download_android_app': {'kk': 'Android қосымшасын жүктеу', 'ru': 'Скачать приложение для Android', 'en': 'Download the Android app'},
  'download_android_hint': {
    'kk': 'Сол аккаунт, сол деректер: сайт пен қосымша бір базамен жұмыс істейді.',
    'ru': 'Тот же аккаунт и те же данные: сайт и приложение работают с одной базой.',
    'en': 'Same account, same data: the website and the app share one database.',
  },
};

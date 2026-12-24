import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import 'feature_strings.dart';

/// Translation lookup: `context.tr('key')`, `context.tr('key', {'n': 5})`.
class Tr {
  const Tr(this.lang);
  final String lang;

  String call(String key, [Map<String, Object?> args = const {}]) {
    final entry = strings[key];
    var s = entry == null ? key : (entry[lang] ?? entry['en'] ?? key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', '${v ?? ''}'));
    return s;
  }

  bool has(String key) => strings.containsKey(key);

  /// Human-readable, translated error message.
  String error(Object e) {
    final err = mapError(e);
    if (has(err.code)) return call(err.code);
    return call('err_server');
  }

  String difficulty(Difficulty d) => call('diff_${d.name}');

  String date(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String dateTime(DateTime d) =>
      '${date(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

extension TrContext on BuildContext {
  Tr get tr => Tr(AppScope.of(this).lang);
}

/// All UI strings in Kazakh, Russian and English. A unit test checks every key has all three.
const Map<String, Map<String, String>> strings = {..._coreStrings, ...featureStrings};

const Map<String, Map<String, String>> _coreStrings = {
  // ---------------- general ----------------
  'loading': {'kk': 'Жүктелуде…', 'ru': 'Загрузка…', 'en': 'Loading…'},
  'tagline': {'kk': 'ҰБТ-ға толық дайындық!', 'ru': 'Полная подготовка к ЕНТ!', 'en': 'Complete UNT preparation!'},
  'tagline_steps': {
    'kk': 'Оқу • Тест • Нәтиже • Жеңіс',
    'ru': 'Учёба • Тест • Результат • Победа',
    'en': 'Learn • Test • Result • Win',
  },
  'retry': {'kk': 'Қайталау', 'ru': 'Повторить', 'en': 'Retry'},
  'cancel': {'kk': 'Болдырмау', 'ru': 'Отмена', 'en': 'Cancel'},
  'confirm': {'kk': 'Растау', 'ru': 'Подтвердить', 'en': 'Confirm'},
  'save': {'kk': 'Сақтау', 'ru': 'Сохранить', 'en': 'Save'},
  'saved': {'kk': 'Сақталды', 'ru': 'Сохранено', 'en': 'Saved'},
  'delete': {'kk': 'Жою', 'ru': 'Удалить', 'en': 'Delete'},
  'send': {'kk': 'Жіберу', 'ru': 'Отправить', 'en': 'Send'},
  'clear': {'kk': 'Тазалау', 'ru': 'Сбросить', 'en': 'Clear'},
  'all': {'kk': 'Барлығы', 'ru': 'Все', 'en': 'All'},
  'any': {'kk': 'Кез келген', 'ru': 'Любая', 'en': 'Any'},
  'start': {'kk': 'Бастау', 'ru': 'Начать', 'en': 'Start'},
  'exit': {'kk': 'Шығу', 'ru': 'Выйти', 'en': 'Exit'},
  'you': {'kk': 'сіз', 'ru': 'вы', 'en': 'you'},
  'search': {'kk': 'Іздеу', 'ru': 'Поиск', 'en': 'Search'},
  'search_hint': {'kk': 'Сұрақ мәтіні бойынша іздеу', 'ru': 'Поиск по тексту вопроса', 'en': 'Search by question text'},
  'nothing_found': {'kk': 'Ештеңе табылмады', 'ru': 'Ничего не найдено', 'en': 'Nothing found'},
  'found_n': {'kk': 'Табылды: {n}', 'ru': 'Найдено: {n}', 'en': 'Found: {n}'},
  'no_data_yet': {'kk': 'Әзірге дерек жоқ', 'ru': 'Пока нет данных', 'en': 'No data yet'},
  'date': {'kk': 'Күні', 'ru': 'Дата', 'en': 'Date'},
  'all_dates': {'kk': 'Барлық күндер', 'ru': 'Все даты', 'en': 'All dates'},
  'title': {'kk': 'Тақырып', 'ru': 'Заголовок', 'en': 'Title'},
  'message': {'kk': 'Хабарлама', 'ru': 'Сообщение', 'en': 'Message'},
  'points': {'kk': 'балл', 'ru': 'баллов', 'en': 'points'},
  'time': {'kk': 'Уақыт', 'ru': 'Время', 'en': 'Time'},
  'lang_kk': {'kk': 'Қазақша', 'ru': 'Казахский', 'en': 'Kazakh'},
  'lang_ru': {'kk': 'Орысша', 'ru': 'Русский', 'en': 'Russian'},
  'lang_en': {'kk': 'Ағылшынша', 'ru': 'Английский', 'en': 'English'},
  'language': {'kk': 'Тіл', 'ru': 'Язык', 'en': 'Language'},
  'all_languages': {'kk': 'Барлық тілдер', 'ru': 'Все языки', 'en': 'All languages'},

  // ---------------- auth ----------------
  'login_title': {'kk': 'Жүйеге кіру', 'ru': 'Вход в систему', 'en': 'Sign in'},
  'username': {'kk': 'Логин', 'ru': 'Логин', 'en': 'Username'},
  'password': {'kk': 'Құпиясөз', 'ru': 'Пароль', 'en': 'Password'},
  'sign_in': {'kk': 'Кіру', 'ru': 'Войти', 'en': 'Sign in'},
  'no_signup_note': {
    'kk': 'Аккаунтты тек әкімші ашады. Сұраныс жіберіңіз немесе логин мен құпиясөзді әкімшіден алыңыз.',
    'ru': 'Аккаунты открывает только администратор. Отправьте заявку или получите логин и пароль у администратора.',
    'en':
        'Only an administrator opens accounts. Send a request, or ask your administrator for a username and password.',
  },
  'change_password': {'kk': 'Құпиясөзді өзгерту', 'ru': 'Сменить пароль', 'en': 'Change password'},
  'must_change_password': {
    'kk': 'Қауіпсіздік үшін уақытша құпиясөзді жаңасына ауыстырыңыз.',
    'ru': 'В целях безопасности замените временный пароль на новый.',
    'en': 'For security, replace your temporary password with a new one.',
  },
  'current_password': {'kk': 'Қазіргі құпиясөз', 'ru': 'Текущий пароль', 'en': 'Current password'},
  'new_password': {'kk': 'Жаңа құпиясөз', 'ru': 'Новый пароль', 'en': 'New password'},
  'repeat_password': {'kk': 'Жаңа құпиясөзді қайталаңыз', 'ru': 'Повторите новый пароль', 'en': 'Repeat new password'},
  'password_rules': {
    'kk': 'Кемінде 8 таңба, әріп пен сан болуы керек',
    'ru': 'Не менее 8 символов, буквы и цифры',
    'en': 'At least 8 characters with letters and digits',
  },
  'password_changed': {'kk': 'Құпиясөз өзгертілді', 'ru': 'Пароль изменён', 'en': 'Password changed'},
  'logout': {'kk': 'Шығу', 'ru': 'Выйти', 'en': 'Log out'},
  'logout_confirm': {
    'kk': 'Аккаунттан шығасыз ба? Нәтижелеріңіз, бетбелгілер мен прогресс сақталады, кейін қайта кіре аласыз.',
    'ru': 'Выйти из аккаунта? Результаты, закладки и прогресс сохранятся, войти снова можно в любое время.',
    'en':
        'Log out of your account? Your results, bookmarks and progress stay saved, and you can log in again any time.',
  },

  // ---------------- errors ----------------
  'err_required': {'kk': 'Толтыру міндетті', 'ru': 'Обязательное поле', 'en': 'Required'},
  'err_invalid_credentials': {
    'kk': 'Логин немесе құпиясөз қате',
    'ru': 'Неверный логин или пароль',
    'en': 'Wrong username or password',
  },
  'err_blocked': {
    'kk': 'Аккаунт бұғатталған. Әкімшіге хабарласыңыз.',
    'ru': 'Аккаунт заблокирован. Обратитесь к администратору.',
    'en': 'This account is blocked. Contact your administrator.',
  },
  'err_ACCOUNT_BLOCKED': {'kk': 'Аккаунт бұғатталған', 'ru': 'Аккаунт заблокирован', 'en': 'Account is blocked'},
  'err_ACCOUNT_INACTIVE': {'kk': 'Аккаунт белсенді емес', 'ru': 'Аккаунт неактивен', 'en': 'Account is not active'},
  'err_ACCOUNT_NOT_READY': {
    'kk': 'Алдымен құпиясөзді өзгертіңіз',
    'ru': 'Сначала смените пароль',
    'en': 'Change your password first',
  },
  'err_auth': {'kk': 'Кіру қатесі', 'ru': 'Ошибка входа', 'en': 'Sign-in error'},
  'err_https_required': {
    'kk': 'Сайтты https:// арқылы ашыңыз: қауіпсіз байланыссыз кіру мүмкін емес',
    'ru': 'Откройте сайт через https://: без защищённого соединения вход невозможен',
    'en': 'Open the site over https://: signing in needs a secure connection',
  },
  'err_network': {'kk': 'Интернет байланысы жоқ', 'ru': 'Нет подключения к интернету', 'en': 'No internet connection'},
  'err_server': {
    'kk': 'Сервер қатесі. Кейінірек көріңіз.',
    'ru': 'Ошибка сервера. Попробуйте позже.',
    'en': 'Server error. Please try again later.',
  },
  'err_unknown': {'kk': 'Белгісіз қате', 'ru': 'Неизвестная ошибка', 'en': 'Unknown error'},
  'err_INTERNAL': {'kk': 'Сервердің ішкі қатесі', 'ru': 'Внутренняя ошибка сервера', 'en': 'Internal server error'},
  'err_SERVER_MISCONFIGURED': {
    'kk': 'Сервер бапталмаған',
    'ru': 'Сервер не настроен',
    'en': 'Server is not configured',
  },
  'err_no_profile': {'kk': 'Профиль табылмады', 'ru': 'Профиль не найден', 'en': 'Profile not found'},
  'err_NO_PROFILE': {'kk': 'Профиль табылмады', 'ru': 'Профиль не найден', 'en': 'Profile not found'},
  'err_ADMIN_ONLY': {
    'kk': 'Тек әкімшіге рұқсат етілген',
    'ru': 'Доступно только администратору',
    'en': 'Administrators only',
  },
  'err_PASSWORD_CHANGE_REQUIRED': {
    'kk': 'Алдымен уақытша құпиясөзді өзгертіңіз',
    'ru': 'Сначала смените временный пароль',
    'en': 'Change the temporary password first',
  },
  'err_NO_PERMISSION': {
    'kk': 'Бұл әрекетке рұқсат жоқ',
    'ru': 'Нет разрешения на это действие',
    'en': 'You do not have permission for this',
  },
  'err_UNAUTHENTICATED': {'kk': 'Қайта кіріңіз', 'ru': 'Войдите снова', 'en': 'Please sign in again'},
  'err_VALIDATION': {'kk': 'Деректер тексеруден өтпеді', 'ru': 'Данные не прошли проверку', 'en': 'Validation failed'},
  'err_USERNAME_TAKEN': {
    'kk': 'Бұл логин бос емес',
    'ru': 'Этот логин уже занят',
    'en': 'This username is already taken',
  },
  'err_INVALID_USERNAME': {
    'kk': '3–32 таңба: латын әріптері, сандар, _ . -',
    'ru': '3–32 символа: латиница, цифры, _ . -',
    'en': '3–32 characters: Latin letters, digits, _ . -',
  },
  'err_PASSWORD_LENGTH': {
    'kk': 'Құпиясөз кемінде 8 таңба болуы керек',
    'ru': 'Пароль должен быть не короче 8 символов',
    'en': 'Password must be at least 8 characters',
  },
  'err_PASSWORD_WEAK': {
    'kk': 'Құпиясөзде әріп пен сан болуы керек',
    'ru': 'Пароль должен содержать буквы и цифры',
    'en': 'Password must contain letters and digits',
  },
  'err_PASSWORD_SAME': {
    'kk': 'Жаңа құпиясөз ескісімен бірдей',
    'ru': 'Новый пароль совпадает со старым',
    'en': 'The new password is the same as the old one',
  },
  'err_PASSWORD_REQUIRED': {'kk': 'Құпиясөзді енгізіңіз', 'ru': 'Введите пароль', 'en': 'Enter a password'},
  'err_password_mismatch': {
    'kk': 'Құпиясөздер сәйкес емес',
    'ru': 'Пароли не совпадают',
    'en': 'Passwords do not match',
  },
  'err_CURRENT_PASSWORD_WRONG': {
    'kk': 'Қазіргі құпиясөз қате',
    'ru': 'Текущий пароль неверный',
    'en': 'Current password is wrong',
  },
  'err_USER_NOT_FOUND': {'kk': 'Пайдаланушы табылмады', 'ru': 'Пользователь не найден', 'en': 'User not found'},
  'err_INVALID_USER_ID': {'kk': 'Пайдаланушы табылмады', 'ru': 'Пользователь не найден', 'en': 'User not found'},
  'err_LAST_ADMIN': {
    'kk': 'Соңғы белсенді әкімшіні өзгертуге болмайды',
    'ru': 'Нельзя изменить последнего активного администратора',
    'en': 'The last active administrator cannot be changed',
  },
  'err_CANNOT_BLOCK_SELF': {
    'kk': 'Өзіңізді бұғаттай алмайсыз',
    'ru': 'Нельзя заблокировать себя',
    'en': 'You cannot block yourself',
  },
  'err_CANNOT_DELETE_SELF': {
    'kk': 'Өзіңізді жоя алмайсыз',
    'ru': 'Нельзя удалить себя',
    'en': 'You cannot delete yourself',
  },
  'err_CANNOT_CHANGE_OWN_ROLE': {
    'kk': 'Өз рөліңізді өзгерте алмайсыз',
    'ru': 'Нельзя изменить свою роль',
    'en': 'You cannot change your own role',
  },
  'err_CREATE_FAILED': {
    'kk': 'Аккаунт құрылмады',
    'ru': 'Не удалось создать аккаунт',
    'en': 'Could not create the account',
  },
  'err_PROFILE_FAILED': {
    'kk': 'Профиль сақталмады',
    'ru': 'Не удалось сохранить профиль',
    'en': 'Could not save the profile',
  },
  'err_UPDATE_FAILED': {
    'kk': 'Өзгерістер сақталмады',
    'ru': 'Не удалось сохранить изменения',
    'en': 'Could not save changes',
  },
  'err_DELETE_FAILED': {'kk': 'Жою мүмкін болмады', 'ru': 'Не удалось удалить', 'en': 'Could not delete'},
  'err_UNKNOWN_ACTION': {'kk': 'Белгісіз әрекет', 'ru': 'Неизвестное действие', 'en': 'Unknown action'},
  'err_INVALID_BODY': {'kk': 'Қате сұраныс', 'ru': 'Неверный запрос', 'en': 'Invalid request'},
  'err_duplicate_question': {
    'kk': 'Мұндай сұрақ банкте бар',
    'ru': 'Такой вопрос уже есть в банке',
    'en': 'This question already exists in the bank',
  },
  'err_explanation_short': {
    'kk': 'Түсініктеме тым қысқа',
    'ru': 'Слишком короткое объяснение',
    'en': 'Explanation is too short',
  },
  'user_not_found': {'kk': 'Пайдаланушы табылмады', 'ru': 'Пользователь не найден', 'en': 'User not found'},

  // ---------------- navigation & home ----------------
  'nav_home': {'kk': 'Басты бет', 'ru': 'Главная', 'en': 'Home'},
  'nav_stats': {'kk': 'Статистика', 'ru': 'Статистика', 'en': 'Statistics'},
  'nav_rating': {'kk': 'Рейтинг', 'ru': 'Рейтинг', 'en': 'Rating'},
  'nav_profile': {'kk': 'Профиль', 'ru': 'Профиль', 'en': 'Profile'},
  'tests': {'kk': 'Тесттер', 'ru': 'Тесты', 'en': 'Tests'},
  'lessons': {'kk': 'Сабақтар', 'ru': 'Уроки', 'en': 'Lessons'},
  'unt_simulator': {'kk': 'ҰБТ симуляторы', 'ru': 'Симулятор ЕНТ', 'en': 'UNT simulator'},
  'subjects': {'kk': 'Пәндер', 'ru': 'Предметы', 'en': 'Subjects'},
  'combinations': {
    'kk': 'Комбинациялар мен мамандықтар',
    'ru': 'Комбинации и профессии',
    'en': 'Combinations & careers',
  },
  'mistakes': {'kk': 'Қателер дәптері', 'ru': 'Тетрадь ошибок', 'en': 'Mistakes notebook'},
  'bookmarks': {'kk': 'Таңдаулылар', 'ru': 'Избранное', 'en': 'Bookmarks'},
  'notifications': {'kk': 'Хабарландырулар', 'ru': 'Уведомления', 'en': 'Notifications'},
  'main_subjects': {'kk': 'Негізгі пәндер', 'ru': 'Основные предметы', 'en': 'Main subjects'},
  'best_score': {'kk': 'Үздік балл', 'ru': 'Лучший балл', 'en': 'Best score'},
  'readiness': {'kk': 'Дайындық деңгейі', 'ru': 'Уровень готовности', 'en': 'Readiness'},
  'level_gold': {'kk': 'Алтын деңгей', 'ru': 'Золотой уровень', 'en': 'Gold level'},
  'level_silver': {'kk': 'Күміс деңгей', 'ru': 'Серебряный уровень', 'en': 'Silver level'},
  'level_bronze': {'kk': 'Қола деңгей', 'ru': 'Бронзовый уровень', 'en': 'Bronze level'},
  'recommendations': {'kk': 'Сізге ұсынылады', 'ru': 'Рекомендации для вас', 'en': 'Recommended for you'},
  'recommend_practice': {
    'kk': 'Дәлдік {p}% — осы пәнді жаттықтырыңыз',
    'ru': 'Точность {p}% — потренируйте этот предмет',
    'en': 'Accuracy {p}% — practise this subject',
  },
  'recommend_line': {
    'kk': '{s}: дәлдік {p}%. Осы пәннен жаттығу жасаңыз.',
    'ru': '{s}: точность {p}%. Потренируйтесь по этому предмету.',
    'en': '{s}: {p}% accuracy. Practise this subject next.',
  },
  'admin_panel': {'kk': 'Әкімші панелі', 'ru': 'Панель администратора', 'en': 'Admin panel'},
  'admin_panel_hint': {
    'kk': 'Аккаунттар, аналитика, сұрақтар банкі',
    'ru': 'Аккаунты, аналитика, банк вопросов',
    'en': 'Accounts, analytics, question bank',
  },
  'n_questions': {'kk': '{n} сұрақ', 'ru': '{n} вопросов', 'en': '{n} questions'},

  // ---------------- subjects ----------------
  'compulsory_subjects': {'kk': 'Міндетті пәндер', 'ru': 'Обязательные предметы', 'en': 'Compulsory subjects'},
  'profile_subjects': {'kk': 'Бейіндік пәндер', 'ru': 'Профильные предметы', 'en': 'Profile subjects'},
  'unt_format': {
    'kk': 'ҰБТ-да {q} тапсырма, {p} балл',
    'ru': 'В ЕНТ {q} заданий, {p} баллов',
    'en': 'UNT: {q} tasks, {p} points',
  },
  'content_language': {'kk': 'Сұрақтар тілі: {l}', 'ru': 'Язык вопросов: {l}', 'en': 'Question language: {l}'},
  'topics': {'kk': 'Тақырыптар', 'ru': 'Темы', 'en': 'Topics'},
  'topic': {'kk': 'Тақырып', 'ru': 'Тема', 'en': 'Topic'},
  'all_topics': {'kk': 'Барлық тақырыптар', 'ru': 'Все темы', 'en': 'All topics'},
  'no_topic': {'kk': 'Тақырыпсыз', 'ru': 'Без темы', 'en': 'No topic'},
  'subject': {'kk': 'Пән', 'ru': 'Предмет', 'en': 'Subject'},
  'all_subjects': {'kk': 'Барлық пәндер', 'ru': 'Все предметы', 'en': 'All subjects'},
  'download_offline': {'kk': 'Офлайн жүктеу', 'ru': 'Скачать для офлайн', 'en': 'Download for offline'},
  'downloaded_n': {
    'kk': '{n} сұрақ құрылғыға сақталды',
    'ru': 'На устройство сохранено вопросов: {n}',
    'en': '{n} questions saved on this device',
  },
  'start_practice': {'kk': 'Жаттығуды бастау', 'ru': 'Начать тренировку', 'en': 'Start practice'},
  'diff_easy': {'kk': 'Жеңіл', 'ru': 'Лёгкий', 'en': 'Easy'},
  'diff_medium': {'kk': 'Орташа', 'ru': 'Средний', 'en': 'Medium'},
  'diff_advanced': {'kk': 'Күрделі', 'ru': 'Сложный', 'en': 'Advanced'},
  'kind_single': {'kk': 'Бір жауапты', 'ru': 'Один ответ', 'en': 'Single answer'},
  'kind_multiple': {'kk': 'Бірнеше жауапты', 'ru': 'Несколько ответов', 'en': 'Multiple answers'},
  'kind_multiple_hint': {
    'kk': 'Бірнеше дұрыс жауап',
    'ru': 'Несколько верных ответов',
    'en': 'Several correct answers',
  },
  'no_lessons': {'kk': 'Сабақтар әлі жоқ', 'ru': 'Уроков пока нет', 'en': 'No lessons yet'},
  'practice_topic': {'kk': 'Осы тақырыпқа тест', 'ru': 'Тест по этой теме', 'en': 'Practise this topic'},

  // ---------------- combinations ----------------
  'combinations_hint': {
    'kk': 'ҰБТ-да екі бейіндік пәнді таңдайсыз. Комбинация университеттегі білім беру бағдарламасын анықтайды.',
    'ru': 'На ЕНТ вы выбираете два профильных предмета. Комбинация определяет доступные программы обучения.',
    'en': 'At the UNT you choose two profile subjects. The combination decides which university programmes you can apply to.',
  },
  'n_directions': {'kk': '{n} бағыт', 'ru': 'Направлений: {n}', 'en': '{n} directions'},

  // ---------------- practice & quiz ----------------
  'practice_tests': {'kk': 'Жаттығу тесттері', 'ru': 'Тренировочные тесты', 'en': 'Practice tests'},
  'choose_subject': {'kk': 'Пәнді таңдаңыз', 'ru': 'Выберите предмет', 'en': 'Choose a subject'},
  'difficulty': {'kk': 'Қиындық деңгейі', 'ru': 'Уровень сложности', 'en': 'Difficulty'},
  'question_count': {'kk': 'Сұрақ саны', 'ru': 'Количество вопросов', 'en': 'Number of questions'},
  'use_timer': {'kk': 'Таймер', 'ru': 'Таймер', 'en': 'Timer'},
  'timer_hint': {'kk': 'Әр сұраққа 1,5 минут', 'ru': '1,5 минуты на вопрос', 'en': '1.5 minutes per question'},
  'no_questions_filter': {
    'kk': 'Таңдалған сүзгі бойынша сұрақ жоқ',
    'ru': 'Нет вопросов по выбранным фильтрам',
    'en': 'No questions match these filters',
  },
  'bookmark': {'kk': 'Таңдаулыға қосу', 'ru': 'В избранное', 'en': 'Bookmark'},
  'questions_map': {'kk': 'Сұрақтар картасы', 'ru': 'Карта вопросов', 'en': 'Question map'},
  'check_answer': {'kk': 'Тексеру', 'ru': 'Проверить', 'en': 'Check'},
  'next_question': {'kk': 'Келесі сұрақ', 'ru': 'Следующий вопрос', 'en': 'Next question'},
  'finish': {'kk': 'Аяқтау', 'ru': 'Завершить', 'en': 'Finish'},
  'finish_confirm': {'kk': 'Тестті аяқтайсыз ба?', 'ru': 'Завершить тест?', 'en': 'Finish the test?'},
  'finish_unanswered': {
    'kk': '{n} сұраққа жауап берілмеді. Аяқтайсыз ба?',
    'ru': 'Без ответа осталось вопросов: {n}. Завершить?',
    'en': '{n} questions are unanswered. Finish anyway?',
  },
  'exit_test_confirm': {
    'kk': 'Тесттен шығасыз ба? Нәтиже сақталмайды.',
    'ru': 'Выйти из теста? Результат не сохранится.',
    'en': 'Leave the test? Your progress will not be saved.',
  },
  'time_up': {
    'kk': 'Уақыт бітті! Тест автоматты түрде тапсырылды.',
    'ru': 'Время вышло! Тест сдан автоматически.',
    'en': 'Time is up! The test was submitted automatically.',
  },
  'correct_answer': {'kk': 'Дұрыс жауап!', 'ru': 'Правильно!', 'en': 'Correct!'},
  'wrong_answer': {'kk': 'Қате жауап', 'ru': 'Неправильно', 'en': 'Incorrect'},
  'not_answered': {'kk': 'Жауап берілмеген', 'ru': 'Нет ответа', 'en': 'Not answered'},

  // ---------------- simulation ----------------
  'exam_format': {'kk': 'ҰБТ форматы', 'ru': 'Формат ЕНТ', 'en': 'UNT format'},
  'exam_format_desc': {
    'kk': '5 пән, 120 тапсырма, {m} минут, ең жоғары балл — {p}. Бейіндік пәндерде бір және бірнеше дұрыс жауапты тапсырмалар бар.',
    'ru': '5 предметов, 120 заданий, {m} минут, максимум — {p} баллов. В профильных предметах есть задания с одним и несколькими верными ответами.',
    'en': '5 subjects, 120 tasks, {m} minutes, maximum {p} points. Profile subjects include single- and multiple-answer tasks.',
  },
  'two_profile_subjects': {
    'kk': 'Екі бейіндік пән — 40 тапсырма, 50 балл',
    'ru': 'Два профильных предмета — по 40 заданий, 50 баллов',
    'en': 'Two profile subjects — 40 tasks, 50 points each',
  },
  'choose_combination': {
    'kk': 'Бейіндік пәндер комбинациясын таңдаңыз',
    'ru': 'Выберите комбинацию профильных предметов',
    'en': 'Choose your profile subject combination',
  },
  'start_simulation': {'kk': 'Симуляцияны бастау', 'ru': 'Начать симуляцию', 'en': 'Start simulation'},
  'simulation_partial': {
    'kk': 'Құрылғыдағы банкте {n} сұрақ бар (толық ҰБТ — {r}). Уақыт пропорционалды түрде есептеледі. Бастаймыз ба?',
    'ru': 'В банке на устройстве {n} вопросов (полный ЕНТ — {r}). Время будет рассчитано пропорционально. Начать?',
    'en': 'The bank on this device has {n} questions (a full UNT has {r}). Time is scaled proportionally. Start?',
  },
  'simulation_scaled': {
    'kk': '140 балдық шкалада: {s} / {m}',
    'ru': 'По шкале 140 баллов: {s} / {m}',
    'en': 'On the 140-point scale: {s} / {m}',
  },

  // ---------------- results ----------------
  'results': {'kk': 'Нәтиже', 'ru': 'Результат', 'en': 'Result'},
  'result_great': {
    'kk': 'Керемет! Арманыңа бір қадам жақын!',
    'ru': 'Отлично! Вы на шаг ближе к мечте!',
    'en': 'Excellent! One step closer to your dream!',
  },
  'result_good': {
    'kk': 'Жақсы! Тағы аздап жаттығу керек.',
    'ru': 'Хорошо! Ещё немного практики.',
    'en': 'Good! A little more practice.',
  },
  'result_keep_going': {
    'kk': 'Берілме! Қателерді қарап шық.',
    'ru': 'Не сдавайтесь! Разберите ошибки.',
    'en': 'Keep going! Review your mistakes.',
  },
  'correct': {'kk': 'Дұрыс', 'ru': 'Верно', 'en': 'Correct'},
  'incorrect': {'kk': 'Қате', 'ru': 'Неверно', 'en': 'Incorrect'},
  'accuracy': {'kk': 'Дәлдік', 'ru': 'Точность', 'en': 'Accuracy'},
  'by_subject': {'kk': 'Пәндер бойынша', 'ru': 'По предметам', 'en': 'By subject'},
  'review_mistakes': {'kk': 'Қателерді талдау', 'ru': 'Разбор ошибок', 'en': 'Review mistakes'},
  'review_mistakes_n': {'kk': 'Қателерді талдау ({n})', 'ru': 'Разбор ошибок ({n})', 'en': 'Review mistakes ({n})'},
  'review_all': {'kk': 'Барлық сұрақтарды қарау', 'ru': 'Все вопросы с ответами', 'en': 'Review all questions'},
  'back_home': {'kk': 'Басты бетке', 'ru': 'На главную', 'en': 'Back to home'},

  // ---------------- mistakes / bookmarks ----------------
  'no_mistakes': {'kk': 'Қателер жоқ — жарайсың!', 'ru': 'Ошибок нет — отлично!', 'en': 'No mistakes — well done!'},
  'practice_mistakes_n': {
    'kk': 'Қателерді қайта шешу ({n})',
    'ru': 'Перерешать ошибки ({n})',
    'en': 'Practise mistakes ({n})',
  },
  'wrong_times': {'kk': '{n} рет қате', 'ru': 'ошибок: {n}', 'en': 'wrong {n}×'},
  'mark_learned': {'kk': 'Меңгердім', 'ru': 'Выучено', 'en': 'Mark as learned'},
  'no_bookmarks': {'kk': 'Таңдаулы сұрақтар жоқ', 'ru': 'Нет избранных вопросов', 'en': 'No bookmarked questions'},
  'practice_bookmarks': {'kk': 'Таңдаулылар бойынша тест', 'ru': 'Тест по избранному', 'en': 'Practise bookmarks'},

  // ---------------- statistics ----------------
  'statistics': {'kk': 'Статистика және прогресс', 'ru': 'Статистика и прогресс', 'en': 'Statistics & progress'},
  'tests_completed': {'kk': 'Тапсырылған тесттер', 'ru': 'Пройдено тестов', 'en': 'Tests completed'},
  'questions_answered': {'kk': 'Жауап берілген сұрақтар', 'ru': 'Отвечено вопросов', 'en': 'Questions answered'},
  'avg_unt_score': {'kk': 'Орташа ҰБТ балы', 'ru': 'Средний балл ЕНТ', 'en': 'Average UNT score'},
  'study_time': {'kk': 'Оқу уақыты', 'ru': 'Время обучения', 'en': 'Study time'},
  'progress_over_time': {'kk': 'Уақыт бойынша прогресс', 'ru': 'Прогресс во времени', 'en': 'Progress over time'},
  'simulation_scores': {'kk': 'ҰБТ симуляциясының балдары', 'ru': 'Баллы симуляций ЕНТ', 'en': 'UNT simulation scores'},
  'exam_history': {'kk': 'Тест тарихы', 'ru': 'История тестов', 'en': 'Test history'},
  'pending_sync': {'kk': 'Синхрондауды күтуде: {n}', 'ru': 'Ожидают синхронизации: {n}', 'en': 'Waiting to sync: {n}'},
  'mode_practice': {'kk': 'Жаттығу', 'ru': 'Тренировка', 'en': 'Practice'},
  'mode_simulation': {'kk': 'ҰБТ симуляциясы', 'ru': 'Симуляция ЕНТ', 'en': 'UNT simulation'},
  'mode_mistakes': {'kk': 'Қателермен жұмыс', 'ru': 'Работа над ошибками', 'en': 'Mistake practice'},

  // ---------------- leaderboard ----------------
  'leaderboard': {'kk': 'Рейтинг', 'ru': 'Рейтинг', 'en': 'Leaderboard'},
  'leaderboard_hint': {
    'kk': 'ҰБТ симуляциясындағы үздік балл бойынша',
    'ru': 'По лучшему баллу симуляции ЕНТ',
    'en': 'By best UNT simulation score',
  },
  'leaderboard_empty': {
    'kk': 'Рейтинг әлі бос. Бірінші болыңыз!',
    'ru': 'Рейтинг пока пуст. Будьте первым!',
    'en': 'The leaderboard is empty. Be the first!',
  },
  'n_simulations': {'kk': '{n} симуляция', 'ru': 'Симуляций: {n}', 'en': '{n} simulations'},

  // ---------------- profile ----------------
  'profile': {'kk': 'Профиль', 'ru': 'Профиль', 'en': 'Profile'},
  'role_admin': {'kk': 'Әкімші', 'ru': 'Администратор', 'en': 'Administrator'},
  'role_student': {'kk': 'Оқушы', 'ru': 'Ученик', 'en': 'Student'},
  'settings': {'kk': 'Баптаулар', 'ru': 'Настройки', 'en': 'Settings'},
  'sync_now': {'kk': 'Синхрондау', 'ru': 'Синхронизировать', 'en': 'Sync now'},
  'sync_hint': {
    'kk': 'Нәтижелерді жіберу және сұрақтар банкін офлайн жүктеу',
    'ru': 'Отправить результаты и скачать банк вопросов для офлайн',
    'en': 'Upload results and download the question bank for offline use',
  },
  'synced': {'kk': 'Синхрондалды', 'ru': 'Синхронизировано', 'en': 'Synced'},
  'no_notifications': {'kk': 'Хабарландырулар жоқ', 'ru': 'Уведомлений нет', 'en': 'No notifications'},

  // ---------------- admin ----------------
  'admin_users': {'kk': 'Аккаунттар', 'ru': 'Аккаунты', 'en': 'Accounts'},
  'admin_questions': {'kk': 'Сұрақтар банкі', 'ru': 'Банк вопросов', 'en': 'Question bank'},
  'admin_logs': {'kk': 'Журналдар', 'ru': 'Журналы', 'en': 'Logs'},
  'admin_notifications': {'kk': 'Хабарландыру жіберу', 'ru': 'Отправить уведомление', 'en': 'Send notification'},
  'account_stats': {'kk': 'Аккаунттар статистикасы', 'ru': 'Статистика аккаунтов', 'en': 'Account statistics'},
  'total_accounts': {'kk': 'Барлық аккаунттар', 'ru': 'Всего аккаунтов', 'en': 'Total accounts'},
  'active_accounts': {'kk': 'Белсенді', 'ru': 'Активные', 'en': 'Active'},
  'blocked_accounts': {'kk': 'Бұғатталған', 'ru': 'Заблокированные', 'en': 'Blocked'},
  'new_accounts_7d': {'kk': 'Жаңа (7 күн)', 'ru': 'Новые (7 дней)', 'en': 'New (7 days)'},
  'online_now': {'kk': 'Қазір онлайн', 'ru': 'Сейчас онлайн', 'en': 'Online now'},
  'learning_analytics': {'kk': 'Оқу аналитикасы', 'ru': 'Аналитика обучения', 'en': 'Learning analytics'},
  'questions_in_bank': {'kk': 'Банктегі сұрақтар', 'ru': 'Вопросов в банке', 'en': 'Questions in bank'},
  'logins_30d': {'kk': 'Кірулер (30 күн)', 'ru': 'Входы (30 дней)', 'en': 'Logins (30 days)'},
  'tests_30d': {'kk': 'Тесттер (30 күн)', 'ru': 'Тесты (30 дней)', 'en': 'Tests (30 days)'},
  'popular_subjects': {'kk': 'Ең көп оқылатын пәндер', 'ru': 'Самые изучаемые предметы', 'en': 'Most studied subjects'},
  'most_studied_subjects': {
    'kk': 'Ең көп оқылған пәндер',
    'ru': 'Чаще всего изучаемые предметы',
    'en': 'Most studied subjects',
  },
  'questions_by_subject': {
    'kk': 'Пәндер бойынша сұрақтар',
    'ru': 'Вопросы по предметам',
    'en': 'Questions per subject',
  },
  'create_student': {'kk': 'Оқушы қосу', 'ru': 'Создать ученика', 'en': 'Create student'},
  'edit_account': {'kk': 'Аккаунтты өңдеу', 'ru': 'Редактировать аккаунт', 'en': 'Edit account'},
  'username_rules': {
    'kk': 'Латын әріптері, сандар, _ . - (3–32)',
    'ru': 'Латиница, цифры, _ . - (3–32)',
    'en': 'Latin letters, digits, _ . - (3–32)',
  },
  'temporary_password': {'kk': 'Уақытша құпиясөз', 'ru': 'Временный пароль', 'en': 'Temporary password'},
  'full_name': {'kk': 'Аты-жөні', 'ru': 'ФИО', 'en': 'Full name'},
  'school': {'kk': 'Мектеп', 'ru': 'Школа', 'en': 'School'},
  'grade': {'kk': 'Сынып', 'ru': 'Класс', 'en': 'Grade'},
  'role': {'kk': 'Рөлі', 'ru': 'Роль', 'en': 'Role'},
  'status': {'kk': 'Күйі', 'ru': 'Статус', 'en': 'Status'},
  'status_active': {'kk': 'Белсенді', 'ru': 'Активен', 'en': 'Active'},
  'status_blocked': {'kk': 'Бұғатталған', 'ru': 'Заблокирован', 'en': 'Blocked'},
  'all_statuses': {'kk': 'Барлық күйлер', 'ru': 'Все статусы', 'en': 'All statuses'},
  'all_roles': {'kk': 'Барлық рөлдер', 'ru': 'Все роли', 'en': 'All roles'},
  'created_at': {'kk': 'Құрылған күні', 'ru': 'Дата создания', 'en': 'Created'},
  'created_by': {'kk': 'Кім құрды', 'ru': 'Кем создан', 'en': 'Created by'},
  'last_login': {'kk': 'Соңғы кіру', 'ru': 'Последний вход', 'en': 'Last login'},
  'login_count': {'kk': 'Кірулер саны', 'ru': 'Число входов', 'en': 'Logins'},
  'total_time': {'kk': 'Жалпы уақыт', 'ru': 'Общее время', 'en': 'Total time'},
  'current_session': {'kk': 'Ағымдағы сеанс', 'ru': 'Текущий сеанс', 'en': 'Current session'},
  'awaiting_password_change': {
    'kk': 'Уақытша құпиясөзді әлі өзгертпеген',
    'ru': 'Ещё не сменил временный пароль',
    'en': 'Has not changed the temporary password yet',
  },
  'sessions': {'kk': 'Сеанстар', 'ru': 'Сеансы', 'en': 'Sessions'},
  'login_history': {'kk': 'Кіру/шығу тарихы', 'ru': 'История входов и выходов', 'en': 'Login/logout history'},
  'session_start': {'kk': 'Басталуы', 'ru': 'Начало', 'en': 'Started'},
  'session_end': {'kk': 'Аяқталуы', 'ru': 'Окончание', 'en': 'Ended'},
  'duration': {'kk': 'Ұзақтығы', 'ru': 'Длительность', 'en': 'Duration'},
  'end_reason': {'kk': 'Себебі', 'ru': 'Причина', 'en': 'Reason'},
  'device': {'kk': 'Құрылғы', 'ru': 'Устройство', 'en': 'Device'},
  'platform': {'kk': 'Платформа', 'ru': 'Платформа', 'en': 'Platform'},
  'app_version': {'kk': 'Нұсқа', 'ru': 'Версия', 'en': 'Version'},
  'active_now': {'kk': 'Қазір белсенді', 'ru': 'Активен сейчас', 'en': 'Active now'},
  'event': {'kk': 'Оқиға', 'ru': 'Событие', 'en': 'Event'},
  'all_events': {'kk': 'Барлық оқиғалар', 'ru': 'Все события', 'en': 'All events'},
  'event_login': {'kk': 'Кіру', 'ru': 'Вход', 'en': 'Login'},
  'event_logout': {'kk': 'Шығу', 'ru': 'Выход', 'en': 'Logout'},
  'event_password_changed': {'kk': 'Құпиясөз өзгертілді', 'ru': 'Смена пароля', 'en': 'Password changed'},
  'event_session_expired': {'kk': 'Сеанс аяқталды', 'ru': 'Сеанс истёк', 'en': 'Session expired'},
  'admins_only': {'kk': 'Тек әкімшілер', 'ru': 'Только администраторы', 'en': 'Admins only'},
  'reset_password': {'kk': 'Құпиясөзді қалпына келтіру', 'ru': 'Сбросить пароль', 'en': 'Reset password'},
  'password_reset_done': {
    'kk': 'Жаңа уақытша құпиясөз орнатылды',
    'ru': 'Установлен новый временный пароль',
    'en': 'A new temporary password was set',
  },
  'permissions': {'kk': 'Рұқсаттар', 'ru': 'Разрешения', 'en': 'Permissions'},
  'perm_simulation': {'kk': 'ҰБТ симуляциясы', 'ru': 'Симуляция ЕНТ', 'en': 'UNT simulation'},
  'perm_lessons': {'kk': 'Сабақтар', 'ru': 'Уроки', 'en': 'Lessons'},
  'perm_leaderboard': {'kk': 'Рейтингті көру', 'ru': 'Просмотр рейтинга', 'en': 'View leaderboard'},
  'perm_show_on_leaderboard': {'kk': 'Рейтингте көрсету', 'ru': 'Показывать в рейтинге', 'en': 'Show on leaderboard'},
  'block': {'kk': 'Бұғаттау', 'ru': 'Заблокировать', 'en': 'Block'},
  'unblock': {'kk': 'Бұғаттан шығару', 'ru': 'Разблокировать', 'en': 'Unblock'},
  'blocked': {'kk': 'Аккаунт бұғатталды', 'ru': 'Аккаунт заблокирован', 'en': 'Account blocked'},
  'unblocked': {'kk': 'Аккаунт бұғаттан шығарылды', 'ru': 'Аккаунт разблокирован', 'en': 'Account unblocked'},
  'block_confirm': {
    'kk': 'Аккаунтты бұғаттайсыз ба? Пайдаланушы бірден жүйеден шығарылады.',
    'ru': 'Заблокировать аккаунт? Пользователь будет сразу отключён.',
    'en': 'Block this account? The user will be signed out immediately.',
  },
  'unblock_confirm': {
    'kk': 'Аккаунтты бұғаттан шығарасыз ба?',
    'ru': 'Разблокировать аккаунт?',
    'en': 'Unblock this account?',
  },
  'make_admin': {'kk': 'Әкімші ету', 'ru': 'Сделать администратором', 'en': 'Make administrator'},
  'make_student': {'kk': 'Оқушы ету', 'ru': 'Сделать учеником', 'en': 'Make student'},
  'make_admin_confirm': {
    'kk': 'Бұл пайдаланушыға әкімші құқығын бересіз бе?',
    'ru': 'Дать этому пользователю права администратора?',
    'en': 'Give this user administrator rights?',
  },
  'make_student_confirm': {
    'kk': 'Әкімші құқығын алып тастайсыз ба?',
    'ru': 'Снять права администратора?',
    'en': 'Remove administrator rights?',
  },
  'delete_confirm': {
    'kk': '«{u}» аккаунтын және оның барлық деректерін біржола жоясыз ба?',
    'ru': 'Удалить аккаунт «{u}» и все его данные навсегда?',
    'en': 'Permanently delete account “{u}” and all its data?',
  },
  'audit_log': {'kk': 'Әкімші әрекеттері', 'ru': 'Действия администраторов', 'en': 'Admin activity'},
  'administrator': {'kk': 'Әкімші', 'ru': 'Администратор', 'en': 'Administrator'},
  'action': {'kk': 'Әрекет', 'ru': 'Действие', 'en': 'Action'},
  'all_actions': {'kk': 'Барлық әрекеттер', 'ru': 'Все действия', 'en': 'All actions'},
  'target': {'kk': 'Кімге', 'ru': 'Объект', 'en': 'Target'},
  'details': {'kk': 'Толығырақ', 'ru': 'Подробности', 'en': 'Details'},
  'audit_account_created': {'kk': 'Аккаунт құрылды', 'ru': 'Создан аккаунт', 'en': 'Account created'},
  'audit_account_updated': {'kk': 'Аккаунт өңделді', 'ru': 'Изменён аккаунт', 'en': 'Account edited'},
  'audit_password_reset': {'kk': 'Құпиясөз қалпына келтірілді', 'ru': 'Сброс пароля', 'en': 'Password reset'},
  'audit_account_blocked': {'kk': 'Бұғатталды', 'ru': 'Блокировка', 'en': 'Account blocked'},
  'audit_account_unblocked': {'kk': 'Бұғаттан шығарылды', 'ru': 'Разблокировка', 'en': 'Account unblocked'},
  'audit_account_deleted': {'kk': 'Аккаунт жойылды', 'ru': 'Удалён аккаунт', 'en': 'Account deleted'},
  'audit_permissions_changed': {'kk': 'Рұқсаттар өзгертілді', 'ru': 'Изменены разрешения', 'en': 'Permissions changed'},
  'audit_role_changed': {'kk': 'Рөл өзгертілді', 'ru': 'Изменена роль', 'en': 'Role changed'},
  'audit_question_created': {'kk': 'Сұрақ қосылды', 'ru': 'Создан вопрос', 'en': 'Question created'},
  'audit_question_updated': {'kk': 'Сұрақ өңделді', 'ru': 'Изменён вопрос', 'en': 'Question edited'},
  'audit_question_deleted': {'kk': 'Сұрақ жойылды', 'ru': 'Удалён вопрос', 'en': 'Question deleted'},
  'audit_questions_imported': {'kk': 'Сұрақтар импортталды', 'ru': 'Импорт вопросов', 'en': 'Questions imported'},
  'audit_notification_sent': {
    'kk': 'Хабарландыру жіберілді',
    'ru': 'Отправлено уведомление',
    'en': 'Notification sent',
  },
  'audit_admin_login': {'kk': 'Әкімшінің кіруі', 'ru': 'Вход администратора', 'en': 'Admin login'},
  'audit_admin_password_changed': {
    'kk': 'Әкімші құпиясөзі өзгертілді',
    'ru': 'Администратор сменил пароль',
    'en': 'Admin password changed',
  },
  'audit_bootstrap_admin': {
    'kk': 'Алғашқы әкімші құрылды',
    'ru': 'Создан первый администратор',
    'en': 'Initial admin created',
  },
  'import': {'kk': 'Импорт', 'ru': 'Импорт', 'en': 'Import'},
  'export': {'kk': 'Экспорт', 'ru': 'Экспорт', 'en': 'Export'},
  'import_report': {'kk': 'Импорт есебі', 'ru': 'Отчёт импорта', 'en': 'Import report'},
  'import_summary': {
    'kk': 'Файлда: {total}. Қосуға дайын: {ok}. Қайталанатын: {dup}. Қате: {bad}.',
    'ru': 'В файле: {total}. Готово к добавлению: {ok}. Дубликатов: {dup}. С ошибками: {bad}.',
    'en': 'In file: {total}. Ready to add: {ok}. Duplicates: {dup}. Invalid: {bad}.',
  },
  'import_n': {'kk': '{n} сұрақты қосу', 'ru': 'Добавить {n}', 'en': 'Import {n}'},
  'imported_n': {'kk': '{n} сұрақ қосылды', 'ru': 'Добавлено вопросов: {n}', 'en': '{n} questions imported'},
  'exported_n': {'kk': '{n} сұрақ экспортталды', 'ru': 'Экспортировано вопросов: {n}', 'en': '{n} questions exported'},
  'new_question': {'kk': 'Жаңа сұрақ', 'ru': 'Новый вопрос', 'en': 'New question'},
  'edit_question': {'kk': 'Сұрақты өңдеу', 'ru': 'Редактировать вопрос', 'en': 'Edit question'},
  'question_text': {'kk': 'Сұрақ мәтіні', 'ru': 'Текст вопроса', 'en': 'Question text'},
  'option': {'kk': 'Нұсқа', 'ru': 'Вариант', 'en': 'Option'},
  'options_hint': {
    'kk': 'Дұрыс жауап(тар)ды белгілеңіз',
    'ru': 'Отметьте правильные ответы',
    'en': 'Tick the correct answer(s)',
  },
  'add_option': {'kk': 'Нұсқа қосу', 'ru': 'Добавить вариант', 'en': 'Add option'},
  'explanation': {'kk': 'Толық түсініктеме', 'ru': 'Подробное объяснение', 'en': 'Detailed explanation'},
  'active': {
    'kk': 'Белсенді (тесттерде көрсетіледі)',
    'ru': 'Активен (показывается в тестах)',
    'en': 'Active (used in tests)',
  },
  'inactive': {'kk': 'өшірулі', 'ru': 'отключён', 'en': 'inactive'},
  'similar_found': {'kk': 'Ұқсас сұрақтар бар:', 'ru': 'Найдены похожие вопросы:', 'en': 'Similar questions found:'},
  'delete_question_confirm': {'kk': 'Сұрақты жоясыз ба?', 'ru': 'Удалить вопрос?', 'en': 'Delete this question?'},
  'recipient_username': {
    'kk': 'Алушының логині (міндетті емес)',
    'ru': 'Логин получателя (необязательно)',
    'en': 'Recipient username (optional)',
  },
  'recipient_hint': {
    'kk': 'Бос қалдырсаңыз — барлығына жіберіледі',
    'ru': 'Оставьте пустым, чтобы отправить всем',
    'en': 'Leave empty to send to everyone',
  },
  'notification_sent': {'kk': 'Хабарландыру жіберілді', 'ru': 'Уведомление отправлено', 'en': 'Notification sent'},
  'notification_all_langs': {
    'kk': 'Әр оқушы хабарландыруды өз тілінде көреді, сондықтан үш тілде де толтырыңыз.',
    'ru': 'Каждый ученик видит уведомление на своём языке, поэтому заполните все три языка.',
    'en': 'Each student sees the notification in their own language, so fill in all three.',
  },

  // ---------------- question rotation ----------------
  'rotation_all_seen': {
    'kk': 'Бұл сүзгідегі барлық сұрақты соңғы 7 күнде көрдіңіз. Басқа тақырыпты таңдаңыз немесе кейінірек оралыңыз.',
    'ru': 'Все вопросы по этому фильтру вы видели за последние 7 дней. Выберите другую тему или вернитесь позже.',
    'en': 'You have seen every question for this filter in the last 7 days. Pick another topic or come back later.',
  },
  'rotation_fewer': {
    'kk': '{n} сұрақ дайын: қалғандарын соңғы 7 күнде көрдіңіз.',
    'ru': 'Подобрано {n} вопросов: остальные вы видели за последние 7 дней.',
    'en': '{n} questions ready: you saw the others in the last 7 days.',
  },
  'err_session_expired': {
    'kk': 'Сессия аяқталды. Қайта кіріңіз.',
    'ru': 'Сеанс завершён. Войдите снова.',
    'en': 'Your session has ended. Please log in again.',
  },

  // ---------------- app updates ----------------
  'check_updates': {'kk': 'Жаңартуды тексеру', 'ru': 'Проверить обновления', 'en': 'Check for updates'},
  'update_available': {'kk': 'Жаңа нұсқа шықты', 'ru': 'Доступно обновление', 'en': 'Update available'},
  'update_versions': {'kk': '{from} → {to}', 'ru': '{from} → {to}', 'en': '{from} → {to}'},
  'update_required': {
    'kk': 'Бұл жаңарту міндетті: қолданбаны пайдалану үшін орнатыңыз.',
    'ru': 'Это обязательное обновление: установите его, чтобы продолжить.',
    'en': 'This update is required to keep using the app.',
  },
  'update_notes': {'kk': 'Не жаңа', 'ru': 'Что нового', 'en': "What's new"},
  'update_data_safe': {
    'kk': 'Аккаунтыңыз, нәтижелеріңіз және прогрессіңіз сақталады.',
    'ru': 'Аккаунт, результаты и прогресс сохранятся.',
    'en': 'Your account, results and progress are kept.',
  },
  'update_now': {'kk': 'Қазір жаңарту', 'ru': 'Обновить сейчас', 'en': 'Update now'},
  'update_later': {'kk': 'Кейінірек', 'ru': 'Позже', 'en': 'Later'},
  'update_downloading': {'kk': 'Жаңарту жүктелуде…', 'ru': 'Загрузка обновления…', 'en': 'Downloading update…'},
  'update_latest': {
    'kk': 'Сізде соңғы нұсқа орнатылған ({v}).',
    'ru': 'У вас последняя версия ({v}).',
    'en': 'You have the latest version ({v}).',
  },
  'update_android_only': {
    'kk': 'Қолданба ішіндегі жаңарту тек Android-та қолжетімді.',
    'ru': 'Обновление внутри приложения доступно только на Android.',
    'en': 'In-app updates are available on Android only.',
  },
  'update_permission': {
    'kk': 'Жаңартуды орнату үшін баптауларда осы қолданбаға «Белгісіз қолданбаларды орнату» рұқсатын беріңіз, содан кейін «Қазір жаңарту» батырмасын қайта басыңыз.',
    'ru': 'Чтобы установить обновление, разрешите этому приложению «Установку неизвестных приложений» в настройках, затем снова нажмите «Обновить сейчас».',
    'en': 'To install the update, allow "Install unknown apps" for this app in Settings, then tap Update now again.',
  },
  'open_settings': {'kk': 'Баптауларды ашу', 'ru': 'Открыть настройки', 'en': 'Open settings'},
  'err_update_check': {
    'kk': 'Жаңартуды тексеру мүмкін болмады.',
    'ru': 'Не удалось проверить обновления.',
    'en': 'Could not check for updates.',
  },
  'err_update_download': {
    'kk': 'Жаңартуды жүктеу мүмкін болмады.',
    'ru': 'Не удалось загрузить обновление.',
    'en': 'Could not download the update.',
  },
  'err_update_checksum': {
    'kk': 'Жүктелген файл тексеруден өтпеді (SHA-256). Файл жойылды, қайталап көріңіз.',
    'ru': 'Загруженный файл не прошёл проверку SHA-256. Файл удалён, попробуйте ещё раз.',
    'en': 'The downloaded file failed the SHA-256 check. It was deleted; please try again.',
  },
  'err_update_install': {
    'kk': 'Орнатқышты ашу мүмкін болмады.',
    'ru': 'Не удалось открыть установщик.',
    'en': 'Could not open the installer.',
  },

  // ---------------- question bank target ----------------
  'bank_target': {
    'kk': 'Сұрақ банкі: мақсат 2000 / пән',
    'ru': 'Банк вопросов: цель 2000 / предмет',
    'en': 'Question bank: target 2,000 / subject',
  },
  'bank_total': {'kk': 'Барлығы: {n} / {target}', 'ru': 'Всего: {n} / {target}', 'en': 'Total: {n} / {target}'},
  'bank_missing_translation': {
    'kk': '{n} сұрақтың аудармасы толық емес',
    'ru': 'У {n} вопросов нет всех переводов',
    'en': '{n} questions are missing a translation',
  },
  'bank_target_hint': {
    'kk': 'Пәннің барлық тілінде бар, тексерілген бірегей сұрақтар саналады (кез келген деңгей).',
    'ru': 'Учитываются уникальные проверенные вопросы любого уровня, переведённые на все языки предмета.',
    'en': 'Counts unique validated questions of any level available in every language of the subject.',
  },

  // ---------------- on-device accounts ----------------
  'setup_title': {'kk': 'Әкімшіні құру', 'ru': 'Создание администратора', 'en': 'Create the administrator'},
  'setup_hint': {
    'kk': 'Бұл құрылғыда әлі аккаунт жоқ. Әкімшінің логині мен құпиясөзін ойлап табыңыз. Кейін оқушылардың аккаунттарын тек әкімші жасайды.',
    'ru': 'На этом устройстве ещё нет аккаунтов. Придумайте логин и пароль администратора. Потом аккаунты учеников создаёт только администратор.',
    'en': 'This device has no accounts yet. Choose the administrator username and password. After this, only the administrator creates student accounts.',
  },
  'setup_create': {'kk': 'Әкімшіні құру', 'ru': 'Создать администратора', 'en': 'Create administrator'},
  'confirm_password': {'kk': 'Құпиясөзді қайталаңыз', 'ru': 'Повторите пароль', 'en': 'Repeat password'},
  'err_ADMIN_EXISTS': {
    'kk': 'Әкімші бұрыннан бар.',
    'ru': 'Администратор уже создан.',
    'en': 'An administrator already exists.',
  },
  'err_LOCKED_OUT': {
    'kk': 'Тым көп қате әрекет. 5 минуттан кейін қайталаңыз.',
    'ru': 'Слишком много неудачных попыток. Повторите через 5 минут.',
    'en': 'Too many failed attempts. Try again in 5 minutes.',
  },
  'event_login_failed': {'kk': 'Сәтсіз кіру', 'ru': 'Неудачный вход', 'en': 'Failed login'},
};

// Data models shared by the offline bank, the on-device database and the UI.

typedef Tri = Map<String, String>; // {"kk": ..., "ru": ..., "en": ...}

String pickLang(Map<String, dynamic>? m, String lang) {
  if (m == null) return '';
  final v = m[lang] ?? m['kk'] ?? m['ru'] ?? m['en'];
  return v?.toString() ?? '';
}

List<String> pickLangList(Map<String, dynamic>? m, String lang) {
  if (m == null) return const [];
  final v = m[lang] ?? m['kk'] ?? m['en'];
  return v is List ? v.map((e) => e.toString()).toList() : const [];
}

enum SubjectKind { compulsory, profile }

class Topic {
  final String id;
  final String subjectId;
  final Map<String, dynamic> name;
  const Topic({required this.id, required this.subjectId, required this.name});

  String title(String lang) => pickLang(name, lang);
}

class Subject {
  final String id;
  final SubjectKind kind;
  final Map<String, dynamic> name;
  final String icon;
  final int color;
  final int untQuestions;
  final int untMaxPoints;
  final List<String> languages;
  final List<Topic> topics;

  const Subject({
    required this.id,
    required this.kind,
    required this.name,
    required this.icon,
    required this.color,
    required this.untQuestions,
    required this.untMaxPoints,
    required this.languages,
    required this.topics,
  });

  String title(String lang) => pickLang(name, lang);

  /// Language used for this subject's questions: language subjects are fixed (e.g. Kazakh language).
  String contentLang(String uiLang) => languages.contains(uiLang) ? uiLang : languages.first;

  factory Subject.fromJson(Map<String, dynamic> j) {
    final hex = (j['color'] as String? ?? '#7C4DFF').replaceFirst('#', '');
    return Subject(
      id: j['id'] as String,
      kind: j['kind'] == 'compulsory' ? SubjectKind.compulsory : SubjectKind.profile,
      name: Map<String, dynamic>.from(j['name'] as Map),
      icon: j['icon'] as String? ?? 'book',
      color: int.parse('FF$hex', radix: 16),
      untQuestions: (j['unt_questions'] as num).toInt(),
      untMaxPoints: (j['unt_max_points'] as num).toInt(),
      languages: (j['languages'] as List).map((e) => e.toString()).toList(),
      topics: ((j['topics'] as List?) ?? const [])
          .map((t) => Topic(
                id: t['id'] as String,
                subjectId: j['id'] as String,
                name: Map<String, dynamic>.from(t['name'] as Map),
              ))
          .toList(),
    );
  }
}

class Career {
  final String id;
  final Map<String, dynamic> name;
  final Map<String, dynamic> description;
  final Map<String, dynamic> professions;
  const Career({required this.id, required this.name, required this.description, required this.professions});

  factory Career.fromJson(Map<String, dynamic> j) => Career(
        id: j['id'] as String,
        name: Map<String, dynamic>.from(j['name'] as Map),
        description: Map<String, dynamic>.from(j['description'] as Map),
        professions: Map<String, dynamic>.from(j['professions'] as Map),
      );
}

class Combination {
  final String id;
  final String subjectA;
  final String subjectB;
  final Map<String, dynamic>? note;
  final List<Career> careers;
  const Combination({
    required this.id,
    required this.subjectA,
    required this.subjectB,
    required this.careers,
    this.note,
  });

  factory Combination.fromJson(Map<String, dynamic> j) => Combination(
        id: j['id'] as String,
        subjectA: j['a'] as String,
        subjectB: j['b'] as String,
        note: j['note'] == null ? null : Map<String, dynamic>.from(j['note'] as Map),
        careers: ((j['careers'] as List?) ?? const [])
            .map((c) => Career.fromJson(Map<String, dynamic>.from(c as Map)))
            .toList(),
      );
}

class Lesson {
  final String id;
  final String subjectId;
  final String? topicId;
  final String lang;
  final String title;
  final String body;
  const Lesson({
    required this.id,
    required this.subjectId,
    required this.topicId,
    required this.lang,
    required this.title,
    required this.body,
  });

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as String,
        subjectId: j['subject_id'] as String,
        topicId: j['topic_id'] as String?,
        lang: j['lang'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
      );
}

enum Difficulty { easy, medium, advanced }

enum QuestionKind { single, multiple }

class Question {
  final String id;
  final String subjectId;
  final String? topicId;
  final String lang;
  final Difficulty difficulty;
  final QuestionKind kind;
  final String text;
  final List<String> options;
  final List<int> correct;
  final String explanation;
  final int points;
  final String? translationGroup;
  final bool isActive;

  const Question({
    required this.id,
    required this.subjectId,
    required this.topicId,
    required this.lang,
    required this.difficulty,
    required this.kind,
    required this.text,
    required this.options,
    required this.correct,
    required this.explanation,
    required this.points,
    this.translationGroup,
    this.isActive = true,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        subjectId: j['subject_id'] as String,
        topicId: j['topic_id'] as String?,
        lang: j['lang'] as String,
        difficulty: Difficulty.values.byName(j['difficulty'] as String? ?? 'medium'),
        kind: (j['kind'] as String? ?? 'single') == 'multiple' ? QuestionKind.multiple : QuestionKind.single,
        text: j['text'] as String,
        options: (j['options'] as List).map((e) => e.toString()).toList(),
        correct: (j['correct'] as List).map((e) => (e as num).toInt()).toList(),
        explanation: j['explanation'] as String? ?? '',
        points: (j['points'] as num?)?.toInt() ?? 1,
        translationGroup: j['translation_group'] as String?,
        isActive: j['is_active'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject_id': subjectId,
        'topic_id': topicId,
        'lang': lang,
        'difficulty': difficulty.name,
        'kind': kind.name,
        'text': text,
        'options': options,
        'correct': correct,
        'explanation': explanation,
        'points': points,
        'translation_group': translationGroup,
        'is_active': isActive,
      };
}

class Profile {
  final String id;
  final String username;
  final String? fullName;
  final String? school;
  final String? grade;
  final String role;
  final String status;
  final bool mustChangePassword;
  final Map<String, dynamic> permissions;
  final String preferredLang;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  /// UNT preparation level set by an administrator: beginner, intermediate or advanced.
  final String? untLevel;

  /// Target UNT score (0–140) set by an administrator.
  final int? targetScore;

  const Profile({
    required this.id,
    required this.username,
    required this.role,
    required this.status,
    required this.mustChangePassword,
    required this.permissions,
    required this.preferredLang,
    this.fullName,
    this.school,
    this.grade,
    this.createdAt,
    this.lastLoginAt,
    this.untLevel,
    this.targetScore,
  });

  bool get isAdmin => role == 'admin';
  bool get isActive => status == 'active';
  bool can(String permission) => isAdmin || (permissions[permission] as bool? ?? true);
  String get displayName => (fullName?.trim().isNotEmpty ?? false) ? fullName!.trim() : username;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        username: j['username'] as String,
        fullName: j['full_name'] as String?,
        school: j['school'] as String?,
        grade: j['grade'] as String?,
        role: j['role'] as String? ?? 'student',
        status: j['status'] as String? ?? 'active',
        mustChangePassword: j['must_change_password'] as bool? ?? false,
        permissions: Map<String, dynamic>.from((j['permissions'] as Map?) ?? const {}),
        preferredLang: j['preferred_lang'] as String? ?? 'kk',
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? ''),
        lastLoginAt: DateTime.tryParse(j['last_login_at']?.toString() ?? ''),
        untLevel: j['unt_level'] as String?,
        targetScore: (j['target_score'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'full_name': fullName,
        'school': school,
        'grade': grade,
        'role': role,
        'status': status,
        'must_change_password': mustChangePassword,
        'permissions': permissions,
        'preferred_lang': preferredLang,
        'created_at': createdAt?.toIso8601String(),
        'last_login_at': lastLoginAt?.toIso8601String(),
        'unt_level': untLevel,
        'target_score': targetScore,
      };
}

enum TestMode { practice, simulation, mistakes, speed, daily, custom, sheet, arena }

TestMode testModeByName(String? name) =>
    TestMode.values.firstWhere((m) => m.name == name, orElse: () => TestMode.practice);

class AnswerRecord {
  final String questionId;
  final String subjectId;
  final List<int> selected;
  final bool isCorrect;
  final int points;
  final int maxPoints;
  final int timeSeconds;

  const AnswerRecord({
    required this.questionId,
    required this.subjectId,
    required this.selected,
    required this.isCorrect,
    required this.points,
    required this.maxPoints,
    required this.timeSeconds,
  });

  Map<String, dynamic> toJson() => {
        'question_id': questionId,
        'subject_id': subjectId,
        'selected': selected,
        'is_correct': isCorrect,
        'points': points,
        'max_points': maxPoints,
        'time_seconds': timeSeconds,
      };

  factory AnswerRecord.fromJson(Map<String, dynamic> j) => AnswerRecord(
        questionId: j['question_id'] as String,
        subjectId: j['subject_id'] as String,
        selected: ((j['selected'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
        isCorrect: j['is_correct'] as bool? ?? false,
        points: (j['points'] as num?)?.toInt() ?? 0,
        maxPoints: (j['max_points'] as num?)?.toInt() ?? 1,
        timeSeconds: (j['time_seconds'] as num?)?.toInt() ?? 0,
      );
}

class SubjectScore {
  final int total;
  final int correct;
  final int score;
  final int max;
  const SubjectScore({required this.total, required this.correct, required this.score, required this.max});

  Map<String, dynamic> toJson() => {'total': total, 'correct': correct, 'score': score, 'max': max};
  factory SubjectScore.fromJson(Map<String, dynamic> j) => SubjectScore(
        total: (j['total'] as num?)?.toInt() ?? 0,
        correct: (j['correct'] as num?)?.toInt() ?? 0,
        score: (j['score'] as num?)?.toInt() ?? 0,
        max: (j['max'] as num?)?.toInt() ?? 0,
      );
}

class Attempt {
  final String id;
  final TestMode mode;
  final String lang;
  final List<String> subjectIds;
  final String? combinationId;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int durationSeconds;
  final List<AnswerRecord> answers;
  final bool synced;

  const Attempt({
    required this.id,
    required this.mode,
    required this.lang,
    required this.subjectIds,
    required this.startedAt,
    required this.finishedAt,
    required this.durationSeconds,
    required this.answers,
    this.combinationId,
    this.synced = false,
  });

  int get totalQuestions => answers.length;
  int get correctCount => answers.where((a) => a.isCorrect).length;
  int get score => answers.fold(0, (s, a) => s + a.points);
  int get maxScore => answers.fold(0, (s, a) => s + a.maxPoints);
  double get percent => maxScore == 0 ? 0 : score / maxScore;

  Map<String, SubjectScore> get perSubject {
    final out = <String, SubjectScore>{};
    for (final a in answers) {
      final s = out[a.subjectId] ?? const SubjectScore(total: 0, correct: 0, score: 0, max: 0);
      out[a.subjectId] = SubjectScore(
        total: s.total + 1,
        correct: s.correct + (a.isCorrect ? 1 : 0),
        score: s.score + a.points,
        max: s.max + a.maxPoints,
      );
    }
    return out;
  }

  Attempt copyWith({bool? synced}) => Attempt(
        id: id,
        mode: mode,
        lang: lang,
        subjectIds: subjectIds,
        combinationId: combinationId,
        startedAt: startedAt,
        finishedAt: finishedAt,
        durationSeconds: durationSeconds,
        answers: answers,
        synced: synced ?? this.synced,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode.name,
        'lang': lang,
        'subject_ids': subjectIds,
        'combination_id': combinationId,
        'started_at': startedAt.toUtc().toIso8601String(),
        'finished_at': finishedAt.toUtc().toIso8601String(),
        'duration_seconds': durationSeconds,
        'answers': answers.map((a) => a.toJson()).toList(),
        'synced': synced,
      };

  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
        id: j['id'] as String,
        mode: testModeByName(j['mode'] as String?),
        lang: j['lang'] as String? ?? 'kk',
        subjectIds: ((j['subject_ids'] as List?) ?? const []).map((e) => e.toString()).toList(),
        combinationId: j['combination_id'] as String?,
        startedAt: DateTime.parse(j['started_at'] as String).toLocal(),
        finishedAt: DateTime.parse(j['finished_at'] as String).toLocal(),
        durationSeconds: (j['duration_seconds'] as num?)?.toInt() ?? 0,
        answers: ((j['answers'] as List?) ?? const [])
            .map((a) => AnswerRecord.fromJson(Map<String, dynamic>.from(a as Map)))
            .toList(),
        synced: j['synced'] as bool? ?? false,
      );
}

class AppNotification {
  final String id;
  final Map<String, dynamic> title;
  final Map<String, dynamic> body;
  final String kind;
  final DateTime createdAt;
  final bool read;
  final bool personal;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    required this.read,
    required this.personal,
  });
}

/// A chemical element of the periodic table.
class ChemElement {
  final int z;
  final String symbol;
  final Map<String, dynamic> name;
  final String mass;

  /// True when [mass] is the mass number of the most stable isotope (radioactive elements).
  final bool massNumberOnly;
  final int period;

  /// Group 1–18, or null for the f-block (Ce–Lu, Th–Lr).
  final int? group;
  final String category;
  final String config;
  final bool configPredicted;
  final Map<String, dynamic> uses;
  final Map<String, dynamic> description;

  const ChemElement({
    required this.z,
    required this.symbol,
    required this.name,
    required this.mass,
    required this.massNumberOnly,
    required this.period,
    required this.group,
    required this.category,
    required this.config,
    required this.configPredicted,
    required this.uses,
    required this.description,
  });

  String title(String lang) => pickLang(name, lang);

  bool get isFBlock => (z >= 57 && z <= 71) || (z >= 89 && z <= 103);

  factory ChemElement.fromJson(Map<String, dynamic> j) => ChemElement(
        z: (j['z'] as num).toInt(),
        symbol: j['symbol'] as String,
        name: Map<String, dynamic>.from(j['name'] as Map),
        mass: j['mass'] as String,
        massNumberOnly: j['mass_number_only'] as bool? ?? false,
        period: (j['period'] as num).toInt(),
        group: (j['group'] as num?)?.toInt(),
        category: j['category'] as String,
        config: j['config'] as String,
        configPredicted: j['config_predicted'] as bool? ?? false,
        uses: Map<String, dynamic>.from(j['uses'] as Map),
        description: Map<String, dynamic>.from(j['description'] as Map),
      );

  /// Search by name in any language, symbol or atomic number.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (int.tryParse(q) == z) return true;
    if (symbol.toLowerCase() == q || symbol.toLowerCase().startsWith(q)) return true;
    return name.values.any((n) => n.toString().toLowerCase().contains(q));
  }
}

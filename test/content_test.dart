import 'dart:io';

import 'package:elanplair_up/l10n/strings.dart';
import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/services/content_repository.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bundled bank', () {
    late ContentRepository repo;
    setUpAll(() async {
      final dir = await Directory.systemTemp.createTemp('elanplair_test');
      repo = ContentRepository(store: LocalStore.at(dir), loadAsset: (p) => File(p).readAsString());
      await repo.init();
    });

    test('catalog has the official UNT structure', () {
      expect(repo.compulsory.map((s) => s.id).toSet(), {'history_kz', 'reading_literacy', 'math_literacy'});
      expect(repo.profile.length, 13);
      expect(repo.combinations.length, greaterThanOrEqualTo(12));
      expect(repo.examMaxScore, 140);
      expect(repo.examMinutes, 240);
      final total = repo.subjects.fold<int>(0, (a, s) => a + (s.kind == SubjectKind.compulsory ? s.untMaxPoints : 0));
      expect(total, 40);
    });

    test('every subject has real questions in every UI language', () async {
      for (final s in repo.subjects) {
        for (final lang in ['kk', 'ru', 'en']) {
          final qs = await repo.questions(s.id, lang);
          expect(qs.length, greaterThanOrEqualTo(10), reason: '${s.id}/$lang');
          for (final q in qs) {
            expect(q.options.length, greaterThanOrEqualTo(4), reason: q.id);
            expect(q.explanation, isNotEmpty, reason: q.id);
            expect(q.correct.every((c) => c >= 0 && c < q.options.length), isTrue, reason: q.id);
          }
        }
      }
    });

    test('lessons exist for subjects', () {
      expect(repo.lessons('mathematics', 'kk'), isNotEmpty);
    });
  });

  group('translations', () {
    test('every key has kk, ru and en text', () {
      for (final e in strings.entries) {
        for (final lang in ['kk', 'ru', 'en']) {
          expect(e.value[lang]?.trim().isNotEmpty ?? false, isTrue, reason: '${e.key} missing $lang');
        }
      }
    });

    test('every literal key used in the app is translated', () {
      final re = RegExp(r"""\b(?:t|tr|context\.tr)\(\s*'([a-z][a-z0-9_]*)'""");
      final missing = <String>{};
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart') || f.path.endsWith('strings.dart')) continue;
        for (final m in re.allMatches(f.readAsStringSync())) {
          if (!strings.containsKey(m.group(1))) missing.add('${m.group(1)} (${f.path})');
        }
      }
      expect(missing, isEmpty);
    });

    test('placeholders are filled', () {
      expect(const Tr('en')('err_server'), isNot('err_server'));
    });
  });
}

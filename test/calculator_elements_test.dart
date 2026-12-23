import 'dart:convert';
import 'dart:io';

import 'package:elanplair_up/l10n/strings.dart';
import 'package:elanplair_up/logic/calculator.dart';
import 'package:elanplair_up/models/models.dart';
import 'package:elanplair_up/screens/study/calculator_screen.dart';
import 'package:elanplair_up/screens/study/periodic_table_screen.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/state/app_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double ev(String s) => Calculator.evaluate(s);

Matcher throwsCalc(CalcError e) => throwsA(isA<CalcException>().having((x) => x.error, 'error', e));

const _blocks = {'s': 1, 'p': 2, 'd': 3, 'f': 4};
const _nobleZ = {'He': 2, 'Ne': 10, 'Ar': 18, 'Kr': 36, 'Xe': 54, 'Rn': 86};

int electronCount(String config) {
  var n = 0;
  for (final part in config.split(' ')) {
    final noble = RegExp(r'^\[(\w+)\]$').firstMatch(part);
    if (noble != null) {
      n += _nobleZ[noble.group(1)]!;
      continue;
    }
    final m = RegExp(r'^(\d)([spdf])(\d+)$').firstMatch(part)!;
    final count = int.parse(m.group(3)!);
    expect(count <= 4 * _blocks[m.group(2)]! - 2, isTrue, reason: part);
    n += count;
  }
  return n;
}

void main() {
  group('calculator', () {
    test('basic operations and precedence', () {
      expect(ev('2+3×4'), 14);
      expect(ev('(2+3)×4'), 20);
      expect(ev('10÷4'), 2.5);
      expect(ev('7−10'), -3);
      expect(ev('2*3/4'), 1.5);
      expect(ev('-5+2'), -3);
      expect(ev('-(2+3)'), -5);
      expect(ev('1.5+1,5'), 3);
      expect(ev('((1+2)×(3+4))'), 21);
    });

    test('percent, roots and implicit multiplication', () {
      expect(ev('50%'), 0.5);
      expect(ev('200+10%'), 220);
      expect(ev('200−10%'), 180);
      expect(ev('50%×8'), 4);
      expect(ev('√16'), 4);
      expect(ev('√(9+16)'), 5);
      expect(ev('2√9'), 6);
      expect(ev('2(3+4)'), 14);
      expect(ev('(1+1)(2+2)'), 8);
    });

    test('errors are reported safely', () {
      expect(() => ev('1÷0'), throwsCalc(CalcError.divisionByZero));
      expect(() => ev('5÷(2−2)'), throwsCalc(CalcError.divisionByZero));
      expect(() => ev('√(−4)'), throwsCalc(CalcError.negativeRoot));
      expect(() => ev('99999999×99999999'), throwsCalc(CalcError.tooLarge));
      for (final bad in ['', '2+', '×3', '(2+3', '2+3)', '1..2', '√', 'abc', '()']) {
        expect(() => ev(bad), throwsA(isA<CalcException>()), reason: bad);
      }
    });

    test('formatting', () {
      expect(Calculator.format(0.1 + 0.2), '0.3');
      expect(Calculator.format(14), '14');
      expect(Calculator.format(-0.0), '0');
      expect(Calculator.format(1 / 3), '0.3333333333');
      expect(Calculator.format(2.50), '2.5');
      expect(Calculator.autoClose('(2+(3'), '(2+(3))');
    });
  });

  group('periodic table data', () {
    final raw = jsonDecode(File('assets/study/elements.json').readAsStringSync()) as List;
    final elements = raw.map((e) => ChemElement.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    const categories = {
      'alkali', 'alkaline_earth', 'transition', 'post_transition', 'metalloid', 'nonmetal', 'halogen', //
      'noble_gas', 'lanthanide', 'actinide', 'unknown',
    };

    test('118 elements in order with unique symbols', () {
      expect(elements.length, 118);
      for (var i = 0; i < 118; i++) {
        expect(elements[i].z, i + 1);
      }
      expect(elements.map((e) => e.symbol).toSet().length, 118);
      expect(elements.first.symbol, 'H');
      expect(elements[25].symbol, 'Fe');
      expect(elements.last.symbol, 'Og');
    });

    test('every element is complete in kk, ru and en', () {
      for (final e in elements) {
        for (final lang in AppState.supportedLangs) {
          expect((e.name[lang] as String).trim(), isNotEmpty, reason: '${e.symbol} name $lang');
          expect((e.uses[lang] as String).trim(), isNotEmpty, reason: '${e.symbol} uses $lang');
          expect((e.description[lang] as String).trim(), isNotEmpty, reason: '${e.symbol} desc $lang');
        }
        expect(categories, contains(e.category), reason: e.symbol);
        expect(double.tryParse(e.mass), isNotNull, reason: e.symbol);
        expect(e.period, inInclusiveRange(1, 7));
        if (e.isFBlock && e.z != 57 && e.z != 89) {
          expect(e.group, isNull, reason: e.symbol);
        } else {
          expect(e.group, inInclusiveRange(1, 18), reason: e.symbol);
        }
        expect(electronCount(e.config), e.z, reason: '${e.symbol} ${e.config}');
        expect(e.configPredicted, e.z >= 104);
      }
    });

    test('periods, groups and masses are correct for known elements', () {
      ChemElement bySymbol(String s) => elements.firstWhere((e) => e.symbol == s);
      expect((bySymbol('Na').period, bySymbol('Na').group, bySymbol('Na').category), (3, 1, 'alkali'));
      expect((bySymbol('Cl').period, bySymbol('Cl').group, bySymbol('Cl').category), (3, 17, 'halogen'));
      expect((bySymbol('Au').period, bySymbol('Au').group), (6, 11));
      expect(bySymbol('C').mass, startsWith('12.01'));
      expect(bySymbol('O').mass, startsWith('15.99'));
      expect(bySymbol('Cu').config, '[Ar] 3d10 4s1');
      expect(bySymbol('Tc').massNumberOnly, isTrue);
      // Every (period, group) cell holds at most one main-table element.
      final cells = elements.where((e) => e.group != null && !e.isFBlock).map((e) => (e.period, e.group));
      expect(cells.toSet().length, cells.length);
    });

    test('search by name in any language, symbol or number', () {
      final fe = elements[25];
      expect(fe.matches('fe'), isTrue);
      expect(fe.matches('26'), isTrue);
      expect(fe.matches('iron'), isTrue);
      expect(fe.matches('железо'), isTrue);
      expect(fe.matches('темір'), isTrue);
      expect(fe.matches('gold'), isFalse);
    });

    test('category keys are translated', () {
      for (final c in categories) {
        for (final lang in AppState.supportedLangs) {
          expect(strings['cat_$c']?[lang], isNotNull, reason: 'cat_$c $lang');
        }
      }
      expect(elementCategoryColors.keys.toSet(), categories);
    });
  });

  group('widgets', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      // The asset cache keeps futures from earlier tests; start each test fresh.
      rootBundle.clear();
    });

    Future<AppState> signedIn(WidgetTester tester, String lang) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final state = AppState();
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('elanplair_tools');
        await state.init(localStore: LocalStore.at(dir));
        await state.setupAdmin('Head_Admin', 'Strong2026');
      });
      state.lang = lang;
      return state;
    }

    Widget host(AppState state, Widget child) => AppScope(
      state: state,
      child: MaterialApp(home: child),
    );

    Future<void> press(WidgetTester tester, String keys) async {
      for (final k in keys.split(' ')) {
        await tester.tap(find.byKey(ValueKey(k == 'del' ? 'calc_delete' : 'calc_$k')));
        await tester.pump();
      }
    }

    String text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

    for (final lang in AppState.supportedLangs) {
      testWidgets('calculator keypad ($lang)', (tester) async {
        final state = await signedIn(tester, lang);
        await tester.pumpWidget(host(state, const CalculatorScreen()));
        await tester.pump();
        expect(find.text(Tr(lang)('calculator')), findsOneWidget);

        await press(tester, '2 + 3 × 4 =');
        expect(text(tester, 'calc_result'), '= 14');

        await press(tester, 'AC 1 ÷ 0 =');
        expect(text(tester, 'calc_error'), Tr(lang)('calc_err_div_zero'));

        await press(tester, 'AC 9 9 del 5 + 5 =');
        expect(text(tester, 'calc_result'), '= 100');

        await press(tester, 'AC √ ( 1 6 ) =');
        expect(text(tester, 'calc_result'), '= 4');

        await press(tester, 'AC 2 0 0 + 1 0 % =');
        expect(text(tester, 'calc_result'), '= 220');
        expect(state.study!.calcHistory.length, 4);
        expect(tester.takeException(), isNull);
        state.dispose();
      });

      testWidgets('periodic table renders, searches and opens an element ($lang)', (tester) async {
        final state = await signedIn(tester, lang);
        await tester.pumpWidget(host(state, const PeriodicTableScreen()));
        for (var i = 0; i < 50 && find.byKey(const ValueKey('element_1')).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pump();
        }
        expect(find.byKey(const ValueKey('element_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('element_118'), skipOffstage: false), findsOneWidget);

        await tester.enterText(find.byKey(const ValueKey('element_search')), '26');
        await tester.pump();
        final row = find.byKey(const ValueKey('element_row_26'));
        await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('element_info')), findsOneWidget);
        expect(find.text(Tr(lang)('electron_config')), findsOneWidget);
        expect(find.textContaining('[Ar] 3d6 4s2'), findsOneWidget);
        expect(tester.takeException(), isNull);
        state.dispose();
      });
    }
  });
}

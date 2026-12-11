import 'dart:io';

import 'package:elanplair_up/screens/auth/login_screen.dart';
import 'package:elanplair_up/screens/auth/request_account_screen.dart';
import 'package:elanplair_up/screens/study/study_hub_screen.dart';
import 'package:elanplair_up/services/local_store.dart';
import 'package:elanplair_up/state/app_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget host(AppState state, Widget child) => AppScope(
  state: state,
  child: MaterialApp(home: child),
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  for (final lang in AppState.supportedLangs) {
    testWidgets('login screen offers "Request an account" ($lang)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final state = AppState()..lang = lang;
      await tester.pumpWidget(host(state, const LoginScreen()));
      await tester.pump();
      expect(find.byKey(const ValueKey('request_account_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('request form renders ($lang)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final state = AppState()..lang = lang;
      await tester.pumpWidget(host(state, const RequestAccountScreen()));
      await tester.pump();
      expect(find.byType(TextFormField), findsNWidgets(8));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('study tools hub opens every tool for a signed-in student', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = AppState();
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('elanplair_widgets');
      await state.init(localStore: LocalStore.at(dir));
      await state.setupAdmin('Head_Admin', 'Strong2026');
    });
    await tester.pumpWidget(host(state, const StudyHubScreen()));
    await tester.pump();
    final tools = StudyHubScreen.tools();
    expect(tools.length, 19); // + adaptive / 50-50 are also practice options, 21 features in total
    for (final tool in tools) {
      final tile = find.byKey(ValueKey('tool_${tool.key}'));
      await tester.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(tile);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull, reason: tool.key);
      Navigator.of(tester.element(find.byType(StudyHubScreen, skipOffstage: false))).pop();
      await tester.pump(const Duration(milliseconds: 400));
    }
    state.dispose();
  });
}

import 'package:elanplair_up/main.dart';
import 'package:elanplair_up/screens/auth/change_password_screen.dart';
import 'package:elanplair_up/screens/auth/login_screen.dart';
import 'package:elanplair_up/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(AppState state, Widget child) => AppScope(
      state: state,
      child: MaterialApp(home: child),
    );

void main() {
  testWidgets('app shows the splash screen while starting', (tester) async {
    await tester.pumpWidget(ElanplairApp(state: AppState()));
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  for (final lang in AppState.supportedLangs) {
    testWidgets('login screen renders ($lang)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final state = AppState()..lang = lang;
      await tester.pumpWidget(host(state, const LoginScreen()));
      await tester.pump();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  test('password rules', () {
    expect(ChangePasswordRules.problem('short1'), 'err_PASSWORD_LENGTH');
    expect(ChangePasswordRules.problem('longpassword'), 'err_PASSWORD_WEAK');
    expect(ChangePasswordRules.problem('Secure2026'), isNull);
  });
}

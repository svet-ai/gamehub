import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'l10n/strings.dart';
import 'screens/auth/change_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/setup_admin_screen.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = AppState();
  runApp(ElanplairApp(state: state));
  await state.init();
}

class ElanplairApp extends StatelessWidget {
  const ElanplairApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'ELANPLAIR-UP',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          darkTheme: buildTheme(),
          themeMode: ThemeMode.dark,
          locale: Locale(state.lang),
          supportedLocales: const [Locale('kk'), Locale('ru'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const RootGate(),
        ),
      ),
    );
  }
}

/// Decides what to show: splash, login, forced password change, or the app.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final Widget child;
    if (!state.ready) {
      child = const SplashScreen();
    } else if (!state.loggedIn && state.needsSetup) {
      child = const SetupAdminScreen();
    } else if (!state.loggedIn) {
      child = const LoginScreen();
    } else if (state.profile!.mustChangePassword) {
      child = const ChangePasswordScreen(forced: true);
    } else {
      child = const MainShell();
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child));
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandLogo(size: 88),
            const SizedBox(height: 18),
            const BrandTitle(),
            const SizedBox(height: 28),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(height: 12),
            Text(context.tr('loading'), style: const TextStyle(color: AppColors.textDim)),
          ]),
        ),
      ),
    );
  }
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: [BoxShadow(color: AppColors.purple.withValues(alpha: 0.6), blurRadius: 30)],
        ),
        child: Icon(Icons.school_rounded, color: Colors.white, size: size * 0.6),
      );
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.fontSize = 30});
  final double fontSize;

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const LinearGradient(colors: [Colors.white, AppColors.violet, AppColors.cyan]).createShader(r),
        child: Text('ELANPLAIR-UP',
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, color: Colors.white)),
      );
}

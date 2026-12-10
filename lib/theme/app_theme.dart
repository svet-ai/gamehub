import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// ELANPLAIR-UP visual identity: dark navy, purple and electric-blue gradients, glass surfaces.
class AppColors {
  static const navy = Color(0xFF070B24);
  static const navy2 = Color(0xFF0E1440);
  static const surface = Color(0xFF151B4D);
  static const purple = Color(0xFF7B3FF2);
  static const violet = Color(0xFF9D6BFF);
  static const blue = Color(0xFF2F7BFF);
  static const cyan = Color(0xFF3DD9FF);
  static const success = Color(0xFF2BD67B);
  static const danger = Color(0xFFFF5C7A);
  static const warning = Color(0xFFFFC145);
  static const gold = Color(0xFFFFC94D);
  static const text = Color(0xFFF3F4FF);
  static const textDim = Color(0xFFA9AEDB);
  static const glass = Color(0x1AFFFFFF);
  static const glassBorder = Color(0x33FFFFFF);

  static const primaryGradient = LinearGradient(
    colors: [purple, blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const backgroundGradient = LinearGradient(
    colors: [Color(0xFF0A0F33), navy, Color(0xFF120A3A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.purple,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.violet,
    secondary: AppColors.cyan,
    surface: AppColors.navy2,
    error: AppColors.danger,
    onSurface: AppColors.text,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.navy,
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text).copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
          titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glass,
      labelStyle: const TextStyle(color: AppColors.textDim),
      hintStyle: const TextStyle(color: AppColors.textDim),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.violet, width: 1.5),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.glass,
      selectedColor: AppColors.purple,
      side: const BorderSide(color: AppColors.glassBorder),
      labelStyle: const TextStyle(color: AppColors.text),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.surface),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.navy2),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xE60B1033),
      indicatorColor: AppColors.purple.withValues(alpha: 0.35),
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, color: AppColors.textDim)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}

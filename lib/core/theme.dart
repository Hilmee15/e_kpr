import 'package:flutter/material.dart';

/// Warna aplikasi: permukaan putih, aksen pink, tinta biru gelap.
/// Semua warna teks mencapai kontras minimal 4,5:1 di atas putih dan latar halaman.
class Ek {
  Ek._();

  static const bg = Color(0xFFF5F6F8);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1A2029);
  static const ink2 = Color(0xFF66707B);
  static const line = Color(0xFFE7EAEE);

  static const pink = Color(0xFFD62E7A);
  static const pinkSoft = Color(0xFFFCE7F0);
  static const pinkInk = Color(0xFFA81F5C);

  static const navy = Color(0xFF17233B);
  static const ok = Color(0xFF177A4C);
  static const warn = Color(0xFF9A5B00);
  static const bad = Color(0xFFC9332C);

  static const radius = 16.0;
}

ThemeData buildTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  OutlineInputBorder fieldBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: color, width: width),
      );
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(999)),
  );
  const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w800);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

  return base.copyWith(
    scaffoldBackgroundColor: Ek.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: Ek.pink,
      onPrimary: Colors.white,
      secondary: Ek.pink,
      surface: Ek.surface,
      error: Ek.bad,
    ),
    textTheme: base.textTheme.apply(bodyColor: Ek.ink, displayColor: Ek.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Ek.bg,
      foregroundColor: Ek.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Ek.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Ek.pink,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 44),
        padding: buttonPadding,
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Ek.ink,
        side: const BorderSide(color: Ek.line),
        minimumSize: const Size(48, 44),
        padding: buttonPadding,
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Ek.pinkInk,
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Ek.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: Ek.ink2,
      ),
      errorStyle: const TextStyle(fontSize: 11.5, color: Ek.bad),
      enabledBorder: fieldBorder(Ek.line, 1.3),
      focusedBorder: fieldBorder(Ek.pink, 1.6),
      errorBorder: fieldBorder(Ek.bad, 1.3),
      focusedErrorBorder: fieldBorder(Ek.bad, 1.6),
    ),
    dividerTheme: const DividerThemeData(
      color: Ek.line,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Ek.ink,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 13),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Ek.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Ek.radius),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Ek.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
  );
}

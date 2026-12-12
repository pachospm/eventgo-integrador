import 'package:flutter/material.dart';

abstract final class InkColors {
  static const purple = Color(0xff6545d9),
      dark = Color(0xff4527a8),
      light = Color(0xff9274f0),
      tint = Color(0xffeee8ff),
      canvas = Color(0xfff7f7fc),
      text = Color(0xff19172b),
      muted = Color(0xff666477),
      outline = Color(0xffe2e0ec),
      error = Color(0xffba253f),
      green = Color(0xff16754b),
      mint = Color(0xffa2ffdf);
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [dark, purple, light],
    stops: [0, .72, 1],
  );
}

TextStyle titleStyle(double size, {Color color = InkColors.text}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  height: 1.2,
  fontWeight: FontWeight.w800,
  letterSpacing: -size * .035,
  color: color,
);

ThemeData get eventTheme {
  const scheme = ColorScheme.light(
    primary: InkColors.purple,
    primaryContainer: InkColors.tint,
    secondary: InkColors.dark,
    surface: Colors.white,
    onSurface: InkColors.text,
    onSurfaceVariant: InkColors.muted,
    outlineVariant: InkColors.outline,
    error: InkColors.error,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
  );
  OutlineInputBorder border(Color c, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: c, width: width),
  );
  return base.copyWith(
    scaffoldBackgroundColor: InkColors.canvas,
    textTheme: base.textTheme.copyWith(
      headlineMedium: titleStyle(29),
      titleLarge: titleStyle(21),
      titleMedium: titleStyle(17),
      bodySmall: const TextStyle(fontSize: 13, color: InkColors.muted),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      hintStyle: const TextStyle(color: InkColors.muted, fontSize: 15),
      prefixIconColor: InkColors.muted,
      suffixIconColor: InkColors.muted,
      enabledBorder: border(InkColors.outline),
      border: border(InkColors.outline),
      errorBorder: border(InkColors.error),
      focusedBorder: border(InkColors.purple, 2),
      focusedErrorBorder: border(InkColors.error, 2),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(80, 56),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: InkColors.outline),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      selectedColor: InkColors.purple,
      side: const BorderSide(color: InkColors.outline),
      shape: const StadiumBorder(),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: InkColors.tint,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      backgroundColor: InkColors.text,
    ),
  );
}

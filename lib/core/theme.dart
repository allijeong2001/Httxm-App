import 'package:flutter/material.dart';

/// 视觉风格：Instagram 式极简。黑白灰为主，大量留白，无彩色渐变。
class AppTheme {
  AppTheme._();

  static const Color _ink = Color(0xFF111111);
  static const Color _paper = Color(0xFFFFFFFF);
  static const Color _muted = Color(0xFF8E8E93);
  static const Color _line = Color(0xFFEFEFF0);
  static const Color _bubbleIncoming = Color(0xFFF2F2F7);
  static const Color _bubbleOutgoing = Color(0xFF111111);

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: _paper,
      colorScheme: const ColorScheme.light(
        primary: _ink,
        onPrimary: _paper,
        surface: _paper,
        onSurface: _ink,
        outline: _line,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _paper,
        foregroundColor: _ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: _ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: _ink, size: 22),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: _ink,
        displayColor: _ink,
      ),
      dividerTheme: const DividerThemeData(color: _line, thickness: 1),
      iconTheme: const IconThemeData(color: _ink),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F7F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _ink, width: 1),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _ink,
          foregroundColor: _paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: _paper,
        selectedItemColor: _ink,
        unselectedItemColor: _muted,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  // 供组件复用的色值
  static const Color ink = _ink;
  static const Color paper = _paper;
  static const Color muted = _muted;
  static const Color line = _line;
  static const Color bubbleIncoming = _bubbleIncoming;
  static const Color bubbleOutgoing = _bubbleOutgoing;
}

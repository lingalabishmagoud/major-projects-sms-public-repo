import 'package:flutter/material.dart';

class AppTheme {
  // Student Palette (Trustworthy Blue)
  static const Color studentPrimary = Color(0xFF2563EB); // Royal Blue
  static const Color studentSecondary = Color(0xFF60A5FA); // Light Blue
  static const LinearGradient studentGradient = LinearGradient(
    colors: [Color(0xFF1E40AF), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Teacher Palette (Growth Green)
  static const Color teacherPrimary = Color(0xFF059669); // Emerald
  static const Color teacherSecondary = Color(0xFF34D399); // Light Emerald
  static const LinearGradient teacherGradient = LinearGradient(
    colors: [Color(0xFF047857), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Admin Palette (Executive Purple)
  static const Color adminPrimary = Color(0xFF7C3AED); // Violet
  static const Color adminSecondary = Color(0xFFA78BFA); // Light Violet
  static const LinearGradient adminGradient = LinearGradient(
    colors: [Color(0xFF5B21B6), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Color backgroundLight = Color(0xFFF8FAFC); // Slate 50
  static const Color textDark = Color(0xFF1E293B); // Slate 800
  static const Color textLight = Color(0xFF64748B); // Slate 500

  // Text Styles
  static const TextStyle displayLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textDark,
    letterSpacing: -0.5,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textDark,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 16,
    color: textLight,
  );

  // Input Decoration Theme
  static InputDecoration inputDecoration(Color primaryColor, {String? hintText, IconData? prefixIcon}) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      hintText: hintText,
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Colors.grey.shade400) : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 2),
      ),
    );
  }
}

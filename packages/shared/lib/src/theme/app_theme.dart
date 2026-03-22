import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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

  // Admin Palette (Cyber/Command Center Theme)
  static const Color adminPrimary = Color(0xFF00E5FF); // Electric Cyan
  static const Color adminSecondary = Color(0xFFFFD700); // Gold Accent
  static const LinearGradient adminGradient = LinearGradient(
    colors: [Color(0xFF0A192F), Color(0xFF112240)], // Midnight Navy to Deep Navy
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Color backgroundLight = Color(0xFFF8FAFC); // Slate 50
  static const Color backgroundDark = Color(0xFF0F172A); // Slate 900
  
  static const Color textDark = Color(0xFF1E293B); // Slate 800
  static const Color textLight = Color(0xFF64748B); // Slate 500
  static const Color textWhite = Color(0xFFF8FAFC); // Slate 50
  static const Color textGrey = Color(0xFF94A3B8); // Slate 400

  // Neon Cyber Palette
  static const Color neonCyan = Color(0xFF00E5FF);
  static const Color neonPurple = Color(0xFFD500F9);
  static const Color neonPink = Color(0xFFFF4081);
  static const Color neonGreen = Color(0xFF00E676);

  // Text Styles
  static TextStyle get displayLarge => GoogleFonts.lexend(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: textWhite,
    letterSpacing: -1.0,
  );

  static TextStyle get titleLarge => GoogleFonts.lexend(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textWhite,
  );

  static TextStyle get bodyMedium => GoogleFonts.lexend(
    fontSize: 16,
    color: textGrey,
  );
  
  static TextStyle get labelSmall => GoogleFonts.lexend(
    fontSize: 12,
    color: textGrey,
    fontWeight: FontWeight.w500,
  );

  // Input Decoration Theme
  static InputDecoration inputDecoration(Color primaryColor, {String? hintText, IconData? prefixIcon}) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.white54),
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Colors.white54) : null,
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
        borderSide: BorderSide(color: primaryColor, width: 2),
      ),
    );
  }
}

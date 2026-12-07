import 'package:flutter/material.dart';

class AppColors {
  // Brand / Accent Blue
  static const Color primary = Color(0xFF2563EB); // Vibrant Royal Blue
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFFDBEAFE);
  static const Color secondary = Color(0xFF0EA5E9); // Sky Blue Accent

  // Backgrounds & Surface (Light Theme)
  static const Color backgroundLight = Color(0xFFF8FAFC); // Clean Slate-50
  static const Color surfaceLight = Colors.white;
  static const Color cardLight = Colors.white;
  static const Color borderLight = Color(0xFFE2E8F0);

  // Backgrounds & Surface (Dark Theme)
  static const Color backgroundDark = Color(0xFF0F172A); // Deep Slate-900
  static const Color surfaceDark = Color(0xFF1E293B);    // Slate-800
  static const Color cardDark = Color(0xFF1E293B);
  static const Color borderDark = Color(0xFF334155);

  // Typography
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textMutedLight = Color(0xFF94A3B8);

  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textMutedDark = Color(0xFF64748B);

  // Status Colors
  static const Color statusPending = Color(0xFF64748B);   // Slate Gray
  static const Color statusOngoing = Color(0xFF2563EB);   // Blue
  static const Color statusCompleted = Color(0xFF10B981); // Emerald Green
  static const Color statusOverdue = Color(0xFFEF4444);   // Crimson Red

  // Priority Colors
  static const Color priorityLow = Color(0xFF10B981);    // Emerald
  static const Color priorityMedium = Color(0xFFF59E0B); // Amber
  static const Color priorityHigh = Color(0xFFEF4444);   // Crimson

  // Category Colors
  static const Color categoryAssignment = Color(0xFF6366F1); // Indigo
  static const Color categoryProject = Color(0xFF8B5CF6);    // Purple
  static const Color categoryQuiz = Color(0xFFEC4899);       // Pink
  static const Color categoryExam = Color(0xFFF97316);       // Orange
  static const Color categoryOther = Color(0xFF14B8A6);      // Teal
}

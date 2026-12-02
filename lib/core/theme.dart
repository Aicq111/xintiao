// ============================================================
// 薪跳 · 主题系统（4 主题色 × 深浅外观，小组件共享同一套 Token）
// ============================================================
import 'package:flutter/material.dart';

class AppTheme {
  static const accentNames = [
    '翡翠绿',
    '财富金',
    '天空蓝',
    '中国红',
    '紫气东来',
    '玫瑰金',
    '青碧',
    '铂金银',
  ];

  static const accents = [
    Color(0xFF34D399),
    Color(0xFFFFC107),
    Color(0xFF60A5FA),
    Color(0xFFF87171),
    Color(0xFFB388FF),
    Color(0xFFF2A6C4),
    Color(0xFF2DD4BF),
    Color(0xFFC9D3E4),
  ];

  static const darkBgs = [
    Color(0xFF0E2419),
    Color(0xFF241D06),
    Color(0xFF0C1C30),
    Color(0xFF2C0F13),
    Color(0xFF1A1130),
    Color(0xFF290F1E),
    Color(0xFF07201F),
    Color(0xFF131820),
  ];

  // 固定浅色：背景统一中性白，主题色只用于强调位（数字/按钮/高亮）
  static const lightBgs = [
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
    Color(0xFFF8FAFC),
  ];

  static ThemeData build(int accentIdx, Brightness brightness) {
    final accent = accents[accentIdx];
    final dark = brightness == Brightness.dark;
    // 关键：直接用原色，不用 fromSeed 自动调灰（fromSeed 会把鲜艳色淡化）
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      secondary: accent,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? darkBgs[accentIdx] : lightBgs[accentIdx],
    );
  }
}

/// 通用配色助手（页面里用，避免依赖 ThemeData 内部卡片色版本差异）
class C {
  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

  static Color card(BuildContext c) =>
      isDark(c) ? const Color(0xFF2E3C55) : Colors.white;

  static Color line(BuildContext c) =>
      isDark(c) ? const Color(0xFF40527A) : const Color(0xFFE3E9F2);

  static Color dim(BuildContext c) =>
      isDark(c) ? const Color(0xFFB4C8E0) : const Color(0xFF64748B);

  static Color gold(BuildContext c) =>
      isDark(c) ? const Color(0xFFFFD700) : const Color(0xFFD9A800);

  static Color blue(BuildContext c) =>
      isDark(c) ? const Color(0xFF60A5FA) : const Color(0xFF2F6FDE);

  static Color red(BuildContext c) =>
      isDark(c) ? const Color(0xFFF87171) : const Color(0xFFDC2626);

  static Color goldDim(BuildContext c) =>
      isDark(c) ? const Color(0x24FFD700) : const Color(0xFFFFF4D6);

  static Color blueDim(BuildContext c) =>
      isDark(c) ? const Color(0x2660A5FA) : const Color(0xFFE3EDFB);

  static Color redDim(BuildContext c) =>
      isDark(c) ? const Color(0x24F87171) : const Color(0xFFFBE2E2);

  static Color accentDim(BuildContext c) =>
      Theme.of(c).colorScheme.primary.withAlpha(isDark(c) ? 34 : 36);
}

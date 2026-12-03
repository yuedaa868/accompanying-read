import 'package:flutter/material.dart';

/// Material 3 主题：与原型一致，色板由 seed 生成，所有组件用 Flutter 默认参数。
class AppTheme {
  static const seed = Color(0xFF6750A4); // deepPurple，与原型一致

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      );
}

import 'package:flutter/material.dart';

// Vue版のCSS変数と同じ配色にしている
class AppColors {
  static const paper = Color(0xFFF6F1E7);
  static const ink = Color(0xFF241F1B);
  static const inkSoft = Color(0xFF6E6255);
  static const line = Color(0xFFE1D5C0);
  static const indigo = Color(0xFF2B4A63);
  static const indigoSoft = Color(0xFFDCE7EE);
  static const gold = Color(0xFFA9782F);
  // 朱色（スタート画面の筆の丸・「枚方宿」の印）
  static const shu = Color(0xFFB8402F);
  static const indigoDeep = Color(0xFF1F3550);
}

// 筆文字が入っていない端末でも、明朝の太字で和の雰囲気を出す（スタート画面・スタンプ獲得画面など）
const minchoStyle = TextStyle(
  fontFamily: 'Hiragino Mincho ProN',
  fontFamilyFallback: ['Yu Mincho', 'Noto Serif JP', 'serif'],
  fontWeight: FontWeight.w900,
  color: AppColors.ink,
);

final appTheme = ThemeData(
  // アプリ全体の文字は、角ばった太い書体「Reggae One」（ないときは、しっぽり明朝 → 端末の明朝）。
  // 長い文章（クイズの問題文・宿場印の説明・情報の扱いについて）は、それぞれの画面で明朝にしている
  fontFamily: 'Reggae One',
  fontFamilyFallback: const ['Shippori Mincho', 'Hiragino Mincho ProN', 'Yu Mincho', 'Noto Serif JP', 'serif'],
  scaffoldBackgroundColor: AppColors.paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.indigo,
    surface: AppColors.paper,
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
  ),
  // ボタンは丸めずに、角を少しだけ丸めた四角にそろえる（QR読取・クイズの「ヒント」などと同じ形）
  filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: _buttonShape)),
  outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: _buttonShape)),
  useMaterial3: true,
);

final _buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

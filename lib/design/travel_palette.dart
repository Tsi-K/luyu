import 'package:flutter/material.dart';

/// 「南洋手帖 · Jalan-Jalan Lvyu」装饰色：只用于娘惹花砖、街屋百叶窗、
/// 邮戳与节庆点缀，不承载正文语义，不替代 AppPalette 的可读性对比。
class TravelPalette {
  const TravelPalette._();

  static const Color rose = Color(0xFFC1494B);
  static const Color turmeric = Color(0xFFD99A2B);
  static const Color kopi = Color(0xFF6F4A32);
  static const Color roseDark = Color(0xFFF08A8C);
  static const Color turmericDark = Color(0xFFEFC76B);
  static const Color kopiDark = Color(0xFFC99B78);

  static Color roseFor(Brightness brightness) =>
      brightness == Brightness.dark ? roseDark : rose;
  static Color turmericFor(Brightness brightness) =>
      brightness == Brightness.dark ? turmericDark : turmeric;
  static Color kopiFor(Brightness brightness) =>
      brightness == Brightness.dark ? kopiDark : kopi;
}

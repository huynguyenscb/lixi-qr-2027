import 'package:flutter/material.dart';

enum TetPatternStyle { lanterns, maiBlossom, daoBlossom, royalGold, fireworks, minimalist }

class TetTemplate {
  const TetTemplate({
    required this.id,
    required this.name,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.patternStyle,
    required this.textColor,
  });

  final String id;
  final String name;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final TetPatternStyle patternStyle;
  final Color textColor;

  static const List<TetTemplate> builtIns = [
    TetTemplate(
      id: 'red_royal',
      name: 'Đỏ Hoàng Kim',
      primaryColor: Color(0xFF8E0E17),
      secondaryColor: Color(0xFFC62828),
      accentColor: Color(0xFFF8C846),
      patternStyle: TetPatternStyle.royalGold,
      textColor: Color(0xFFFFE082),
    ),
    TetTemplate(
      id: 'mai_vang',
      name: 'Mai Vàng Miền Nam',
      primaryColor: Color(0xFFB71C1C),
      secondaryColor: Color(0xFF7F0000),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.maiBlossom,
      textColor: Color(0xFFFFF8E1),
    ),
    TetTemplate(
      id: 'dao_hong',
      name: 'Đào Hồng Miền Bắc',
      primaryColor: Color(0xFF880E4F),
      secondaryColor: Color(0xFFD81B60),
      accentColor: Color(0xFFF8BBD0),
      patternStyle: TetPatternStyle.daoBlossom,
      textColor: Color(0xFFFFF3E0),
    ),
    TetTemplate(
      id: 'lantern_night',
      name: 'Đêm Hội Lồng Đèn',
      primaryColor: Color(0xFF3E0E14),
      secondaryColor: Color(0xFF9A1B23),
      accentColor: Color(0xFFFFB74D),
      patternStyle: TetPatternStyle.lanterns,
      textColor: Color(0xFFFFE0B2),
    ),
    TetTemplate(
      id: 'fireworks_2027',
      name: 'Giao Thừa 2027',
      primaryColor: Color(0xFF1A0E2E),
      secondaryColor: Color(0xFF6A1B4D),
      accentColor: Color(0xFFFFD54F),
      patternStyle: TetPatternStyle.fireworks,
      textColor: Color(0xFFFFF59D),
    ),
    TetTemplate(
      id: 'cream_minimal',
      name: 'Kem Tối Giản',
      primaryColor: Color(0xFFFFF8E7),
      secondaryColor: Color(0xFFF5E6C8),
      accentColor: Color(0xFFC62828),
      patternStyle: TetPatternStyle.minimalist,
      textColor: Color(0xFF8E0E17),
    ),
    TetTemplate(
      id: 'emerald_jade',
      name: 'Ngọc Lục Bảo',
      primaryColor: Color(0xFF0A3D2E),
      secondaryColor: Color(0xFF146B4F),
      accentColor: Color(0xFFF8C846),
      patternStyle: TetPatternStyle.royalGold,
      textColor: Color(0xFFFFE082),
    ),
    TetTemplate(
      id: 'gold_fortune',
      name: 'Vàng Tài Lộc',
      primaryColor: Color(0xFF7B4A00),
      secondaryColor: Color(0xFFC78612),
      accentColor: Color(0xFFFFF3B0),
      patternStyle: TetPatternStyle.maiBlossom,
      textColor: Color(0xFFFFFFFF),
    ),
  ];

  static TetTemplate byId(String id) {
    return builtIns.firstWhere(
      (t) => t.id == id,
      orElse: () => builtIns.first,
    );
  }
}

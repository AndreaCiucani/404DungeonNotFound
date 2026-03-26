import 'package:flutter/material.dart';

class DNFTheme {
  // Colori principali
  static const Color background = Color(0xFF120C08);
  static const Color surface = Color(0xFF1E1209);
  static const Color surfaceLight = Color(0xFF2A1A0E);
  static const Color cardBg = Color(0xFF251510);
  static const Color panelBg = Color(0xFF1A0E08);

  // Bordi e decorazioni
  static const Color borderDark = Color(0xFF3D2010);
  static const Color borderGold = Color(0xFF8B6914);
  static const Color borderLight = Color(0xFF5C3A1E);
  static const Color divider = Color(0xFF3D2010);

  // Testo
  static const Color textPrimary = Color(0xFFF5E6CC);
  static const Color textSecondary = Color(0xFFAA8866);
  static const Color textMuted = Color(0xFF6B4D32);
  static const Color textGold = Color(0xFFD4A843);
  static const Color textHighlight = Color(0xFFFFCC66);

  // Accenti e UI
  static const Color accentGold = Color(0xFFD4A843);
  static const Color accentRed = Color(0xFFB83232);
  static const Color accentBlue = Color(0xFF4472A8);
  static const Color accentGreen = Color(0xFF4A8C4A);
  static const Color accentPurple = Color(0xFF7B4A9C);
  static const Color buttonRed = Color(0xFF8B1A1A);
  static const Color buttonRedHover = Color(0xFFAA2222);

  // HP e Mana bars
  static const Color hpHigh = Color(0xFF4CAF50);
  static const Color hpMed = Color(0xFFFFC107);
  static const Color hpLow = Color(0xFFF44336);
  static const Color manaColor = Color(0xFF5B8DD9);
  static const Color xpColor = Color(0xFFD4A843);

  // Chat message colors
  static const Color chatPlayer = Color(0xFF2A1A0E);
  static const Color chatPlayerBorder = Color(0xFF8B6914);
  static const Color chatMaster = Color(0xFF1A1025);
  static const Color chatMasterBorder = Color(0xFF4A2D6B);
  static const Color chatCombat = Color(0xFF1A0A0A);
  static const Color chatCombatBorder = Color(0xFF8B1A1A);
  static const Color chatSystem = Color(0xFF0A1A10);
  static const Color chatSystemBorder = Color(0xFF2A6B3A);
  static const Color chatLevelUp = Color(0xFF1A1500);
  static const Color chatLevelUpBorder = Color(0xFFD4A843);

  // Gradients
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFD4A843), Color(0xFF8B6914)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF2A1A0E), Color(0xFF120C08)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static BoxDecoration get panelDecoration => BoxDecoration(
    color: panelBg,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: borderGold, width: 1.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.5),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );

  static BoxDecoration get cardDecoration => BoxDecoration(
    color: cardBg,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: borderDark, width: 1),
  );

  static BoxDecoration get statBoxDecoration => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: borderDark, width: 1),
  );
}
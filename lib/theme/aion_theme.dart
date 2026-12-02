import 'package:material_ui/material_ui.dart';

class AionColors {
  static const background = Color(0xFF0B0F19);
  static const card = Color(0xFF151C2C);
  static const dialog = Color(0xFF111827);
  static const accent = Color(0xFF38BDF8);
  static const palettes = <Color>[
    Color(0xFF38BDF8), // Midnight Cyan
    Color(0xFFA855F7), // Neon Violet
    Color(0xFF10B981), // Emerald Handheld
    Color(0xFFF43F5E), // Crimson Arcade
  ];
  static const paletteNames = [
    'Midnight Cyan',
    'Neon Violet',
    'Emerald Handheld',
    'Crimson Arcade',
  ];
}

ThemeData buildAionTheme({
  Color accent = AionColors.accent,
  bool oled = false,
}) {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: oled ? Colors.black : AionColors.background,
    colorScheme: base.colorScheme.copyWith(primary: accent, secondary: accent),
    dialogTheme: const DialogThemeData(backgroundColor: AionColors.dialog),
    listTileTheme: const ListTileThemeData(tileColor: AionColors.card),
  );
}

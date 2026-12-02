import 'package:material_ui/material_ui.dart';

/// Surface colors that vary per theme. Access via `context.aion`.
@immutable
class AionSurfaces extends ThemeExtension<AionSurfaces> {
  final Color background;
  final Color card;
  final Color cardAlt;
  final Color dialog;

  const AionSurfaces({
    required this.background,
    required this.card,
    required this.cardAlt,
    required this.dialog,
  });

  @override
  AionSurfaces copyWith({
    Color? background,
    Color? card,
    Color? cardAlt,
    Color? dialog,
  }) => AionSurfaces(
    background: background ?? this.background,
    card: card ?? this.card,
    cardAlt: cardAlt ?? this.cardAlt,
    dialog: dialog ?? this.dialog,
  );

  @override
  AionSurfaces lerp(ThemeExtension<AionSurfaces>? other, double t) {
    if (other is! AionSurfaces) return this;
    return AionSurfaces(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardAlt: Color.lerp(cardAlt, other.cardAlt, t)!,
      dialog: Color.lerp(dialog, other.dialog, t)!,
    );
  }
}

extension AionThemeContext on BuildContext {
  AionSurfaces get aion =>
      Theme.of(this).extension<AionSurfaces>() ?? AionThemes.midnight.surfaces;
}

/// A named base theme (surface colors). The accent color is chosen separately.
class AionThemeOption {
  final String id;
  final String name;
  final AionSurfaces surfaces;
  const AionThemeOption(this.id, this.name, this.surfaces);
}

class AionThemes {
  static const midnight = AionThemeOption(
    'midnight',
    'Midnight',
    AionSurfaces(
      background: Color(0xFF0B0F19),
      card: Color(0xFF151C2C),
      cardAlt: Color(0xFF1B2335),
      dialog: Color(0xFF111827),
    ),
  );
  static const oled = AionThemeOption(
    'oled',
    'OLED Black',
    AionSurfaces(
      background: Color(0xFF000000),
      card: Color(0xFF0D0D0F),
      cardAlt: Color(0xFF16161A),
      dialog: Color(0xFF08080A),
    ),
  );
  static const slate = AionThemeOption(
    'slate',
    'Slate',
    AionSurfaces(
      background: Color(0xFF161A1F),
      card: Color(0xFF212730),
      cardAlt: Color(0xFF2A313C),
      dialog: Color(0xFF1C2128),
    ),
  );
  static const plum = AionThemeOption(
    'plum',
    'Plum',
    AionSurfaces(
      background: Color(0xFF130E1C),
      card: Color(0xFF1E1730),
      cardAlt: Color(0xFF281F3E),
      dialog: Color(0xFF181226),
    ),
  );
  static const forest = AionThemeOption(
    'forest',
    'Forest',
    AionSurfaces(
      background: Color(0xFF0A130F),
      card: Color(0xFF13211A),
      cardAlt: Color(0xFF1A2D23),
      dialog: Color(0xFF0F1A14),
    ),
  );

  static const all = <AionThemeOption>[midnight, oled, slate, plum, forest];

  static AionThemeOption byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => midnight);
}

class AionColors {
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
  AionThemeOption theme = AionThemes.midnight,
}) {
  final s = theme.surfaces;
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: s.background,
    canvasColor: s.background,
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      secondary: accent,
      surface: s.background,
      surfaceContainer: s.card,
      surfaceContainerHigh: s.cardAlt,
    ),
    cardColor: s.card,
    dialogTheme: DialogThemeData(backgroundColor: s.dialog),
    listTileTheme: ListTileThemeData(tileColor: s.card),
    textTheme: _withHeadingFont(base.textTheme),
    extensions: [s],
  );
}

/// Headings use the shared Promethean Works serif; body text stays default.
TextTheme _withHeadingFont(TextTheme t) {
  TextStyle? h(TextStyle? x) =>
      x?.copyWith(fontFamily: 'LibreBaskerville', fontWeight: FontWeight.w700);
  return t.copyWith(
    displayLarge: h(t.displayLarge),
    displayMedium: h(t.displayMedium),
    displaySmall: h(t.displaySmall),
    headlineLarge: h(t.headlineLarge),
    headlineMedium: h(t.headlineMedium),
    headlineSmall: h(t.headlineSmall),
    titleLarge: h(t.titleLarge),
  );
}

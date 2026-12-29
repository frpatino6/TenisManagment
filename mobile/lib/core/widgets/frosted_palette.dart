import 'package:flutter/material.dart';

/// Colors for content drawn on frosted glass. Light glass uses dark inks and
/// dark glass uses light inks, keeping a contrast of at least 4.5:1.
class FrostedInk {
  final Color ink;
  final Color accent;
  final Color danger;
  final Color well;

  const FrostedInk({
    required this.ink,
    required this.accent,
    required this.danger,
    required this.well,
  });

  static const FrostedInk light = FrostedInk(
    ink: Color(0xFF07140E),
    accent: Color(0xFF05331D),
    danger: Color(0xFF66000D),
    well: Color(0x66FFFFFF),
  );

  static const FrostedInk dark = FrostedInk(
    ink: Color(0xFFF2FBF6),
    accent: Color(0xFFB8F5D0),
    danger: Color(0xFFFFB4AB),
    well: Color(0x14FFFFFF),
  );

  static FrostedInk of(BuildContext context) {
    final palette = FrostedPalette.of(context);
    return Theme.of(context).brightness == Brightness.dark
        ? palette.dark
        : palette.light;
  }
}

/// Tone of the frosted surfaces for one user role.
class FrostedPalette {
  final List<Color> lightBackground;
  final List<Color> darkBackground;
  final Color darkGlass;
  final FrostedInk light;
  final FrostedInk dark;

  const FrostedPalette({
    required this.lightBackground,
    required this.darkBackground,
    required this.darkGlass,
    required this.light,
    required this.dark,
  });

  static const FrostedPalette student = FrostedPalette(
    lightBackground: [Color(0xFFCDEBD8), Color(0xFF7FBF9A), Color(0xFF2F7D57)],
    darkBackground: [Color(0xFF0B3D2A), Color(0xFF07251A), Color(0xFF14523A)],
    darkGlass: Color(0xFF0A1F16),
    light: FrostedInk.light,
    dark: FrostedInk.dark,
  );

  static const FrostedPalette professor = FrostedPalette(
    lightBackground: [Color(0xFFCFE4E9), Color(0xFF83B0BC), Color(0xFF326675)],
    darkBackground: [Color(0xFF0C353F), Color(0xFF072027), Color(0xFF164754)],
    darkGlass: Color(0xFF0A1C22),
    light: FrostedInk(
      ink: Color(0xFF071217),
      accent: Color(0xFF052E3B),
      danger: Color(0xFF66000D),
      well: Color(0x66FFFFFF),
    ),
    dark: FrostedInk(
      ink: Color(0xFFF2F9FB),
      accent: Color(0xFFB5E6F2),
      danger: Color(0xFFFFB4AB),
      well: Color(0x14FFFFFF),
    ),
  );

  static const FrostedPalette admin = FrostedPalette(
    lightBackground: [Color(0xFFEBDDD2), Color(0xFFC19F8A), Color(0xFF82563F)],
    darkBackground: [Color(0xFF3F271B), Color(0xFF26180F), Color(0xFF553626)],
    darkGlass: Color(0xFF21140D),
    light: FrostedInk(
      ink: Color(0xFF17100B),
      accent: Color(0xFF45200A),
      danger: Color(0xFF66000D),
      well: Color(0x66FFFFFF),
    ),
    dark: FrostedInk(
      ink: Color(0xFFFBF6F2),
      accent: Color(0xFFF5D3B8),
      danger: Color(0xFFFFB4AB),
      well: Color(0x14FFFFFF),
    ),
  );

  static const FrostedPalette owner = FrostedPalette(
    lightBackground: [Color(0xFFD6DCE7), Color(0xFF94A1B8), Color(0xFF465572)],
    darkBackground: [Color(0xFF1D273A), Color(0xFF111825), Color(0xFF2C3850)],
    darkGlass: Color(0xFF111723),
    light: FrostedInk(
      ink: Color(0xFF0B0F18),
      accent: Color(0xFF172950),
      danger: Color(0xFF66000D),
      well: Color(0x66FFFFFF),
    ),
    dark: FrostedInk(
      ink: Color(0xFFF4F6FB),
      accent: Color(0xFFC6D6F7),
      danger: Color(0xFFFFB4AB),
      well: Color(0x14FFFFFF),
    ),
  );

  static FrostedPalette of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_FrostedPaletteTheme>()
            ?.palette ??
        student;
  }
}

/// Applies a [FrostedPalette] to a subtree and paints its background behind
/// [child]. Dialogs and bottom sheets opened from below keep the palette.
class FrostedScope extends StatelessWidget {
  final FrostedPalette palette;
  final Widget child;

  const FrostedScope({super.key, required this.palette, required this.child});

  @override
  Widget build(BuildContext context) {
    return _FrostedPaletteTheme(
      palette: palette,
      child: Stack(
        fit: StackFit.expand,
        children: [const FrostedBackground(), child],
      ),
    );
  }
}

class _FrostedPaletteTheme extends InheritedTheme {
  final FrostedPalette palette;

  const _FrostedPaletteTheme({required this.palette, required super.child});

  @override
  Widget wrap(BuildContext context, Widget child) {
    return _FrostedPaletteTheme(palette: palette, child: child);
  }

  @override
  bool updateShouldNotify(_FrostedPaletteTheme oldWidget) =>
      oldWidget.palette != palette;
}

/// Full-screen soft gradient behind the frosted panels.
class FrostedBackground extends StatelessWidget {
  const FrostedBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = FrostedPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark ? palette.darkBackground : palette.lightBackground,
        ),
      ),
      child: const SizedBox.expand(),
    );
  }
}

import 'dart:ui';

import 'package:flutter/material.dart';

import 'frosted_palette.dart';

export 'frosted_palette.dart';

/// Floating glass surface. Inner elements must not blur again.
/// Set [grouped] to false when the panel overlaps other panels.
class FrostedPanel extends StatelessWidget {
  static const double minFillAlpha = 0.65;
  static const double maxFillAlpha = 0.70;
  static const double darkTopFillAlpha = 0.60;
  static const double darkBottomFillAlpha = 0.50;
  static const double blurSigma = 28;
  static const double saturation = 1.3;
  static const double buttonTintAlpha = 0.10;
  static const double darkButtonTintAlpha = 0.18;
  static const double darkButtonNeutralAlpha = 0.08;

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final bool grouped;

  const FrostedPanel({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.grouped = true,
  });

  static ImageFilter get filter {
    const s = saturation;
    const r = 0.2126 * (1 - s);
    const g = 0.7152 * (1 - s);
    const b = 0.0722 * (1 - s);
    return ImageFilter.compose(
      outer: const ColorFilter.matrix(<double>[
        r + s, g, b, 0, 0, //
        r, g + s, b, 0, 0, //
        r, g, b + s, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      inner: ImageFilter.blur(
        sigmaX: blurSigma,
        sigmaY: blurSigma,
        tileMode: TileMode.mirror,
      ),
    );
  }

  static ButtonStyle buttonStyle(
    BuildContext context, {
    bool emphasized = false,
    Color? foreground,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = FrostedInk.of(context);
    final tintColor = foreground ?? ink.accent;
    return OutlinedButton.styleFrom(
      foregroundColor: tintColor,
      backgroundColor: emphasized
          ? ink.accent.withValues(
              alpha: isDark ? darkButtonTintAlpha : buttonTintAlpha,
            )
          : Colors.white.withValues(
              alpha: isDark ? darkButtonNeutralAlpha : 0.35,
            ),
      side: BorderSide(
        color: tintColor.withValues(alpha: emphasized ? 0.55 : 0.25),
      ),
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  ThemeData _inkTheme(ThemeData base, FrostedPalette palette, bool isDark) {
    final ink = isDark ? palette.dark : palette.light;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: ink.accent,
        onPrimary: isDark ? palette.light.accent : Colors.white,
        surface: isDark ? palette.darkGlass : Colors.white,
        onSurface: ink.ink,
        onSurfaceVariant: ink.ink,
        error: ink.danger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: ink.ink,
        displayColor: ink.ink,
      ),
      iconTheme: base.iconTheme.copyWith(color: ink.ink),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink.ink),
      ),
      listTileTheme: ListTileThemeData(textColor: ink.ink, iconColor: ink.ink),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = FrostedPalette.of(context);
    final theme = _inkTheme(Theme.of(context), palette, isDark);
    final fill = isDark ? palette.darkGlass : Colors.white;
    final topAlpha = isDark ? darkTopFillAlpha : maxFillAlpha;
    final bottomAlpha = isDark ? darkBottomFillAlpha : minFillAlpha;
    final highlightAlpha = isDark ? 0.35 : 1.0;
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.8),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            fill.withValues(alpha: topAlpha),
            fill.withValues(alpha: bottomAlpha),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Material(
            type: MaterialType.transparency,
            child: Theme(
              data: theme,
              child: IconTheme(
                data: theme.iconTheme,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
          Positioned(
            top: 1,
            left: 20,
            right: 20,
            height: 1,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0),
                      Colors.white.withValues(alpha: highlightAlpha),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: margin,
      child: CustomPaint(
        painter: _OuterShadowPainter(borderRadius),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: grouped
              ? BackdropFilter.grouped(filter: filter, child: surface)
              : BackdropFilter(filter: filter, child: surface),
        ),
      ),
    );
  }
}

/// Soft drop shadow painted only outside the panel, so it never darkens
/// the glass.
class _OuterShadowPainter extends CustomPainter {
  final BorderRadius borderRadius;

  const _OuterShadowPainter(this.borderRadius);

  @override
  void paint(Canvas canvas, Size size) {
    final panel = borderRadius.toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(80))
        ..addRRect(panel),
    );
    canvas.drawRRect(
      panel.shift(const Offset(0, 10)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}

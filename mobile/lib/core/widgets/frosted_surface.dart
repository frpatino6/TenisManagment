import 'package:flutter/material.dart';

import 'frosted_panel.dart';
import 'frosted_theme.dart';

/// Glass-looking surface without backdrop blur, cheap enough for lists and
/// forms. [theme] replaces the default [frostedTheme] of its content.
class FrostedSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final ThemeData? theme;

  const FrostedSurface({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.onTap,
    this.theme,
  });

  static BoxDecoration decorationOf(
    BuildContext context,
    BorderRadius borderRadius,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? FrostedPalette.of(context).darkGlass : Colors.white;
    final topAlpha = isDark
        ? FrostedPanel.darkTopFillAlpha
        : FrostedPanel.maxFillAlpha;
    final bottomAlpha = isDark
        ? FrostedPanel.darkBottomFillAlpha
        : FrostedPanel.minFillAlpha;
    return BoxDecoration(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = FrostedPalette.of(context);
    final data = theme ?? frostedTheme(Theme.of(context), palette);
    final highlightAlpha = isDark ? 0.35 : 1.0;
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: content,
        ),
      );
    }

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: decorationOf(context, borderRadius),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Material(
              type: MaterialType.transparency,
              child: Theme(
                data: data,
                child: IconTheme(
                  data: data.iconTheme,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: data.colorScheme.onSurface),
                    child: content,
                  ),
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
      ),
    );
  }
}

import 'dart:ui';

import 'package:flutter/material.dart';

/// Translucent layered-glass surface. A [blur] of zero skips the
/// [BackdropFilter], which keeps repeated items cheap to render.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final Color? tint;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  const GlassPanel({
    super.key,
    required this.child,
    this.blur = 0,
    this.opacity = 0.6,
    this.tint,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final base =
        tint ??
        (isDark
            ? colorScheme.surfaceContainerHighest
            : colorScheme.surfaceContainerLowest);
    final edge = isDark
        ? colorScheme.onSurface.withValues(alpha: 0.16)
        : colorScheme.surfaceContainerLowest.withValues(alpha: 0.85);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(color: edge),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            base.withValues(alpha: opacity),
            base.withValues(alpha: opacity * 0.7),
          ],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );

    if (blur > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: surface,
      );
    }

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: isDark ? 0.35 : 0.1),
              blurRadius: 24,
              offset: const Offset(0, 10),
              blurStyle: BlurStyle.outer,
            ),
          ],
        ),
        child: ClipRRect(borderRadius: borderRadius, child: surface),
      ),
    );
  }
}

/// Gradient backdrop with soft color orbs that gives glass panels depth.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final strength = isDark ? 0.45 : 0.35;

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                colorScheme.primary.withValues(alpha: 0.14),
                colorScheme.surface,
              ),
              colorScheme.surface,
              Color.alphaBlend(
                colorScheme.tertiary.withValues(alpha: 0.14),
                colorScheme.surface,
              ),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 40,
              right: -100,
              child: _orb(colorScheme.primary, 320, strength),
            ),
            Positioned(
              top: 300,
              left: -140,
              child: _orb(colorScheme.tertiary, 340, strength),
            ),
            Positioned(
              bottom: -80,
              right: -90,
              child: _orb(colorScheme.secondary, 300, strength),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orb(Color color, double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

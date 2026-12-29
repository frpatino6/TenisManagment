import 'dart:math';

import 'package:flutter/material.dart';

/// Keeps the hue of a status or chart series color while making it readable on
/// light and dark glass.
Color statusTone(BuildContext context, Color color) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness(
        isDark ? max(hsl.lightness, 0.75) : min(hsl.lightness, 0.24),
      )
      .toColor();
}

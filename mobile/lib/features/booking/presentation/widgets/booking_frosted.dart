import 'package:flutter/material.dart';

import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/frosted_theme.dart';

Color bookingErrorColor(BuildContext context, FrostedPalette palette) {
  return frostedTheme(Theme.of(context), palette).colorScheme.error;
}

/// Glass backing for headings that would otherwise sit on the gradient.
class BookingSectionTitle extends StatelessWidget {
  final Widget child;

  const BookingSectionTitle({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FrostedSurface(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        child: child,
      ),
    );
  }
}

/// Centered glass panel for empty, error and missing tenant states.
class BookingStatePanel extends StatelessWidget {
  final Widget child;

  const BookingStatePanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FrostedSurface(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}

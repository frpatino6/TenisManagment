import 'package:flutter/material.dart';

import '../../../../core/widgets/frosted_scaffold.dart';

/// Shade of a status color that stays readable on light and dark glass.
Color tenantStatusTone(BuildContext context, MaterialColor color) {
  return Theme.of(context).brightness == Brightness.dark
      ? color.shade200
      : color.shade900;
}

/// Glass backing for headings that would otherwise sit on the gradient.
class TenantSectionTitle extends StatelessWidget {
  final Widget child;

  const TenantSectionTitle({super.key, required this.child});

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

/// Centered glass panel for loading, empty and error states.
class TenantStatePanel extends StatelessWidget {
  final Widget child;

  const TenantStatePanel({super.key, required this.child});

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

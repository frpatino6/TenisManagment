import 'package:flutter/material.dart';

import 'frosted_surface.dart';

/// Single centered glass card that scrolls when its content does not fit.
/// [builder] receives a context that already has the frosted theme.
class FrostedCardLayout extends StatelessWidget {
  final WidgetBuilder builder;

  const FrostedCardLayout({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FrostedSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

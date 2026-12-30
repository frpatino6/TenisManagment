import 'package:flutter/material.dart';

import 'frosted_palette.dart';
import 'frosted_theme.dart';

/// Applies the frosted theme of [palette] to a dialog, whatever context opened
/// it.
class FrostedDialogTheme extends StatelessWidget {
  final FrostedPalette palette;
  final Widget child;

  const FrostedDialogTheme({
    super.key,
    required this.palette,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(data: frostedTheme(Theme.of(context), palette), child: child);
  }
}

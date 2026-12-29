import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'frosted_palette.dart';
import 'frosted_palette_provider.dart';
import 'frosted_theme.dart';

export 'frosted_palette.dart';
export 'frosted_surface.dart';

/// Scaffold for secondary screens. Without [palette] the tone follows the
/// user's role. The frosted theme reaches descendants only, so open dialogs,
/// sheets and theme lookups from a context below this widget.
class FrostedScaffold extends ConsumerWidget {
  final FrostedPalette? palette;
  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool showAppBar;

  const FrostedScaffold({
    super.key,
    this.palette,
    this.title,
    this.leading,
    this.actions,
    this.bottom,
    required this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.showAppBar = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FrostedPalette tone = palette ?? ref.watch(frostedPaletteProvider);
    final theme = frostedTheme(Theme.of(context), tone);

    return FrostedScope(
      palette: tone,
      child: Theme(
        data: theme,
        child: BackdropGroup(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: showAppBar
                ? AppBar(
                    title: title,
                    leading: leading,
                    actions: actions,
                    bottom: bottom,
                  )
                : null,
            body: body,
            floatingActionButton: floatingActionButton,
            floatingActionButtonLocation: floatingActionButtonLocation,
            bottomNavigationBar: bottomNavigationBar,
          ),
        ),
      ),
    );
  }
}

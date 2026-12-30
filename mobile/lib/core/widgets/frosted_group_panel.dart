import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import 'frosted_panel.dart';

/// One glass panel per group, with its header inside. Children must not add
/// their own glass.
class FrostedGroupPanel extends StatelessWidget {
  const FrostedGroupPanel({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.trailing,
    this.detail,
    this.detailSemanticsLabel,
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;
  final Widget? trailing;
  final String? detail;

  /// When set, [detail] is a small muted text on the title baseline, announced
  /// with this label.
  final String? detailSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    return FrostedPanel(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: _buildHeader(context),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ink = FrostedInk.of(context);
    final heading = Semantics(
      container: true,
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: ink.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final titled = icon == null
        ? heading
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: ink.danger),
              const Gap(8),
              Flexible(child: heading),
            ],
          );
    if (detail != null) {
      return Row(
        children: [
          Expanded(
            child: detailSemanticsLabel == null
                ? Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      titled,
                      Text(
                        detail!,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: ink.ink),
                      ),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(child: titled),
                      const Gap(6),
                      Text(
                        detail!,
                        semanticsLabel: detailSemanticsLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ink.ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
          ),
          ?trailing,
        ],
      );
    }
    if (trailing == null) return titled;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [titled, trailing!],
    );
  }
}

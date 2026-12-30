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
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;
  final Widget? trailing;
  final String? detail;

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
            child: Wrap(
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

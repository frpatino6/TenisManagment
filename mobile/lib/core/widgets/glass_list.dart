import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

import 'frosted_group_panel.dart';
import 'frosted_surface.dart';

const _divider = Divider(height: 1, indent: 16, endIndent: 16);

List<Widget> _divided(List<Widget> rows) => [
  for (var i = 0; i < rows.length; i++) ...[if (i > 0) _divider, rows[i]],
];

/// Glass panel with title and counter around a short list of rows.
class GlassListGroup extends StatelessWidget {
  const GlassListGroup({
    super.key,
    required this.title,
    required this.rows,
    this.detail,
  });

  final String title;
  final String? detail;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return FrostedGroupPanel(
      title: title,
      detail: detail,
      children: _divided(rows),
    );
  }
}

/// Untitled glass panel around a short list of rows.
class GlassListPanel extends StatelessWidget {
  const GlassListPanel({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return FrostedSurface(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _divided(rows),
      ),
    );
  }
}

/// Lazy version of [GlassListPanel] for long or paginated lists.
class GlassSliverList extends StatelessWidget {
  const GlassSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
    this.title,
    this.detail,
  });

  final String? title;
  final String? detail;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: DecoratedSliver(
        decoration: FrostedSurface.decorationOf(
          context,
          const BorderRadius.all(Radius.circular(20)),
        ),
        sliver: SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          sliver: SliverMainAxisGroup(
            slivers: [
              if (title != null) SliverToBoxAdapter(child: _header(context)),
              SliverList.separated(
                itemCount: itemCount,
                separatorBuilder: (context, index) => _divider,
                itemBuilder: (context, index) => Material(
                  type: MaterialType.transparency,
                  child: itemBuilder(context, index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(
              title!,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (detail != null) Text(detail!, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// List row with a leading block, texts, value, status and an optional action.
/// With large text the leading block and the value move into a single column.
class GlassListRow extends StatelessWidget {
  const GlassListRow({
    super.key,
    required this.leading,
    required this.title,
    this.headline,
    this.subtitles = const [],
    this.value,
    this.valueColor,
    this.status,
    this.onTap,
    this.onTapHint = 'ver detalle',
    this.actionLabel,
    this.actionSemanticsLabel,
    this.onAction,
    this.actionColor,
    this.trailing,
    this.textColor,
  });

  static const double _largeTextScale = 1.3;

  static bool isLargeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) / 14 > _largeTextScale;

  final Widget leading;
  final Widget? headline;
  final String title;
  final List<String> subtitles;
  final String? value;
  final Color? valueColor;
  final Widget? status;
  final VoidCallback? onTap;
  final String onTapHint;
  final String? actionLabel;
  final String? actionSemanticsLabel;
  final VoidCallback? onAction;
  final Color? actionColor;
  final Widget? trailing;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final large = isLargeText(context);
    final amount = value == null
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              value!,
              maxLines: 1,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor ?? theme.colorScheme.primary,
              ),
            ),
          );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?headline,
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        for (final subtitle in subtitles)
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(color: textColor),
          ),
        if (status != null) ...[const Gap(4), status!],
        if (large && amount != null) ...[const Gap(4), amount],
      ],
    );

    final content = MergeSemantics(
      child: Semantics(
        button: onTap != null,
        onTapHint: onTap == null ? null : onTapHint,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: large
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [leading, const Gap(8), details],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 56 * textScale, child: leading),
                        const Gap(12),
                        Expanded(child: details),
                        if (amount != null) ...[
                          const Gap(8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 130),
                            child: amount,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trailing == null)
          content
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: content),
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 4),
                child: trailing,
              ),
            ],
          ),
        if (onAction != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: actionColor ?? theme.colorScheme.error,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(actionLabel!, semanticsLabel: actionSemanticsLabel),
              ),
            ),
          ),
      ],
    );
  }
}

class GlassListDateBlock extends StatelessWidget {
  const GlassListDateBlock({super.key, required this.date, this.filled});

  final DateTime date;
  final bool? filled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final String? relative = day == DateTime(now.year, now.month, now.day)
        ? 'Hoy'
        : day == DateTime(now.year, now.month, now.day + 1)
        ? 'Mañana'
        : null;
    final weekday = DateFormat('EEE', 'es').format(date).replaceAll('.', '');
    final shortWeekday =
        relative ?? '${weekday[0].toUpperCase()}${weekday.substring(1)}';
    final month = DateFormat('MMM', 'es').format(date).replaceAll('.', '');
    final year = date.year == now.year ? '' : ' ${date.year}';
    final isFilled = filled ?? relative != null;
    final color = isFilled
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    final small = theme.textTheme.labelMedium?.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
    );
    final full = DateFormat('EEEE d MMMM', 'es').format(date);

    return Semantics(
      label: '${relative == null ? '' : '$relative, '}$full$year',
      excludeSemantics: true,
      child: _LeadingBox(
        color: isFilled ? theme.colorScheme.primary : null,
        outlined: filled == false,
        child: GlassListRow.isLargeText(context)
            ? Text('$shortWeekday ${date.day} $month$year', style: small)
            : SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(shortWeekday, style: small),
                    ),
                    Text(
                      '${date.day}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(month, style: small),
                    if (year.isNotEmpty) Text(year.trim(), style: small),
                  ],
                ),
              ),
      ),
    );
  }
}

class GlassListTimeBlock extends StatelessWidget {
  const GlassListTimeBlock({super.key, required this.time});

  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Text(
      time,
      style: theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    );

    return _LeadingBox(
      child: GlassListRow.isLargeText(context)
          ? text
          : SizedBox(
              width: double.infinity,
              height: 40,
              child: FittedBox(fit: BoxFit.scaleDown, child: text),
            ),
    );
  }
}

class GlassListIconBlock extends StatelessWidget {
  const GlassListIconBlock({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _LeadingBox(
      child: SizedBox.square(dimension: 40, child: Icon(icon, size: 24)),
    );
  }
}

class GlassListAvatarBlock extends StatelessWidget {
  const GlassListAvatarBlock({
    super.key,
    required this.initials,
    this.muted = false,
  });

  final String initials;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ExcludeSemantics(
      child: _LeadingBox(
        color: muted ? null : theme.colorScheme.primaryContainer,
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initials,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: muted
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LeadingBox extends StatelessWidget {
  const _LeadingBox({required this.child, this.color, this.outlined = false});

  final Widget child;
  final Color? color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: outlined ? null : color ?? onSurface.withValues(alpha: 0.08),
          border: outlined
              ? Border.all(color: onSurface.withValues(alpha: 0.4))
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: child,
        ),
      ),
    );
  }
}

class GlassListStatus extends StatelessWidget {
  const GlassListStatus({
    super.key,
    required this.icon,
    required this.label,
    this.isError = false,
    this.tagColor,
  });

  final IconData icon;
  final String label;
  final bool isError;

  /// When set, the status is drawn as a small tag in this color.
  final Color? tagColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        tagColor ??
        (isError ? theme.colorScheme.error : theme.colorScheme.onSurface);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const Gap(4),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    if (tagColor == null) return content;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: content,
      ),
    );
  }
}

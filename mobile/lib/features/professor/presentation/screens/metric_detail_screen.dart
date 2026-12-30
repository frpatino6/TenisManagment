import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../domain/models/analytics_metric.dart';
import '../widgets/metric_detail_widget.dart';
import '../widgets/status_tone.dart';

class MetricDetailScreen extends StatelessWidget {
  final AnalyticsMetric metric;

  const MetricDetailScreen({super.key, required this.metric});

  @override
  Widget build(BuildContext context) {
    return FrostedScaffold(
      title: FittedBox(fit: BoxFit.scaleDown, child: Text(metric.title)),
      body: Builder(
        builder: (context) => NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(child: _buildMetricHeader(context)),
          ],
          body: MetricDetailWidget(metric: metric),
        ),
      ),
    );
  }

  Widget _buildMetricHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color cardColor;
    try {
      cardColor = Color(int.parse(metric.color.replaceFirst('#', '0xFF')));
    } catch (e) {
      cardColor = colorScheme.primary;
    }

    cardColor = statusTone(context, cardColor);
    final changeColor = statusTone(
      context,
      metric.isPositive ? Colors.green : Colors.red,
    );

    return FrostedSurface(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getMetricIcon(metric.icon),
                  color: cardColor,
                  size: 24,
                ),
              ),
              const Gap(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metric.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (metric.subtitle != null) ...[
                      const Gap(4),
                      Text(
                        metric.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Gap(20),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Valor Actual',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const Gap(4),
                    Text(
                      CurrencyUtils.formatAmountsInText(metric.value),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                if (metric.change != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: changeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          metric.isPositive
                              ? Icons.trending_up
                              : Icons.trending_down,
                          size: 16,
                          color: changeColor,
                        ),
                        const Gap(4),
                        Text(
                          metric.change!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: changeColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getMetricIcon(String iconName) {
    switch (iconName) {
      case 'money':
        return Icons.attach_money;
      case 'bookings':
        return Icons.calendar_today;
      case 'students':
        return Icons.people;
      case 'occupancy':
        return Icons.analytics;
      default:
        return Icons.analytics;
    }
  }
}

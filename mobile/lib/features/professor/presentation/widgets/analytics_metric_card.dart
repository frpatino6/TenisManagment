import 'package:flutter/material.dart';
import '../../domain/models/analytics_metric.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/glass_list.dart';

class AnalyticsMetricCard extends StatelessWidget {
  final AnalyticsMetric metric;
  final VoidCallback? onTap;

  const AnalyticsMetricCard({super.key, required this.metric, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassListRow(
      leading: GlassListIconBlock(icon: _getIconData(metric.icon)),
      title: metric.title,
      subtitles: [?metric.subtitle],
      value: CurrencyUtils.formatAmountsInText(metric.value),
      status: metric.change == null
          ? null
          : GlassListStatus(
              icon: metric.isPositive ? Icons.trending_up : Icons.trending_down,
              label: metric.change!,
              isError: !metric.isPositive,
            ),
      onTap: onTap,
    );
  }

  static IconData _getIconData(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'money':
      case 'revenue':
        return Icons.attach_money;
      case 'bookings':
      case 'classes':
        return Icons.school;
      case 'students':
        return Icons.people;
      case 'schedule':
      case 'occupancy':
        return Icons.schedule;
      case 'growth':
        return Icons.trending_up;
      case 'decline':
        return Icons.trending_down;
      default:
        return Icons.analytics;
    }
  }
}

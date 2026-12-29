import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../domain/models/owner_models.dart';
import '../providers/owner_panel_providers.dart';
import 'panel_states.dart';

String formatMoney(num value) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}\$$buffer';
}

class MetricsTab extends ConsumerWidget {
  const MetricsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(ownerMetricsProvider);

    return metrics.when(
      loading: () => const PanelLoading(),
      error: (error, _) => PanelError(
        message: panelErrorMessage(error),
        onRetry: () => ref.invalidate(ownerMetricsProvider),
      ),
      data: (OwnerMetrics data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MetricCard(
            key: const Key('metric_collected'),
            label: 'Cobrado',
            value: formatMoney(data.collected),
            icon: Icons.payments_outlined,
          ),
          const SizedBox(height: 12),
          _MetricCard(
            key: const Key('metric_pending'),
            label: 'Pendiente',
            value: formatMoney(data.pending),
            icon: Icons.hourglass_empty,
          ),
          const SizedBox(height: 12),
          _MetricCard(
            key: const Key('metric_tenants'),
            label: 'Clubes activos',
            value: '${data.activeTenants} de ${data.totalTenants}',
            icon: Icons.store_outlined,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = FrostedInk.of(context);
    return FrostedPanel(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, size: 32, color: ink.accent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: ink.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: ink.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

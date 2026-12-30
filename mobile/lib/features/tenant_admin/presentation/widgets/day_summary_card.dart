import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/card_rows.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../professor/presentation/widgets/large_text.dart';
import '../../domain/models/day_summary_model.dart';
import '../providers/tenant_admin_provider.dart';

/// Vuelve a pedir el resumen cada vez que su pantalla regresa al frente.
class DaySummaryCard extends ConsumerStatefulWidget {
  const DaySummaryCard({super.key});

  @override
  ConsumerState<DaySummaryCard> createState() => _DaySummaryCardState();
}

class _DaySummaryCardState extends ConsumerState<DaySummaryCard> {
  bool _wasCurrent = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if (isCurrent && !_wasCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(daySummaryProvider);
      });
    }
    _wasCurrent = isCurrent;
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(daySummaryProvider);

    return FrostedPanel(
      padding: const EdgeInsets.all(16),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Resumen de hoy',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              summaryAsync.when(
                skipLoadingOnRefresh: !summaryAsync.hasError,
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, stackTrace) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No se pudo cargar el resumen de hoy',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => ref.invalidate(daySummaryProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                      style: FrostedPanel.buttonStyle(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ],
                ),
                data: (summary) => _SummaryGrid(summary: summary),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final DaySummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final singleColumn =
        isLargeText(context) || MediaQuery.sizeOf(context).width < 360;

    return CardRows(
      columns: singleColumn ? 1 : 2,
      children: [
        _SummaryItem(
          label: 'Reservas de hoy',
          value: summary.totalBookings.toString(),
        ),
        _SummaryItem(
          label: 'Confirmadas',
          value: summary.confirmedBookings.toString(),
        ),
        _SummaryItem(
          label: 'Por confirmar',
          value: summary.pendingBookings.toString(),
        ),
        _SummaryItem(
          label: 'Cobrado',
          value: CurrencyUtils.format(summary.collected.toDouble()),
        ),
        _SummaryItem(
          label: 'Por cobrar',
          value: CurrencyUtils.format(summary.receivable.toDouble()),
        ),
        _SummaryItem(
          label: 'Saldo a favor',
          value: CurrencyUtils.format(summary.studentCredit.toDouble()),
        ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

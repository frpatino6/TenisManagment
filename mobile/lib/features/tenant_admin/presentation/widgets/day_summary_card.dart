import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/action_tile_grid.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../professor/presentation/widgets/large_text.dart';
import '../../../professor/presentation/widgets/schedule_status_colors.dart';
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
                data: (summary) => _SummaryBody(summary: summary),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryBody extends ConsumerWidget {
  const _SummaryBody({required this.summary});

  final DaySummaryModel summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ScheduleStatusColors.of(context);
    final pending = summary.pendingBookings;
    final receivable = summary.receivable.toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(summary: summary),
        const Gap(12),
        if (pending > 0)
          _StatusRow(
            icon: Icons.pending_actions,
            label: _count(
              pending,
              'reserva por confirmar',
              'reservas por confirmar',
            ),
            color: colors.blocked,
            onTap: () => _openPendingBookings(context, ref),
          ),
        if (pending > 0 && receivable > 0) const Gap(8),
        if (receivable > 0)
          _StatusRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Por cobrar ${CurrencyUtils.format(receivable)}',
            color: colors.blocked,
            onTap: () => context.push('/tenant-admin-home/reports/debts'),
          ),
        if (pending <= 0 && receivable <= 0)
          _StatusRow(
            icon: Icons.check_circle,
            label: 'Todo al día',
            color: colors.available,
          ),
        const Divider(height: 25),
        _StudentCredit(amount: summary.studentCredit.toDouble()),
      ],
    );
  }

  String _count(int value, String one, String many) =>
      '$value ${value == 1 ? one : many}';

  Future<void> _openPendingBookings(BuildContext context, WidgetRef ref) async {
    final filter = ref.read(bookingStatusFilterProvider.notifier);
    final previous = ref.read(bookingStatusFilterProvider);
    filter.set('pending');
    ref.read(bookingPageProvider.notifier).setPage(1);
    await context.push('/tenant-admin-home/bookings');
    filter.set(previous);
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.summary});

  final DaySummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = summary.totalBookings;
    final confirmed = summary.confirmedBookings;
    final icon = FrostedIconWell(
      icon: Icons.payments_outlined,
      color: FrostedInk.of(context).accent,
      size: 44,
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cobrado hoy', style: theme.textTheme.labelLarge),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            CurrencyUtils.format(summary.collected.toDouble()),
            maxLines: 1,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '$total ${total == 1 ? 'reserva' : 'reservas'} hoy'
          '${confirmed == 0 ? '' : ' · $confirmed ${confirmed == 1 ? 'confirmada' : 'confirmadas'}'}',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );

    return MergeSemantics(
      child: isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [icon, const Gap(8), texts],
            )
          : Row(
              children: [
                icon,
                const Gap(12),
                Expanded(child: texts),
              ],
            ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.brightness == Brightness.dark
        ? FrostedPalette.of(context).darkGlass
        : Colors.white;

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(12),
          color: Color.alphaBlend(
            color.withValues(alpha: ScheduleStatusColors.tintAlpha),
            base,
          ).withValues(alpha: ScheduleStatusColors.fillAlpha),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: color, width: 5),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: color),
                  const Gap(10),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right, size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentCredit extends StatelessWidget {
  const _StudentCredit({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
    );

    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text('Saldo a favor de alumnos', style: style),
          Text(
            CurrencyUtils.format(amount),
            style: style?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/club_time.dart';
import '../../../../core/utils/friendly_error_message.dart';
import 'large_text.dart';
import '../providers/professor_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/utils/currency_utils.dart';

class EarningsWidget extends ConsumerWidget {
  const EarningsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final earningsAsync = ref.watch(earningsStatsProvider);

    return earningsAsync.when(
      data: (earningsData) {
        final monthlyEarnings = (earningsData['monthlyEarnings'] ?? 0.0)
            .toDouble();
        final weeklyEarnings = (earningsData['weeklyEarnings'] ?? 0.0)
            .toDouble();
        final totalEarnings = (earningsData['totalEarnings'] ?? 0.0).toDouble();
        final pendingMonthly = (earningsData['pendingMonthlyEarnings'] ?? 0.0)
            .toDouble();
        final pendingWeekly = (earningsData['pendingWeeklyEarnings'] ?? 0.0)
            .toDouble();
        final pendingTotal = (earningsData['pendingTotalEarnings'] ?? 0.0)
            .toDouble();
        final classesThisMonth = earningsData['classesThisMonth'] ?? 0;
        final averagePerClass = classesThisMonth > 0
            ? monthlyEarnings / classesThisMonth
            : 0.0;

        return FrostedPanel(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: FrostedInk.of(context).well,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.attach_money_outlined,
                          color: FrostedInk.of(context).accent,
                          size: 20,
                        ),
                        const Gap(8),
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Ganancias',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: FrostedInk.of(context).ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _currentMonthLabel(),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: FrostedInk.of(context).ink,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildPair(
                      context,
                      _buildEarningCard(
                        context,
                        'Cobrado este mes',
                        CurrencyUtils.format(monthlyEarnings),
                        Icons.trending_up,
                        Colors.green,
                      ),
                      _buildEarningCard(
                        context,
                        'Cobrado esta semana',
                        CurrencyUtils.format(weeklyEarnings),
                        Icons.calendar_today,
                        FrostedInk.of(context).accent,
                      ),
                    ),

                    const Gap(12),
                    _buildAmountRow(context, 'Cobrado total', totalEarnings),
                    const Gap(16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Por cobrar',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: FrostedInk.of(context).ink,
                          ),
                        ),
                      ),
                    ),
                    _buildAmountRow(context, 'Del mes', pendingMonthly),
                    _buildAmountRow(context, 'De la semana', pendingWeekly),
                    _buildAmountRow(context, 'Total', pendingTotal),

                    const Gap(16),

                    _buildPair(
                      context,
                      _buildStatCard(
                        context,
                        'Clases del Mes',
                        classesThisMonth.toString(),
                        Icons.sports_tennis,
                      ),
                      _buildStatCard(
                        context,
                        'Promedio/Clase',
                        CurrencyUtils.format(averagePerClass),
                        Icons.analytics_outlined,
                      ),
                    ),

                    const Gap(16),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/analytics-dashboard'),
                        icon: const Icon(Icons.bar_chart_outlined),
                        label: Text(
                          'Ver detalles completos',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                        ),
                        style: FrostedPanel.buttonStyle(
                          context,
                          emphasized: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => FrostedPanel(
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, stackTrace) => FrostedPanel(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No pudimos cargar las ganancias. '
              '${FriendlyErrorMessage.from(error)}',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: FrostedInk.of(context).danger),
            ),
          ),
        ),
      ),
    );
  }

  String _currentMonthLabel() {
    final label = DateFormat('MMMM yyyy', 'es').format(clubNow());
    return '${label[0].toUpperCase()}${label.substring(1)}';
  }

  Widget _buildPair(BuildContext context, Widget first, Widget second) {
    if (isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const Gap(12), second],
      );
    }
    return Row(
      children: [
        Expanded(child: first),
        const Gap(12),
        Expanded(child: second),
      ],
    );
  }

  Widget _buildValue(String value, TextStyle? style) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(value, softWrap: false, style: style),
    );
  }

  Widget _buildEarningCard(
    BuildContext context,
    String title,
    String amount,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FrostedInk.of(context).well,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: FrostedInk.of(context).ink, size: 24),
          const Gap(8),
          _buildValue(
            amount,
            GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: FrostedInk.of(context).ink,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: FrostedInk.of(context).ink,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(BuildContext context, String label, double amount) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(label, style: textTheme.bodyMedium?.copyWith(color: ink)),
            _buildValue(
              CurrencyUtils.format(amount),
              textTheme.titleMedium?.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FrostedInk.of(context).well,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: FrostedInk.of(context).accent, size: 20),
          const Gap(4),
          _buildValue(
            value,
            GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: FrostedInk.of(context).ink,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: FrostedInk.of(context).ink,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

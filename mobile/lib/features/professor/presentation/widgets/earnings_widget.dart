import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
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
                child: Row(
                  children: [
                    Icon(
                      Icons.attach_money_outlined,
                      color: FrostedInk.of(context).accent,
                      size: 20,
                    ),
                    const Gap(8),
                    Text(
                      'Ganancias del Mes',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: FrostedInk.of(context).ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Noviembre 2024',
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
                    Row(
                      children: [
                        Expanded(
                          child: _buildEarningCard(
                            context,
                            'Cobrado del mes',
                            CurrencyUtils.format(monthlyEarnings),
                            Icons.trending_up,
                            Colors.green,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _buildEarningCard(
                            context,
                            'Cobrado semana',
                            CurrencyUtils.format(weeklyEarnings),
                            Icons.calendar_today,
                            FrostedInk.of(context).accent,
                          ),
                        ),
                      ],
                    ),

                    const Gap(12),
                    _buildAmountRow(context, 'Cobrado total', totalEarnings),
                    const Gap(16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Por cobrar',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: FrostedInk.of(context).ink,
                        ),
                      ),
                    ),
                    _buildAmountRow(context, 'Del mes', pendingMonthly),
                    _buildAmountRow(context, 'De la semana', pendingWeekly),
                    _buildAmountRow(context, 'Total', pendingTotal),

                    const Gap(16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Clases del Mes',
                            classesThisMonth.toString(),
                            Icons.sports_tennis,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Promedio/Clase',
                            CurrencyUtils.format(averagePerClass),
                            Icons.analytics_outlined,
                          ),
                        ),
                      ],
                    ),

                    const Gap(16),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // TODO: Navegar a detalles de ganancias
                        },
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
                    ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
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
              'Error al cargar ganancias: $error',
              style: GoogleFonts.inter(color: FrostedInk.of(context).danger),
            ),
          ),
        ),
      ),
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
              Text(
                amount,
                style: GoogleFonts.inter(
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
        )
        .animate()
        .scale(duration: 400.ms, curve: Curves.easeOut)
        .fadeIn(duration: 400.ms);
  }

  Widget _buildAmountRow(BuildContext context, String label, double amount) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: textTheme.bodyMedium?.copyWith(color: ink)),
          Text(
            CurrencyUtils.format(amount),
            style: textTheme.titleMedium?.copyWith(color: ink),
          ),
        ],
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
          Text(
            value,
            style: GoogleFonts.inter(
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }
}

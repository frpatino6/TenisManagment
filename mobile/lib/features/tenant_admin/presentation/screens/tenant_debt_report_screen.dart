import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/utils/currency_utils.dart';
import '../providers/tenant_admin_provider.dart';
import '../../domain/models/tenant_debt_report_model.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../booking/presentation/widgets/booking_frosted.dart';
import '../widgets/tenant_booking_card.dart';

class TenantDebtReportScreen extends ConsumerWidget {
  const TenantDebtReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtReportAsync = ref.watch(debtReportProvider);
    final searchQuery = ref.watch(debtSearchProvider);

    return FrostedScaffold(
      title: Text(
        'Reporte de Deudas',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            onChanged: (value) =>
                ref.read(debtSearchProvider.notifier).set(value),
            style: TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o email...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        ref.read(debtSearchProvider.notifier).set("");
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(debtReportProvider),
        ),
      ],
      body: Builder(
        builder: (context) => debtReportAsync.when(
          data: (report) => _buildReportContent(context, report, searchQuery),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => BookingStatePanel(child: Text('Error: $error')),
        ),
      ),
    );
  }

  Widget _buildReportContent(
    BuildContext context,
    TenantDebtReportModel report,
    String searchQuery,
  ) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildSummaryHeader(context, report.summary)),
        if (report.debtors.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: searchQuery.isNotEmpty
                ? _buildNoResultsState(context, searchQuery)
                : _buildEmptyState(context),
          )
        else
          GlassSliverList(
            itemCount: report.debtors.length,
            itemBuilder: (context, index) =>
                _buildDebtorRow(context, report.debtors[index]),
          ),
      ],
    );
  }

  Widget _buildSummaryHeader(BuildContext context, DebtSummary summary) {
    return FrostedSurface(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildSummaryItem(
                context,
                'Deuda Total',
                CurrencyUtils.format(summary.totalDebt),
                Icons.account_balance_wallet,
                Theme.of(context).colorScheme.primary,
              ),
              _buildSummaryItem(
                context,
                'Deudores',
                summary.debtorCount.toString(),
                Icons.people_alt_outlined,
                tenantToneColor(context, Colors.orange),
              ),
            ],
          ),
          const Gap(20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildSmallSummaryItem(
                context,
                'Por Balance',
                CurrencyUtils.format(summary.debtByBalance),
              ),
              _buildSmallSummaryItem(
                context,
                'Por Pendientes',
                CurrencyUtils.format(summary.debtByPendingPayments),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1, end: 0);
  }

  Widget _buildSummaryItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const Gap(8),
            Flexible(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const Gap(4),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSmallSummaryItem(
    BuildContext context,
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(
          value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildDebtorRow(BuildContext context, DebtorItem debtor) {
    final primary = Theme.of(context).colorScheme.primary;
    return GlassListRow(
      leading: Align(
        alignment: AlignmentDirectional.topStart,
        child: CircleAvatar(
          backgroundColor: primary.withValues(alpha: 0.1),
          child: Text(
            debtor.name[0].toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: TextStyle(color: primary, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      title: debtor.name,
      subtitles: [debtor.email, 'Deuda Total'],
      value: CurrencyUtils.format(debtor.totalDebt),
      valueColor: tenantToneColor(context, Colors.red),
      status: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          _buildDebtDetail(context, 'Balance', debtor.balance, Colors.blue),
          _buildDebtDetail(
            context,
            'Pendientes',
            debtor.pendingPaymentsAmount,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildDebtDetail(
    BuildContext context,
    String label,
    double amount,
    MaterialColor color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        ),
        Text(
          CurrencyUtils.format(amount),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: tenantToneColor(
              context,
              amount < 0
                  ? Colors.red
                  : amount > 0
                  ? color
                  : Colors.grey,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final color = tenantToneColor(context, Colors.green);
    return BookingStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 64, color: color),
          const Gap(16),
          Text(
            '¡No hay deudas pendientes!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const Gap(8),
          const Text(
            'Todos los estudiantes están al día.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState(BuildContext context, String query) {
    return BookingStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 64),
          const Gap(16),
          Text(
            'Sin resultados',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const Gap(8),
          Text(
            'No encontramos deudores que coincidan con "$query"',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

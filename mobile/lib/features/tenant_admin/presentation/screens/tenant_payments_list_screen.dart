import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/tenant_payment_model.dart';
import '../providers/tenant_admin_provider.dart';
import '../widgets/manual_collection_dialog.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../booking/presentation/widgets/booking_frosted.dart';
import '../widgets/tenant_booking_card.dart';
import '../utils/tenant_labels.dart';

class TenantPaymentsListScreen extends ConsumerStatefulWidget {
  const TenantPaymentsListScreen({super.key});

  @override
  ConsumerState<TenantPaymentsListScreen> createState() =>
      _TenantPaymentsListScreenState();
}

class _TenantPaymentsListScreenState
    extends ConsumerState<TenantPaymentsListScreen> {
  final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final paymentsAsync = ref.watch(tenantPaymentsProvider);
    final dateRange = ref.watch(paymentsDateRangeProvider);

    return FrostedScaffold(
      title: const Text('Pagos'),
      actions: [
        IconButton(
          onPressed: () {
            ref.read(paymentStatusFilterProvider.notifier).setStatus('pending');
            ref.read(paymentsPageProvider.notifier).setPage(1);
          },
          icon: const Icon(Icons.pending_actions),
          tooltip: 'Ver solo pendientes',
        ),
        Builder(
          builder: (context) => IconButton(
            onPressed: () => _pickDateRange(context, dateRange),
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Filtrar por fecha',
          ),
        ),
        IconButton(
          onPressed: () => ref.refresh(tenantPaymentsProvider),
          icon: const Icon(Icons.refresh),
          tooltip: 'Actualizar',
        ),
      ],
      body: Builder(
        builder: (context) {
          final pagination = paymentsAsync.whenOrNull(
            data: (data) => data.payments.isEmpty ? null : data.pagination,
          );
          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDateRangeBanner(context, dateRange),
                          _buildQuickRanges(context, dateRange),
                          _buildSearchBar(context),
                          _buildFiltersRow(context),
                        ],
                      ),
                    ),
                    ...paymentsAsync.when(
                      data: (data) =>
                          _buildPaymentsList(context, data, Theme.of(context)),
                      loading: () => const [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: LoadingWidget(),
                        ),
                      ],
                      error: (error, stack) => [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: BookingStatePanel(
                            child: AppErrorWidget.fromError(
                              error,
                              onRetry: () =>
                                  ref.refresh(tenantPaymentsProvider),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (pagination != null)
                SafeArea(
                  top: false,
                  child: _buildPaginationControls(context, pagination),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateRangeBanner(BuildContext context, DateTimeRange? range) {
    if (range == null) {
      return const SizedBox.shrink();
    }

    return FrostedSurface(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Rango: ${_dateFormatter.format(range.start)} - ${_dateFormatter.format(range.end)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(paymentsDateRangeProvider.notifier).setRange(null);
              ref.read(paymentsPageProvider.notifier).setPage(1);
            },
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickRanges(BuildContext context, DateTimeRange? currentRange) {
    final now = DateTime.now();
    final ranges = [
      _QuickRange(
        label: '7 días',
        range: DateTimeRange(
          start: DateTime(now.year, now.month, now.day - 6),
          end: now,
        ),
      ),
      _QuickRange(
        label: '30 días',
        range: DateTimeRange(
          start: DateTime(now.year, now.month, now.day - 29),
          end: now,
        ),
      ),
      _QuickRange(
        label: '90 días',
        range: DateTimeRange(
          start: DateTime(now.year, now.month, now.day - 89),
          end: now,
        ),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        spacing: 8,
        children: ranges.map((range) {
          final isSelected =
              currentRange != null &&
              _isSameDay(currentRange.start, range.range.start) &&
              _isSameDay(currentRange.end, range.range.end);

          return ChoiceChip(
            label: Text(range.label),
            selected: isSelected,
            onSelected: (_) {
              ref
                  .read(paymentsDateRangeProvider.notifier)
                  .setRange(range.range);
              ref.read(paymentsPageProvider.notifier).setPage(1);
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Buscar por nombre de estudiante...',
          prefixIcon: const Icon(Icons.search),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (query) {
          ref.read(paymentSearchQueryProvider.notifier).setQuery(query);
          ref.read(paymentsPageProvider.notifier).setPage(1);
        },
      ),
    );
  }

  List<Widget> _buildPaymentsList(
    BuildContext context,
    TenantPaymentsResponse data,
    ThemeData theme,
  ) {
    final payments = data.payments;
    final pagination = data.pagination;

    if (payments.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: BookingStatePanel(
            child: Text(
              'No se encontraron pagos con los filtros aplicados.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ];
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: FrostedSurface(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.payments, color: theme.colorScheme.primary),
                ),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recaudación Total',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        CurrencyUtils.format(data.totalAmount),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: FrostedSurface(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                'Mostrando ${payments.length} de ${pagination.total} pagos',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Página ${pagination.page} / ${pagination.totalPages}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      GlassSliverList(
        itemCount: payments.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) =>
            _buildPaymentCard(context, payments[index]),
      ),
    ];
  }

  Widget _buildFiltersRow(BuildContext context) {
    final status = ref.watch(paymentStatusFilterProvider);
    final method = ref.watch(paymentMethodFilterProvider);
    final channel = ref.watch(paymentChannelFilterProvider);

    final statusOptions = const <String, String>{
      'pending': 'Pendientes',
      'paid': 'Pagados',
      'APPROVED': 'Aprobado (Online)',
      'PENDING': 'Pendiente (Online)',
      'DECLINED': 'Rechazado',
      'VOIDED': 'Anulado',
      'ERROR': 'Error',
    };
    final methodOptions = const <String, String>{
      'CARD': 'Tarjeta',
      'PSE': 'PSE',
      'NEQUI': 'Nequi',
      'BANCOLOMBIA_TRANSFER': 'Transferencia',
    };
    final channelOptions = const <String, String>{
      'direct': 'Pago directo',
      'wallet': 'Monedero',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          _buildFilterChip(
            label: 'Estado',
            options: statusOptions,
            value: status,
            onSelected: (value) {
              ref.read(paymentStatusFilterProvider.notifier).setStatus(value);
              ref.read(paymentsPageProvider.notifier).setPage(1);
            },
          ),
          _buildFilterChip(
            label: 'Método',
            options: methodOptions,
            value: method,
            onSelected: (value) {
              ref.read(paymentMethodFilterProvider.notifier).setMethod(value);
              ref.read(paymentsPageProvider.notifier).setPage(1);
            },
          ),
          _buildFilterChip(
            label: 'Canal',
            options: channelOptions,
            value: channel,
            onSelected: (value) {
              ref.read(paymentChannelFilterProvider.notifier).setChannel(value);
              ref.read(paymentsPageProvider.notifier).setPage(1);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required Map<String, String> options,
    required String? value,
    required ValueChanged<String?> onSelected,
  }) {
    return PopupMenuButton<String?>(
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (context) => [
        const PopupMenuItem<String?>(value: null, child: Text('Todos')),
        ...options.entries.map(
          (entry) => PopupMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value),
          ),
        ),
      ],
      child: Chip(
        label: Text(
          value == null ? label : '$label: ${options[value] ?? value}',
        ),
        deleteIcon: value == null ? null : const Icon(Icons.close, size: 16),
        onDeleted: value == null ? null : () => onSelected(null),
      ),
    );
  }

  Widget _buildPaymentCard(BuildContext context, TenantPaymentModel payment) {
    final isManual = payment.type == 'manual';
    final canConfirm = isManual && payment.status == 'PENDING';
    final description = payment.description;

    return GlassListRow(
      leading: GlassListDateBlock(date: payment.date),
      title: payment.studentName,
      subtitles: [
        isManual ? 'PAGO MANUAL' : 'PAGO ONLINE',
        'Ref: ${payment.reference}',
        if (description != null && description.isNotEmpty)
          localizeStoredText(description),
      ],
      value: CurrencyUtils.format(payment.amount),
      status: GlassListStatus(
        icon: _statusIcon(payment.status),
        label: _statusLabel(payment.status),
        isError: payment.status == 'DECLINED' || payment.status == 'ERROR',
      ),
      actionLabel: canConfirm ? 'Confirmar Cobro' : null,
      actionSemanticsLabel: canConfirm
          ? 'Confirmar Cobro de ${payment.studentName}'
          : null,
      actionColor: tenantToneColor(context, Colors.green),
      onAction: canConfirm
          ? () => _showConfirmPaymentDialog(context, payment)
          : null,
    );
  }

  Future<void> _showConfirmPaymentDialog(
    BuildContext context,
    TenantPaymentModel payment,
  ) async {
    final collection = await showManualCollectionDialog(
      context,
      title: 'Confirmar Cobro',
      message:
          '¿Confirmas que has recibido el pago de ${CurrencyUtils.format(payment.amount)} por parte de ${payment.studentName}?',
    );

    if (collection != null && context.mounted) {
      try {
        final notifier = ref.read(tenantAdminActionsProvider.notifier);
        await notifier.confirmPayment(
          payment.id,
          method: collection.method,
          note: collection.note,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Cobro confirmado exitosamente'),
              backgroundColor: tenantToneColor(context, Colors.green),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al confirmar cobro: $e'),
              backgroundColor: tenantToneColor(context, Colors.red),
            ),
          );
        }
      }
    }
  }

  Widget _buildPaginationControls(
    BuildContext context,
    PaymentsPagination pagination,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: pagination.hasPreviousPage
                  ? () => ref
                        .read(paymentsPageProvider.notifier)
                        .setPage(pagination.page - 1)
                  : null,
              child: const Text('Anterior'),
            ),
          ),
          const Gap(12),
          Expanded(
            child: OutlinedButton(
              onPressed: pagination.hasNextPage
                  ? () => ref
                        .read(paymentsPageProvider.notifier)
                        .setPage(pagination.page + 1)
                  : null,
              child: const Text('Siguiente'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateRange(
    BuildContext context,
    DateTimeRange? current,
  ) async {
    final now = DateTime.now();
    final initialRange =
        current ??
        DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: initialRange,
    );

    if (picked != null) {
      ref.read(paymentsDateRangeProvider.notifier).setRange(picked);
      ref.read(paymentsPageProvider.notifier).setPage(1);
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'APPROVED':
        return 'Aprobado';
      case 'PENDING':
        return 'Pendiente';
      case 'DECLINED':
        return 'Rechazado';
      case 'VOIDED':
        return 'Anulado';
      case 'ERROR':
        return 'Error';
      default:
        return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'APPROVED':
        return Icons.check_circle_outline;
      case 'PENDING':
        return Icons.pending_outlined;
      case 'DECLINED':
      case 'ERROR':
        return Icons.error_outline;
      case 'VOIDED':
        return Icons.block;
      default:
        return Icons.info_outline;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _QuickRange {
  final String label;
  final DateTimeRange range;

  _QuickRange({required this.label, required this.range});
}

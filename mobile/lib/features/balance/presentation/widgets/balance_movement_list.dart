import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/frosted_surface.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../domain/models/balance_movement_model.dart';
import '../providers/balance_movements_provider.dart';

class BalanceMovementList extends StatelessWidget {
  final BalanceMovementsState history;
  final VoidCallback onLoadMore;

  const BalanceMovementList({
    super.key,
    required this.history,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final items = history.items;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        GlassSliverList(
          title: 'Movimientos',
          detail: history.hasMore
              ? '${items.length} cargados'
              : items.length == 1
              ? '1 movimiento'
              : '${items.length} movimientos',
          itemCount: items.length,
          itemBuilder: (context, index) => _MovementRow(movement: items[index]),
        ),
        if (history.hasMore)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverToBoxAdapter(child: _buildFooter(context)),
          ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    if (history.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = history.loadMoreError;
    return FrostedSurface(
      padding: const EdgeInsets.all(8),
      child: Builder(
        builder: (context) => Column(
          children: [
            if (error != null)
              Text(
                FriendlyErrorMessage.from(error),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            TextButton(
              onPressed: onLoadMore,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(error == null ? 'Cargar más' : 'Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  final BalanceMovementModel movement;

  const _MovementRow({required this.movement});

  static const _typeLabels = {
    'opening': 'Saldo inicial',
    'topup': 'Recarga',
    'booking_charge': 'Cargo por reserva',
    'refund': 'Devolución',
    'adjustment': 'Ajuste',
    'manual_collection': 'Cobro manual',
  };

  static const _methodLabels = {
    'cash': 'Efectivo',
    'transfer': 'Transferencia',
    'card': 'Tarjeta',
    'wallet': 'Saldo',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = _typeLabels[movement.type] ?? 'Movimiento';
    final sign = movement.amount > 0
        ? '+'
        : movement.amount < 0
        ? '-'
        : '';
    final method = _methodLabels[movement.method];
    final createdAt = movement.createdAt.toLocal();

    return GlassListRow(
      leading: GlassListDateBlock(date: createdAt),
      title: title,
      subtitles: [
        DateFormat('HH:mm').format(createdAt),
        if (movement.reason case final reason? when reason != title) reason,
        if (method != null) 'Método: $method',
        if (movement.note case final note? when note.isNotEmpty) 'Nota: $note',
        if (movement.createdByName case final name?) 'Hecho por: $name',
        'Saldo: ${CurrencyUtils.format(movement.balanceAfter)}',
      ],
      value: '$sign${CurrencyUtils.format(movement.amount.abs())}',
      valueColor: movement.amount < 0 ? theme.colorScheme.error : null,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/frosted_surface.dart';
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

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: items.length + (history.hasMore ? 1 : 0),
      itemBuilder: (context, index) => index < items.length
          ? _MovementCard(movement: items[index])
          : _buildFooter(context),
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

class _MovementCard extends StatelessWidget {
  final BalanceMovementModel movement;

  const _MovementCard({required this.movement});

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
    final details = [
      DateFormat('dd/MM/yyyy, HH:mm').format(movement.createdAt.toLocal()),
      if (movement.reason case final reason? when reason != title) reason,
      if (method != null) 'Método: $method',
      if (movement.note case final note? when note.isNotEmpty) 'Nota: $note',
      if (movement.createdByName case final name?) 'Hecho por: $name',
      'Saldo: ${CurrencyUtils.format(movement.balanceAfter)}',
    ];

    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(details.join('\n')),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$sign${CurrencyUtils.format(movement.amount.abs())}',
              maxLines: 1,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: movement.amount < 0
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

typedef BalanceAdjustment = ({double amount, String type, String reason});

class BalanceAdjustmentDialog extends StatefulWidget {
  const BalanceAdjustmentDialog({super.key});

  @override
  State<BalanceAdjustmentDialog> createState() =>
      _BalanceAdjustmentDialogState();
}

class _BalanceAdjustmentDialogState extends State<BalanceAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();
  String _type = 'add';

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = double.tryParse(value ?? '');
    if (amount == null || !amount.isFinite) return 'Monto inválido';
    if (_type == 'set') {
      return amount < 0 ? 'El monto no puede ser negativo' : null;
    }
    return amount == 0 ? 'El monto debe ser distinto de cero' : null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((
      amount: double.parse(_amountController.text),
      type: _type,
      reason: _reasonController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajustar Balance'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Tipo de operación',
                ),
                items: const [
                  DropdownMenuItem(value: 'add', child: Text('Agregar saldo')),
                  DropdownMenuItem(
                    value: 'subtract',
                    child: Text('Restar saldo'),
                  ),
                  DropdownMenuItem(
                    value: 'set',
                    child: Text('Establecer saldo fijo'),
                  ),
                ],
                onChanged: (value) => _type = value!,
              ),
              const Gap(12),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _validateAmount,
              ),
              const Gap(12),
              TextFormField(
                controller: _reasonController,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Motivo',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value?.trim().length ?? 0) < 3
                    ? 'Escribe un motivo (mínimo 3 caracteres)'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Confirmar')),
      ],
    );
  }
}

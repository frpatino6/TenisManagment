import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../../core/widgets/frosted_dialog_theme.dart';
import '../../../../core/widgets/frosted_palette.dart';

typedef ManualCollection = ({String method, String? note});

Future<ManualCollection?> showManualCollectionDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<ManualCollection>(
    context: context,
    builder: (_) => ManualCollectionDialog(title: title, message: message),
  );
}

class ManualCollectionDialog extends StatefulWidget {
  final String title;
  final String message;

  const ManualCollectionDialog({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  State<ManualCollectionDialog> createState() => _ManualCollectionDialogState();
}

class _ManualCollectionDialogState extends State<ManualCollectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  String? _method;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final note = _noteController.text.trim();
    Navigator.of(
      context,
    ).pop((method: _method!, note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    return FrostedDialogTheme(
      palette: FrostedPalette.admin,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.message),
                const Gap(16),
                DropdownButtonFormField<String>(
                  initialValue: _method,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    errorMaxLines: 3,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Efectivo')),
                    DropdownMenuItem(
                      value: 'transfer',
                      child: Text('Transferencia'),
                    ),
                  ],
                  onChanged: (value) => _method = value,
                  validator: (value) =>
                      value == null ? 'Selecciona el método de pago' : null,
                ),
                const Gap(12),
                TextFormField(
                  controller: _noteController,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Nota (opcional)',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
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
          FilledButton(onPressed: _submit, child: const Text('Confirmar Pago')),
        ],
      ),
    );
  }
}

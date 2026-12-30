import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/group_stage_model.dart';
import '../providers/group_stage_provider.dart';
import '../widgets/match_dialog_parts.dart';
import '../widgets/tournament_snack_bar.dart';

/// Diálogo para registrar el resultado de un partido de grupo.
class GroupMatchResultDialog extends ConsumerStatefulWidget {
  final String tournamentId;
  final String categoryId;
  final GroupStageMatchModel match;
  final Map<String, String> playerNames;

  const GroupMatchResultDialog({
    super.key,
    required this.tournamentId,
    required this.categoryId,
    required this.match,
    required this.playerNames,
  });

  @override
  ConsumerState<GroupMatchResultDialog> createState() =>
      _GroupMatchResultDialogState();
}

class _GroupMatchResultDialogState
    extends ConsumerState<GroupMatchResultDialog> {
  final _formKey = GlobalKey<FormState>();
  final _scoreController = TextEditingController();
  String? _selectedWinnerId;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _scoreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(16),
      title: const Text('Registrar Resultado'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MatchVersusHeader(
                player1Name:
                    widget.playerNames[widget.match.player1Id] ?? 'Jugador 1',
                player2Name:
                    widget.playerNames[widget.match.player2Id] ?? 'Jugador 2',
              ),
              const SizedBox(height: 24),

              // Seleccionar ganador
              Text('Ganador', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedWinnerId,
                isExpanded: true,
                itemHeight: null,
                decoration: const InputDecoration(
                  hintText: 'Seleccionar ganador',
                  errorMaxLines: 3,
                ),
                items: [
                  DropdownMenuItem(
                    value: widget.match.player1Id,
                    child: Text(
                      widget.playerNames[widget.match.player1Id] ?? 'Jugador 1',
                    ),
                  ),
                  DropdownMenuItem(
                    value: widget.match.player2Id,
                    child: Text(
                      widget.playerNames[widget.match.player2Id] ?? 'Jugador 2',
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedWinnerId = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Debe seleccionar un ganador';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Ingresar score
              Text('Resultado', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _scoreController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _ScoreInputFormatter(),
                ],
                decoration: const InputDecoration(
                  hintText: 'Ingrese números: ej 6264',
                  hintMaxLines: 3,
                  helperText:
                      'Escriba solo los números, el formato es automático',
                  helperMaxLines: 4,
                  errorMaxLines: 3,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Debe ingresar el resultado';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              const ScoreExamples(
                examples: [
                  ('6-4 6-3', '(2 sets)'),
                  ('6-4 3-6 7-5', '(3 sets)'),
                  ('7-6 6-4', '(tie-break)'),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitResult,
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }

  Future<void> _submitResult() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final generator = ref.read(groupStageGeneratorProvider.notifier);
      await generator.recordMatchResult(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
        matchId: widget.match.id,
        winnerId: _selectedWinnerId!,
        score: _scoreController.text.trim(),
      );

      if (!mounted) return;

      // Invalidar provider para refrescar datos
      ref.invalidate(groupStageProvider);

      Navigator.of(context).pop(true); // Retornar true para indicar éxito

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(context, 'Resultado registrado exitosamente'),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(
          context,
          'Error al registrar resultado: $e',
          isError: true,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}

/// Formateador para convertir "6264" en "6-2, 6-4"
class _ScoreInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      if (i == 0 || i == 2) {
        if (text.length > i + 1) {
          buffer.write('-');
        }
      } else if (i == 1) {
        if (text.length > i + 1) {
          buffer.write(', ');
        }
      }
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../domain/models/court_block_model.dart';
import '../../domain/models/tenant_court_model.dart';
import '../providers/court_block_provider.dart';

Future<void> showCourtBlocksSheet(
  BuildContext context,
  TenantCourtModel court,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => CourtBlocksSheet(court: court),
  );
}

class CourtBlocksSheet extends ConsumerStatefulWidget {
  final TenantCourtModel court;

  const CourtBlocksSheet({super.key, required this.court});

  @override
  ConsumerState<CourtBlocksSheet> createState() => _CourtBlocksSheetState();
}

class _CourtBlocksSheetState extends ConsumerState<CourtBlocksSheet> {
  final TextEditingController _reasonController = TextEditingController();
  final DateFormat _format = DateFormat('dd/MM/yyyy HH:mm');
  DateTime? _start;
  DateTime? _end;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime? initial) async {
    final now = DateTime.now();
    final base = initial ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: base.isBefore(now) ? now : base,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return null;
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> _selectStart() async {
    final picked = await _pickDateTime(_start);
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _selectEnd() async {
    final picked = await _pickDateTime(_end ?? _start);
    if (picked != null) setState(() => _end = picked);
  }

  Future<void> _submit() async {
    final created = await ref
        .read(courtBlockFormProvider.notifier)
        .create(
          courtId: widget.court.id,
          startTime: _start,
          endTime: _end,
          reason: _reasonController.text,
        );
    if (!created || !mounted) return;
    setState(() {
      _start = null;
      _end = null;
      _reasonController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Bloqueo creado exitosamente'),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Future<void> _delete(CourtBlockModel block) async {
    final error = await ref
        .read(courtBlockFormProvider.notifier)
        .delete(courtId: widget.court.id, blockId: block.id);
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Bloqueo eliminado'),
        backgroundColor: error == null
            ? colorScheme.primary
            : colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final blocksAsync = ref.watch(courtBlocksProvider(widget.court.id));
    final form = ref.watch(courtBlockFormProvider);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bloqueos de ${widget.court.name}',
              style: theme.textTheme.titleLarge,
            ),
            const Gap(16),
            Text('Nuevo bloqueo', style: theme.textTheme.titleMedium),
            const Gap(8),
            _DateTimeTile(
              label: 'Inicio',
              value: _start == null ? null : _format.format(_start!),
              onTap: _selectStart,
            ),
            const Gap(8),
            _DateTimeTile(
              label: 'Fin',
              value: _end == null ? null : _format.format(_end!),
              onTap: _selectEnd,
            ),
            const Gap(8),
            TextField(
              controller: _reasonController,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Motivo'),
            ),
            if (form.errorMessage != null) ...[
              const Gap(8),
              Text(
                form.errorMessage!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
            if (form.hasConflicts) ...[
              const Gap(8),
              Text(
                'El bloqueo no se creó. Reservas en conflicto:',
                style: theme.textTheme.titleSmall,
              ),
              ...form.conflicts.map(
                (c) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.event_busy, color: colorScheme.error),
                  title: Text(
                    '${c.studentName} — ${c.date == null ? 'Fecha no disponible' : _format.format(c.date!)}',
                  ),
                ),
              ),
            ],
            const Gap(8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: form.isSubmitting ? null : _submit,
                icon: form.isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.block),
                label: const Text('Crear bloqueo'),
              ),
            ),
            const Gap(16),
            Text('Bloqueos futuros', style: theme.textTheme.titleMedium),
            const Gap(8),
            blocksAsync.when(
              loading: () => const SizedBox(
                height: 120,
                child: LoadingWidget(message: 'Cargando bloqueos...'),
              ),
              error: (error, _) => AppErrorWidget.fromError(
                error,
                onRetry: () =>
                    ref.invalidate(courtBlocksProvider(widget.court.id)),
              ),
              data: (blocks) {
                if (blocks.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No hay bloqueos futuros',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return Column(
                  children: blocks
                      .map(
                        (block) => FrostedSurface(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.only(left: 12),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.block,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            title: Text(
                              '${_format.format(block.startTime)} - ${_format.format(block.endTime)}',
                            ),
                            subtitle: Text(
                              block.reason.isEmpty
                                  ? 'Sin motivo'
                                  : block.reason,
                            ),
                            trailing: IconButton(
                              tooltip: 'Eliminar bloqueo',
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                              onPressed: () => _delete(block),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;

  const _DateTimeTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        alignment: Alignment.centerLeft,
      ),
      icon: const Icon(Icons.event),
      label: Text(value == null ? '$label: seleccionar' : '$label: $value'),
    );
  }
}

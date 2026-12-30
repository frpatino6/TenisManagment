import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tenant_admin_provider.dart';
import '../../../../core/widgets/frosted_palette_provider.dart';
import '../../../../core/widgets/frosted_theme.dart';

/// Muestra el código del club y permite copiarlo o cambiarlo.
class JoinCodeDialog extends ConsumerStatefulWidget {
  const JoinCodeDialog({super.key});

  @override
  ConsumerState<JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends ConsumerState<JoinCodeDialog> {
  late Future<String> _code;

  @override
  void initState() {
    super.initState();
    _code = ref.read(tenantAdminRepositoryProvider).getJoinCode();
  }

  Future<void> _regenerate(ThemeData theme) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: theme,
        child: AlertDialog(
          title: const Text('Cambiar código'),
          content: const Text(
            'El código actual dejará de funcionar. ¿Quieres cambiarlo?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cambiar código'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _code = ref.read(tenantAdminRepositoryProvider).regenerateJoinCode();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = frostedTheme(
      Theme.of(context),
      ref.watch(frostedPaletteProvider),
    );

    return Theme(
      data: theme,
      child: FutureBuilder<String>(
        future: _code,
        builder: (context, snapshot) {
          final isLoading = snapshot.connectionState != ConnectionState.done;
          final code = isLoading ? null : snapshot.data;

          return AlertDialog(
            title: const Text('Código del club'),
            content: isLoading
                ? const SizedBox(
                    height: 48,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : code == null
                ? const Text('No se pudo obtener el código')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SelectableText(
                        code,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Compártelo con tus alumnos. Al cambiarlo, el anterior deja de servir.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => _regenerate(theme),
                child: const Text('Cambiar'),
              ),
              TextButton(
                onPressed: code == null
                    ? null
                    : () => Clipboard.setData(ClipboardData(text: code)),
                child: const Text('Copiar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );
  }
}

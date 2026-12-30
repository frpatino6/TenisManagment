import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tenant_admin_provider.dart';

class DirectoryListingSwitch extends ConsumerWidget {
  const DirectoryListingSwitch({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(directoryListingProvider.notifier).setListed(value);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo actualizar la visibilidad. Inténtalo de nuevo.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listed = ref.watch(directoryListingProvider);

    final textTheme = Theme.of(context).textTheme;

    return SwitchListTile(
      title: Text(
        'Visible en el directorio de clubes',
        style: TextStyle(
          fontSize: textTheme.bodyMedium?.fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        listed
            ? 'Los alumnos pueden encontrar el club y pedir ingreso'
            : 'Club privado: solo se entra con el código',
        style: TextStyle(fontSize: textTheme.bodySmall?.fontSize),
      ),
      value: listed,
      onChanged: (value) => _toggle(context, ref, value),
    );
  }
}

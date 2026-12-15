import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tenant_admin_provider.dart';

class DirectoryListingSwitch extends ConsumerWidget {
  const DirectoryListingSwitch({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(directoryListingProvider.notifier).setListed(value);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo actualizar la visibilidad: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listed = ref.watch(directoryListingProvider);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SwitchListTile(
        title: const Text('Visible en el directorio de clubes'),
        subtitle: Text(
          listed
              ? 'Los alumnos pueden encontrar el club y pedir ingreso'
              : 'Club privado: solo se entra con el código',
        ),
        value: listed,
        onChanged: (value) => _toggle(context, ref, value),
      ),
    );
  }
}

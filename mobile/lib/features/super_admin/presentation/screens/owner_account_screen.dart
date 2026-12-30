import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_card_layout.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Pantalla del super administrador: la app no tiene funciones para este rol.
class OwnerAccountScreen extends ConsumerWidget {
  const OwnerAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FrostedScaffold(
      palette: FrostedPalette.owner,
      showAppBar: false,
      body: FrostedCardLayout(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.admin_panel_settings_outlined, size: 64),
            const SizedBox(height: 16),
            Text(
              'Esta cuenta se gestiona desde el panel del dueño',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () =>
                  ref.read(authNotifierProvider.notifier).signOut(),
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_card_layout.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../providers/auth_provider.dart';

class PendingInvitationScreen extends ConsumerWidget {
  const PendingInvitationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authLoadingProvider);
    final error = ref.watch(authErrorProvider);
    final notifier = ref.read(authNotifierProvider.notifier);

    return FrostedScaffold(
      showAppBar: false,
      body: FrostedCardLayout(
        builder: (context) {
          final theme = Theme.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.mark_email_unread_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const Gap(24),
              Text(
                'Pendiente de invitación',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const Gap(8),
              Text(
                'Tu cuenta de profesor está lista. Para empezar, el administrador de un club debe invitarte con tu correo.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Gap(32),
              FilledButton(
                onPressed: isLoading ? null : notifier.refreshUser,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Comprobar de nuevo'),
              ),
              const Gap(8),
              TextButton(
                onPressed: isLoading ? null : notifier.signOut,
                child: const Text('Cerrar sesión'),
              ),
              if (error != null) ...[
                const Gap(16),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

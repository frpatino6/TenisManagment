import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_card_layout.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../providers/auth_provider.dart';

class ChooseRoleScreen extends ConsumerWidget {
  const ChooseRoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authLoadingProvider);
    final error = ref.watch(authErrorProvider);

    return FrostedScaffold(
      palette: FrostedPalette.student,
      showAppBar: false,
      body: FrostedCardLayout(
        builder: (context) {
          final theme = Theme.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.sports_tennis,
                    size: 40,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
              const Gap(24),
              Text(
                '¿Cómo vas a usar la app?',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const Gap(8),
              Text(
                'Elige si eres estudiante o profesor para terminar tu registro.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Gap(32),
              if (isLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                _RoleOption(
                  icon: Icons.school_outlined,
                  label: 'Soy estudiante',
                  onTap: () => _select(ref, 'student'),
                ),
                const Gap(16),
                _RoleOption(
                  icon: Icons.sports_tennis_outlined,
                  label: 'Soy profesor',
                  onTap: () => _select(ref, 'professor'),
                ),
              ],
              const Gap(16),
              TextButton(
                onPressed: isLoading
                    ? null
                    : () => ref
                          .read(authNotifierProvider.notifier)
                          .cancelRoleSelection(),
                child: const Text('Cancelar'),
              ),
              if (error != null) ...[
                const Gap(16),
                _ErrorBanner(message: error),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _select(WidgetRef ref, String role) {
    return ref
        .read(authNotifierProvider.notifier)
        .completeRoleSelection(role)
        .onError((_, _) {});
  }
}

class _RoleOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoleOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label, textAlign: TextAlign.center),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.all(12),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer),
          const Gap(12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

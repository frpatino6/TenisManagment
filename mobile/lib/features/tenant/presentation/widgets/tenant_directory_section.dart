import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/web_image.dart';
import '../../domain/models/directory_tenant_model.dart';
import '../providers/tenant_directory_provider.dart';

class TenantDirectorySection extends ConsumerWidget {
  final Future<void> Function(String tenantId) onJoined;

  final Set<String> excludeIds;
  final bool hasLinkedClubs;

  const TenantDirectorySection({
    super.key,
    required this.onJoined,
    this.excludeIds = const {},
    this.hasLinkedClubs = false,
  });

  Future<void> _join(
    BuildContext context,
    WidgetRef ref,
    DirectoryTenant tenant,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final tenantId = await ref.read(joinTenantActionProvider)(tenant.id);
      await onJoined(tenantId);
    } on JoinTenantException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo unir al club')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final directory = ref.watch(tenantDirectoryProvider);

    return directory.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                'No se pudo cargar el directorio de clubes',
                style: TextStyle(color: theme.colorScheme.error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(tenantDirectoryProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      data: (allClubs) {
        final clubs = allClubs
            .where((club) => !excludeIds.contains(club.id))
            .toList();
        if (clubs.isEmpty) {
          if (hasLinkedClubs) return const SizedBox.shrink();
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No hay clubes disponibles. Pide el código a tu club e ingrésalo arriba',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                hasLinkedClubs ? 'Otros clubes' : 'Clubes disponibles',
                style: theme.textTheme.titleMedium,
              ),
            ),
            for (final club in clubs)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    child: club.logo != null
                        ? ClipOval(
                            child: WebImage(
                              imageUrl: club.logo!,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(
                                    Icons.business,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                            ),
                          )
                        : Icon(
                            Icons.business,
                            color: theme.colorScheme.onPrimary,
                          ),
                  ),
                  title: Text(club.name),
                  trailing: FilledButton(
                    onPressed: () => _join(context, ref, club),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text('Unirme'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

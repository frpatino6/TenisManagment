import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_surface.dart';
import '../../../../core/widgets/glass_list.dart';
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
    final directory = ref.watch(tenantDirectoryProvider);

    return directory.when(
      loading: () => _buildStateCard(
        (context) => const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _buildStateCard((context) {
        final colors = Theme.of(context).colorScheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colors.error),
            const SizedBox(height: 12),
            Text(
              'No se pudo cargar el directorio de clubes',
              style: TextStyle(color: colors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.invalidate(tenantDirectoryProvider),
              child: const Text('Reintentar'),
            ),
          ],
        );
      }),
      data: (allClubs) {
        final clubs = allClubs
            .where((club) => !excludeIds.contains(club.id))
            .toList();
        if (clubs.isEmpty) {
          if (hasLinkedClubs) return const SizedBox.shrink();
          return _buildStateCard(
            (context) => Text(
              'No hay clubes disponibles. Pide el código a tu club e ingrésalo arriba',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          );
        }
        return GlassListGroup(
          title: hasLinkedClubs ? 'Otros clubes' : 'Clubes disponibles',
          rows: [
            for (final club in clubs)
              Builder(builder: (context) => _buildClub(context, ref, club)),
          ],
        );
      },
    );
  }

  Widget _buildStateCard(WidgetBuilder builder) {
    return FrostedSurface(
      padding: const EdgeInsets.all(24),
      child: Builder(builder: builder),
    );
  }

  Widget _buildClub(BuildContext context, WidgetRef ref, DirectoryTenant club) {
    final colors = Theme.of(context).colorScheme;
    final isLargeText = GlassListRow.isLargeText(context);
    final fallback = Icon(Icons.business, color: colors.onPrimary);
    final joinButton = FilledButton(
      onPressed: () => _join(context, ref, club),
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      child: const Text('Unirme'),
    );
    final row = GlassListRow(
      leading: Align(
        alignment: AlignmentDirectional.topStart,
        child: CircleAvatar(
          backgroundColor: colors.primary,
          child: club.logo != null
              ? ClipOval(
                  child: WebImage(
                    imageUrl: club.logo!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => fallback,
                  ),
                )
              : fallback,
        ),
      ),
      title: club.name,
      trailing: isLargeText ? null : joinButton,
    );
    if (!isLargeText) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: joinButton,
        ),
      ],
    );
  }
}

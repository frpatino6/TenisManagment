import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/owner_models.dart';
import '../providers/owner_panel_providers.dart';
import 'panel_states.dart';

class TenantsTab extends ConsumerWidget {
  const TenantsTab({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    OwnerTenant tenant,
  ) async {
    final activate = !tenant.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(activate ? 'Activar club' : 'Desactivar club'),
        content: Text(
          activate
              ? '¿Activar "${tenant.name}"?'
              : '¿Desactivar "${tenant.name}"? Sus usuarios perderán el acceso.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(activate ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(ownerTenantsProvider.notifier)
          .setActive(tenant, active: activate);
    } catch (error) {
      if (context.mounted) showPanelError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenants = ref.watch(ownerTenantsProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            key: const Key('tenant_search'),
            decoration: const InputDecoration(
              hintText: 'Buscar club por nombre',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.search,
            onSubmitted: ref.read(tenantSearchProvider.notifier).update,
          ),
        ),
        Expanded(
          child: tenants.when(
            loading: () => const PanelLoading(),
            error: (error, _) => PanelError(
              message: panelErrorMessage(error),
              onRetry: () => ref.invalidate(ownerTenantsProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const PanelEmpty(
                  icon: Icons.store_outlined,
                  message: 'No hay clubes para mostrar',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final tenant = items[index];
                  final statusColor = tenant.isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error;
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      title: Text(
                        tenant.name,
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${tenant.isActive ? 'Activo' : 'Inactivo'} · Alta ${formatPanelDate(tenant.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColor,
                        ),
                      ),
                      trailing: Switch(
                        key: Key('tenant_switch_${tenant.id}'),
                        value: tenant.isActive,
                        onChanged: (_) => _toggle(context, ref, tenant),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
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
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: FrostedPanel(
          grouped: false,
          padding: const EdgeInsets.all(24),
          child: Builder(
            builder: (panelContext) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activate ? 'Activar club' : 'Desactivar club',
                    style: Theme.of(panelContext).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    activate
                        ? '¿Activar "${tenant.name}"?'
                        : '¿Desactivar "${tenant.name}"? Sus usuarios perderán el acceso.',
                  ),
                  const SizedBox(height: 24),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 8,
                    overflowSpacing: 8,
                    children: [
                      TextButton(
                        style: FrostedPanel.buttonStyle(panelContext),
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        style: FrostedPanel.buttonStyle(
                          panelContext,
                          emphasized: true,
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(activate ? 'Activar' : 'Desactivar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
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
    final ink = FrostedInk.of(context);

    return Column(
      children: [
        FrostedPanel(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextField(
            key: const Key('tenant_search'),
            style: theme.textTheme.bodyLarge?.copyWith(color: ink.ink),
            cursorColor: ink.accent,
            decoration: InputDecoration(
              filled: false,
              hintText: 'Buscar club por nombre',
              hintStyle: theme.textTheme.bodyLarge?.copyWith(color: ink.ink),
              prefixIcon: Icon(Icons.search, color: ink.ink),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: ink.accent, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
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
                  final statusColor = tenant.isActive ? ink.accent : ink.danger;
                  return FrostedPanel(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      title: Text(
                        tenant.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ink.ink,
                        ),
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

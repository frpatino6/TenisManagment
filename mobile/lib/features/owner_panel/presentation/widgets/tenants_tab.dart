import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/glass_list.dart';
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
              return CustomScrollView(
                slivers: [
                  GlassSliverList(
                    title: 'Clubes registrados',
                    detail: items.length == 1
                        ? '1 club'
                        : '${items.length} clubes',
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final tenant = items[index];
                      return GlassListRow(
                        leading: const GlassListIconBlock(
                          icon: Icons.store_outlined,
                        ),
                        title: tenant.name,
                        status: GlassListStatus(
                          icon: tenant.isActive
                              ? Icons.check_circle_outline
                              : Icons.block,
                          label: [
                            tenant.isActive ? 'Activo' : 'Inactivo',
                            if (tenant.createdAt != null)
                              'Alta ${formatPanelDate(tenant.createdAt)}',
                          ].join(' · '),
                          isError: !tenant.isActive,
                        ),
                        trailing: Semantics(
                          label: 'Acceso de ${tenant.name}',
                          child: Switch(
                            key: Key('tenant_switch_${tenant.id}'),
                            value: tenant.isActive,
                            onChanged: (_) => _toggle(context, ref, tenant),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

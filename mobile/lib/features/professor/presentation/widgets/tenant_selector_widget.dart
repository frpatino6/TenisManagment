import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/interfaces/interfaces.dart';
import '../../../../features/tenant/infrastructure/providers/tenant_provider_impl.dart';
import '../providers/professor_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../../home/presentation/widgets/active_center_button.dart';

/// Provider for professor's tenants
final professorTenantsProvider = FutureProvider.autoDispose<List<ITenantInfo>>((
  ref,
) async {
  final provider = ref.watch(tenantProviderImplProvider);
  // Use getMyTenants which will call the professor endpoint
  return provider.getMyTenants();
});

/// Widget to display and select tenant (center) for professors
/// Shows current tenant and allows switching between available tenants
class TenantSelectorWidget extends ConsumerWidget {
  const TenantSelectorWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);
    final AsyncValue<List<ITenantInfo>> tenantsAsync = ref.watch(
      professorTenantsProvider,
    );
    final ink = FrostedInk.of(context);
    final textTheme = Theme.of(context).textTheme;

    final tenants = tenantsAsync.value;
    if (tenants == null) {
      if (!tenantsAsync.hasError) return const SizedBox.shrink();
      return Row(
        children: [
          Expanded(
            child: Text(
              'No pudimos cargar los centros. '
              '${FriendlyErrorMessage.from(tenantsAsync.error)}',
              style: textTheme.bodySmall?.copyWith(color: ink.danger),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(professorTenantsProvider),
            child: const Text(AppStrings.retry),
          ),
        ],
      );
    }
    if (tenants.length == 1) return const SizedBox.shrink();
    if (tenants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'No tienes centros asignados. Debes ser invitado por un '
          'administrador del centro para poder trabajar allí.',
          style: textTheme.bodySmall?.copyWith(color: ink.ink),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: 'Seleccionar centro',
          child: ActiveCenterButton(
            onTap: () => _showTenantSelectorDialog(context, ref),
          ),
        ),
        if (isSuspended)
          Text(
            AppStrings.clubSuspended,
            style: textTheme.bodySmall?.copyWith(
              color: ink.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  void _showTenantSelectorDialog(BuildContext context, WidgetRef ref) {
    final tenantsAsync = ref.read(professorTenantsProvider);
    final currentTenantId = ref.read(currentTenantIdProvider);
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: FrostedPanel(
          padding: const EdgeInsets.all(24),
          child: Builder(
            builder: (panelContext) {
              final colorScheme = Theme.of(panelContext).colorScheme;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seleccionar Centro',
                    style: Theme.of(panelContext).textTheme.headlineSmall,
                  ),
                  const Gap(16),
                  Flexible(
                    child: tenantsAsync.when(
                      data: (tenants) {
                        if (tenants.isEmpty) {
                          return const Text('No tienes centros asignados');
                        }

                        return SizedBox(
                          width: double.maxFinite,
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: tenants.length,
                            itemBuilder: (context, index) {
                              final tenant = tenants[index];
                              final isSelected = tenant.id == currentTenantId;

                              return ListTile(
                                leading:
                                    tenant.logo != null &&
                                        tenant.logo!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          tenant.logo!,
                                          width: 40,
                                          height: 40,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Icon(
                                                  Icons.business,
                                                  color: colorScheme.primary,
                                                );
                                              },
                                        ),
                                      )
                                    : Icon(
                                        Icons.business,
                                        color: colorScheme.primary,
                                      ),
                                title: Text(
                                  tenant.name,
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(tenant.slug),
                                    if (tenant.isSuspended)
                                      Text(
                                        AppStrings.clubSuspended,
                                        style: TextStyle(
                                          color: colorScheme.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: isSelected
                                    ? Icon(
                                        Icons.check_circle,
                                        color: colorScheme.primary,
                                      )
                                    : null,
                                selected: isSelected,
                                selectedTileColor: FrostedInk.of(
                                  panelContext,
                                ).well,
                                onTap: () async {
                                  if (isSelected) {
                                    Navigator.of(dialogContext).pop();
                                    return;
                                  }
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final switched = await ref
                                      .read(tenantNotifierProvider.notifier)
                                      .switchTenant(tenant.id);

                                  if (switched && context.mounted) {
                                    ref.invalidate(professorTenantsProvider);
                                    ref.invalidate(professorInfoProvider);
                                    ref.invalidate(professorStudentsProvider);
                                    ref.invalidate(todayScheduleProvider);
                                    ref.invalidate(weekScheduleProvider);
                                    ref.invalidate(earningsStatsProvider);
                                    ref.invalidate(professorSchedulesProvider);
                                  }

                                  if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                  }

                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        switched
                                            ? 'Centro cambiado a ${tenant.name}'
                                            : 'No pudimos cambiar de centro. '
                                                  'Inténtalo de nuevo.',
                                      ),
                                      backgroundColor: switched
                                          ? null
                                          : colorScheme.error,
                                      duration: Timeouts.snackbarSuccess,
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        );
                      },
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (error, stackTrace) => Text(
                        'No pudimos cargar los centros. '
                        '${FriendlyErrorMessage.from(error)}',
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ),
                  ),
                  const Gap(16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: FrostedPanel.buttonStyle(panelContext),
                      child: const Text('Cerrar'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

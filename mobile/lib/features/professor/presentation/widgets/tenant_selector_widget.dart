import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/providers/tenant_suspension_provider.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/interfaces/interfaces.dart';
import '../../../../features/tenant/infrastructure/providers/tenant_provider_impl.dart';
import '../providers/professor_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/utils/friendly_error_message.dart';
import 'large_text.dart';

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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentTenantId = ref.watch(currentTenantIdProvider);
    final AsyncValue<ITenantInfo?> currentTenant = ref.watch(
      currentTenantProvider,
    );
    final AsyncValue<List<ITenantInfo>> tenantsAsync = ref.watch(
      professorTenantsProvider,
    );

    final tenants = tenantsAsync.value;
    final isHidden = tenants == null
        ? !tenantsAsync.hasError
        : tenants.length == 1;
    if (isHidden) return const SizedBox.shrink();

    return _buildSelectorCard(
      context,
      ref,
      colorScheme,
      currentTenantId,
      currentTenant,
      tenantsAsync,
    );
  }

  Widget _buildSelectorCard(
    BuildContext context,
    WidgetRef ref,
    ColorScheme colorScheme,
    String? currentTenantId,
    AsyncValue<ITenantInfo?> currentTenant,
    AsyncValue<List<ITenantInfo>> tenantsAsync,
  ) {
    return FrostedPanel(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      child: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.business, color: colorScheme.primary, size: 24),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            '¿En qué centro trabajas hoy?',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const Gap(4),
                        currentTenant.when(
                          data: (tenant) => Text(
                            tenant != null
                                ? 'Centro actual: ${tenant.name}'
                                : 'Selecciona un centro',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          loading: () => Text(
                            'Cargando...',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          error: (error, stackTrace) => Text(
                            'Error al cargar centro',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    style: FrostedPanel.buttonStyle(context),
                    icon: const Icon(Icons.arrow_drop_down),
                    tooltip: 'Seleccionar centro',
                    onPressed: () => _showTenantSelectorDialog(context, ref),
                  ),
                ],
              ),
              const Gap(16),
              tenantsAsync.when(
                data: (tenants) {
                  if (tenants.isEmpty) {
                    return Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.onSurface,
                          size: 32,
                        ),
                        const Gap(12),
                        Text(
                          'No tienes centros asignados',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const Gap(8),
                        Text(
                          'Debes ser invitado por un administrador del centro para poder trabajar allí.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  }

                  final matchingTenants = tenants
                      .where((t) => t.id == currentTenantId)
                      .toList();
                  final ITenantInfo currentTenantModel =
                      matchingTenants.isNotEmpty
                      ? matchingTenants.first
                      : tenants.first;

                  final large = isLargeText(context);
                  final changeButton = tenants.length > 1
                      ? OutlinedButton(
                          style: FrostedPanel.buttonStyle(context),
                          onPressed: () =>
                              _showTenantSelectorDialog(context, ref),
                          child: Text(
                            'Cambiar',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : null;

                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: FrostedInk.of(context).well,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (currentTenantModel.logo != null &&
                                currentTenantModel.logo!.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  currentTenantModel.logo!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return TenantSelectorWidget._buildDefaultIcon(
                                      colorScheme,
                                    );
                                  },
                                ),
                              )
                            else
                              TenantSelectorWidget._buildDefaultIcon(
                                colorScheme,
                              ),
                            const Gap(12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        size: 16,
                                        color: colorScheme.primary,
                                      ),
                                      const Gap(4),
                                      Flexible(
                                        child: Text(
                                          currentTenantModel.name,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Gap(2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      currentTenantModel.slug,
                                      softWrap: false,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (currentTenantModel.isSuspended)
                                    Text(
                                      AppStrings.clubSuspended,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.error,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (changeButton != null && !large) changeButton,
                          ],
                        ),
                      ),
                      if (changeButton != null && large) ...[
                        const Gap(12),
                        changeButton,
                      ],
                      const Gap(12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: FrostedInk.of(context).well,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.outline.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            const Gap(8),
                            Expanded(
                              child: Text(
                                'Para unirte a otro centro, debes ser invitado por su administrador.',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, stackTrace) => Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.onErrorContainer,
                        size: 20,
                      ),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          'No pudimos cargar los centros. '
                          '${FriendlyErrorMessage.from(error)}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _buildDefaultIcon(ColorScheme colorScheme) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: colorScheme.primary.withValues(alpha: 0.2),
      ),
      child: Icon(Icons.business, color: colorScheme.primary, size: 20),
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
                                  style: GoogleFonts.inter(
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
                                  if (!isSelected) {
                                    ref
                                        .read(tenantSuspendedProvider.notifier)
                                        .clear();
                                    await ref
                                        .read(tenantNotifierProvider.notifier)
                                        .setTenantWithoutLoading(tenant.id);

                                    ref.invalidate(professorTenantsProvider);
                                    ref.invalidate(professorInfoProvider);
                                    ref.invalidate(professorStudentsProvider);
                                    ref.invalidate(todayScheduleProvider);
                                    ref.invalidate(weekScheduleProvider);
                                    ref.invalidate(earningsStatsProvider);
                                    ref.invalidate(professorSchedulesProvider);

                                    if (dialogContext.mounted) {
                                      Navigator.of(dialogContext).pop();
                                    }

                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Centro cambiado a ${tenant.name}',
                                          ),
                                          duration: Timeouts.snackbarSuccess,
                                        ),
                                      );
                                    }
                                  } else {
                                    if (dialogContext.mounted) {
                                      Navigator.of(dialogContext).pop();
                                    }
                                  }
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

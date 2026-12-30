import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/action_tile_grid.dart';
import '../../../../core/widgets/version_widget.dart';
import '../../../../core/widgets/update_check_wrapper.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../widgets/schedule_widget.dart';
import '../widgets/earnings_widget.dart';
import '../widgets/tenant_selector_widget.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../providers/professor_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ProfessorHomeScreen extends ConsumerStatefulWidget {
  const ProfessorHomeScreen({super.key});

  @override
  ConsumerState<ProfessorHomeScreen> createState() =>
      _ProfessorHomeScreenState();
}

class _ProfessorHomeScreenState extends ConsumerState<ProfessorHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final professorInfo = ref.watch(professorInfoProvider);

    return UpdateCheckWrapper(
      child: FrostedScope(
        palette: FrostedPalette.professor,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Builder(
            builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: BackdropGroup(
                child: RefreshIndicator(
                  edgeOffset: MediaQuery.paddingOf(context).top,
                  notificationPredicate: (notification) =>
                      professorInfo.hasValue && notification.depth == 0,
                  onRefresh: () {
                    ref.invalidate(professorTenantsProvider);
                    return ref
                        .read(professorNotifierProvider.notifier)
                        .refreshAll();
                  },
                  child: SafeArea(
                    bottom: false,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverSafeArea(
                          sliver: SliverPadding(
                            padding: const EdgeInsets.all(16),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildHeader(
                                    context,
                                    professorInfo.whenOrNull(
                                      data: (professor) => professor,
                                    ),
                                  ),
                                  const Gap(16),
                                  professorInfo.when(
                                    data: (professor) => Builder(
                                      builder: (context) =>
                                          _buildProfessorContent(context),
                                    ),
                                    loading: () => const FrostedPanel(
                                      padding: EdgeInsets.all(24),
                                      child: LoadingWidget(
                                        message: AppStrings.loading,
                                      ),
                                    ),
                                    error: (error, stackTrace) =>
                                        _buildError(error),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, professor) {
    return FrostedPanel(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      professor == null ? 'Hola' : 'Hola, ${professor.name}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: FrostedInk.of(context).ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _showProfileMenu(context),
                  icon: const Icon(Icons.account_circle_outlined),
                  tooltip: 'Mi cuenta',
                ),
              ],
            ),
            if (professor != null) const TenantSelectorWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildError(Object error) {
    return FrostedPanel(
      padding: const EdgeInsets.all(24),
      child: Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: FrostedInk.of(context).danger,
            ),
            const Gap(16),
            Text(
              FriendlyErrorMessage.from(error),
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const Gap(24),
            OutlinedButton.icon(
              onPressed: () => ref.invalidate(professorInfoProvider),
              icon: const Icon(Icons.refresh),
              label: const Text(AppStrings.retry),
              style: FrostedPanel.buttonStyle(context, emphasized: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessorContent(BuildContext context) {
    final tenantsAsync = ref.watch(professorTenantsProvider);
    final isSuspended = ref.watch(currentTenantSuspendedProvider);
    final isLoadingTenants = tenantsAsync.isLoading && !tenantsAsync.hasValue;
    final hasTenants = tenantsAsync.value?.isNotEmpty ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSuspended) ...[
          const TenantSuspendedBanner(
            message: AppStrings.clubSuspendedScheduleReadOnly,
          ),
          const Gap(16),
        ],

        if (isLoadingTenants) ...[
          const FrostedPanel(
            padding: EdgeInsets.all(24),
            child: LoadingWidget(message: AppStrings.loading),
          ),
          const Gap(24),
        ],

        if (hasTenants) ...[
          const ScheduleWidget(),
          const Gap(24),

          _buildQuickActions(context),
          const Gap(24),

          const EarningsWidget(),
          const Gap(24),
        ],

        Center(
          child: FrostedPanel(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: VersionBadge(
                showBuildNumber: true,
                margin: EdgeInsets.zero,
              ),
            ),
          ),
        ),

        const Gap(24),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return FrostedGroupPanel(
      title: 'Acciones Rápidas',
      children: [
        ActionTileGrid(
          columnOptions: const [3, 2, 1],
          actions: [
            QuickAction(
              icon: Icons.people,
              title: 'Mis Estudiantes',
              color: Colors.blue,
              onTap: () {
                context.push('/students-list');
              },
            ),
            QuickAction(
              icon: Icons.calendar_today,
              title: 'Mis Horarios',
              color: Colors.green,
              onTap: () {
                context.push('/manage-schedules');
              },
            ),
            if (!isSuspended)
              QuickAction(
                icon: Icons.add_circle,
                title: 'Crear Horario',
                color: Colors.orange,
                onTap: () {
                  context.push('/create-schedule');
                },
              ),
            QuickAction(
              icon: Icons.analytics,
              title: 'Analytics',
              color: Colors.teal,
              onTap: () {
                context.push('/analytics-dashboard');
              },
            ),
            QuickAction(
              icon: Icons.leaderboard,
              title: 'Ranking',
              color: Colors.amber,
              onTap: () {
                context.push('/ranking');
              },
            ),
            QuickAction(
              icon: Icons.price_change,
              title: 'Precios',
              color: Colors.purple,
              onTap: () {
                context.push('/pricing-config');
              },
            ),
          ],
        ),
      ],
    );
  }

  void _showProfileMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: FrostedPanel(
          margin: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: FrostedInk.of(sheetContext).ink.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.person_outline,
                  color: FrostedInk.of(sheetContext).ink,
                ),
                title: const Text('Editar perfil'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/edit-profile');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.palette_outlined,
                  color: FrostedInk.of(sheetContext).ink,
                ),
                title: const Text('Tema'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/theme-settings');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.logout,
                  color: FrostedInk.of(sheetContext).danger,
                ),
                title: Text(
                  'Cerrar Sesión',
                  style: TextStyle(color: FrostedInk.of(sheetContext).danger),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _handleLogout(context);
                },
              ),
              const Gap(12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: FrostedPanel(
          padding: const EdgeInsets.all(24),
          child: Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cerrar sesión',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Gap(16),
                const Text('¿Estás seguro de que quieres cerrar sesión?'),
                const Gap(24),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: FrostedPanel.buttonStyle(context),
                      child: const Text('Cancelar'),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FrostedPanel.buttonStyle(
                        context,
                        emphasized: true,
                      ),
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(authNotifierProvider.notifier).signOut();
        if (context.mounted) {
          context.go('/login');
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No pudimos cerrar sesión. Inténtalo de nuevo.'),
            ),
          );
        }
      }
    }
  }
}

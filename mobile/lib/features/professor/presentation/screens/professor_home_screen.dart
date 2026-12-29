import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/version_widget.dart';
import '../../../../core/widgets/update_check_wrapper.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../widgets/schedule_widget.dart';
import '../widgets/earnings_widget.dart';
import '../widgets/tenant_selector_widget.dart';
import '../widgets/large_text.dart';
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
                  onRefresh: () async {
                    ref.read(professorNotifierProvider.notifier).refreshAll();
                    ref.invalidate(professorTenantsProvider);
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
        builder: (context) => Row(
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
        const TenantSelectorWidget(),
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
          _buildTodaySchedule(context),
          const Gap(24),

          _buildQuickActionsGrid(context),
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

  Widget _buildSectionTitle(BuildContext context, String title) {
    return FrostedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(18),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: FrostedInk.of(context).ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildIconBadge(BuildContext context, IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: FrostedInk.of(context).ink, size: 20),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return _buildCardRows(context, [
      _buildQuickActionCard(
        context: context,
        icon: Icons.people,
        title: 'Mis Estudiantes',
        subtitle: 'Ver lista completa',
        color: Colors.blue,
        onTap: () {
          context.push('/students-list');
        },
      ),
      _buildQuickActionCard(
        context: context,
        icon: Icons.calendar_today,
        title: 'Mis Horarios',
        subtitle: 'Gestionar disponibilidad',
        color: Colors.green,
        onTap: () {
          context.push('/manage-schedules');
        },
      ),
      if (!isSuspended)
        _buildQuickActionCard(
          context: context,
          icon: Icons.add_circle,
          title: 'Crear Horario',
          subtitle: 'Agregar disponibilidad',
          color: Colors.orange,
          onTap: () {
            context.push('/create-schedule');
          },
        ),
      _buildQuickActionCard(
        context: context,
        icon: Icons.analytics,
        title: 'Analytics',
        subtitle: 'Dashboard de métricas',
        color: Colors.teal,
        onTap: () {
          context.push('/analytics-dashboard');
        },
      ),
      _buildQuickActionCard(
        context: context,
        icon: Icons.leaderboard,
        title: 'Ranking',
        subtitle: 'Posiciones y partidos',
        color: Colors.amber,
        onTap: () {
          context.push('/ranking');
        },
      ),
      _buildQuickActionCard(
        context: context,
        icon: Icons.price_change,
        title: 'Precios',
        subtitle: 'Configurar tarifas',
        color: Colors.purple,
        onTap: () {
          context.push('/pricing-config');
        },
      ),
    ]);
  }

  Widget _buildCardRows(BuildContext context, List<Widget> cards) {
    final columns = isLargeText(context) ? 1 : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < cards.length; start += columns) ...[
          if (start > 0) const Gap(12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + columns; i++) ...[
                  if (i > start) const Gap(12),
                  Expanded(
                    child: i < cards.length ? cards[i] : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    return FrostedPanel(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 120),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildIconBadge(context, icon, color),
                const Gap(6),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const Gap(4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTodaySchedule(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Clases'),
        const Gap(16),
        const ScheduleWidget(),
      ],
    );
  }

  void _showProfileMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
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
                  color: FrostedInk.of(context).ink.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.person_outline,
                  color: FrostedInk.of(context).ink,
                ),
                title: const Text('Editar perfil'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/edit-profile');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.palette_outlined,
                  color: FrostedInk.of(context).ink,
                ),
                title: const Text('Tema'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/theme-settings');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.logout,
                  color: FrostedInk.of(context).danger,
                ),
                title: Text(
                  'Cerrar Sesión',
                  style: TextStyle(color: FrostedInk.of(context).danger),
                ),
                onTap: () {
                  Navigator.pop(context);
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

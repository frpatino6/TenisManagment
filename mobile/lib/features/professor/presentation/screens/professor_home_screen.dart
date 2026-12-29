import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/version_widget.dart';
import '../../../../core/widgets/update_check_wrapper.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../widgets/professor_profile_card.dart';
import '../widgets/schedule_widget.dart';
import '../widgets/earnings_widget.dart';
import '../widgets/tenant_selector_widget.dart';
import '../providers/professor_provider.dart';
import '../../../../core/utils/currency_utils.dart';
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
                                const Gap(24),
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
    );
  }

  Widget _buildHeader(BuildContext context, professor) {
    return FrostedPanel(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Builder(
        builder: (context) {
          final ink = FrostedInk.of(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (Navigator.of(context).canPop()) const BackButton(),
                  Icon(Icons.sports_tennis, color: ink.accent),
                  const Gap(12),
                  Expanded(
                    child: Text(
                      AppStrings.professorPanel,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.push('/manage-schedules'),
                    icon: const Icon(Icons.calendar_month),
                    tooltip: AppStrings.viewMySchedules,
                  ),
                  IconButton(
                    onPressed: () => _showProfileMenu(context),
                    icon: const Icon(Icons.account_circle_outlined),
                  ),
                ],
              ),
              if (professor != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                  child: _buildWelcomeSection(context, professor),
                ),
            ],
          );
        },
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
              error.toString(),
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
    final hasTenants = tenantsAsync.maybeWhen(
      data: (tenants) => tenants.isNotEmpty,
      orElse: () => false,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tenant selector for professors with multiple centers
        const TenantSelectorWidget(),
        if (isSuspended) ...[
          const Gap(12),
          const TenantSuspendedBanner(
            message: AppStrings.clubSuspendedScheduleReadOnly,
          ),
        ],
        const Gap(24),

        const ProfessorProfileCard(),
        const Gap(24),

        if (hasTenants) ...[
          _buildTodaySchedule(context),
          const Gap(24),

          _buildQuickActionsGrid(context),
          const Gap(24),

          _buildQuickStats(context),
          const Gap(24),

          _buildEarningsSection(context),
          const Gap(24),
        ],

        Center(
          child:
              FrostedPanel(
                    padding: const EdgeInsets.all(8),
                    child: VersionBadge(
                      showBuildNumber: true,
                      margin: EdgeInsets.zero,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 1200.ms)
                  .slideY(begin: 0.2, end: 0),
        ),

        const Gap(24),
      ],
    );
  }

  Widget _buildWelcomeSection(BuildContext context, professor) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.welcomeProfessorWithName(professor.name),
          style: textTheme.headlineSmall?.copyWith(
            color: ink,
            fontWeight: FontWeight.bold,
          ),
        ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.2, end: 0),
        const Gap(8),
        Text(
              'Gestiona tus clases y estudiantes de manera eficiente',
              style: textTheme.bodyLarge?.copyWith(color: ink),
            )
            .animate()
            .fadeIn(duration: 600.ms, delay: 200.ms)
            .slideX(begin: -0.2, end: 0),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return FrostedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(18),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: FrostedInk.of(context).ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final professorInfo = ref.watch(professorInfoProvider);
    final todaySchedule = ref.watch(todayScheduleProvider);
    final earningsStats = ref.watch(earningsStatsProvider);

    return professorInfo.when(
      data: (professor) {
        return todaySchedule.when(
          data: (classes) {
            return earningsStats.when(
              data: (earnings) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(
                      context,
                      'Estadísticas Rápidas',
                    ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                    const Gap(16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Estudiantes',
                            professor.totalStudents.toString(),
                            Icons.people_outline,
                            colorScheme.primary,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Clases Hoy',
                            classes.length.toString(),
                            Icons.schedule_outlined,
                            colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Ganancias',
                            CurrencyUtils.format(
                              (earnings['weeklyEarnings'] ?? 0).toDouble(),
                            ),
                            Icons.attach_money_outlined,
                            Colors.green,
                          ),
                        ),
                        const Gap(12),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            'Rating',
                            professor.rating.toStringAsFixed(1),
                            Icons.star_outline,
                            Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
              loading: () => _buildLoadingStats(context),
              error: (error, stackTrace) => _buildErrorStats(context, error),
            );
          },
          loading: () => _buildLoadingStats(context),
          error: (error, stackTrace) => _buildErrorStats(context, error),
        );
      },
      loading: () => _buildLoadingStats(context),
      error: (error, stackTrace) => _buildErrorStats(context, error),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final ink = FrostedInk.of(context).ink;

    return FrostedPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIconBadge(context, icon, color),
              const Gap(8),
              Text(
                value,
                style: textTheme.titleLarge?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(title, style: textTheme.bodySmall?.copyWith(color: ink)),
            ],
          ),
        )
        .animate()
        .scale(duration: 400.ms, curve: Curves.easeOut)
        .fadeIn(duration: 300.ms);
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

    return GridView.count(
      padding: EdgeInsets.zero,
      primary: false,
      clipBehavior: Clip.none,
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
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
      ],
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms);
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
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildIconBadge(context, icon, color),
                  const Gap(6),
                  Text(
                    title,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Gap(4),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(color: ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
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
        _buildSectionTitle(
          context,
          'Horarios de Hoy',
        ).animate().fadeIn(duration: 400.ms, delay: 800.ms),
        const Gap(16),
        const ScheduleWidget(),
      ],
    );
  }

  Widget _buildEarningsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
          context,
          'Ganancias del Mes',
        ).animate().fadeIn(duration: 400.ms, delay: 1000.ms),
        const Gap(16),
        const EarningsWidget(),
      ],
    );
  }

  Widget _buildLoadingStats(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Estadísticas Rápidas'),
        const Gap(16),
        const FrostedPanel(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    );
  }

  Widget _buildErrorStats(BuildContext context, error) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Estadísticas Rápidas'),
        const Gap(16),
        FrostedPanel(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Error al cargar estadísticas: $error',
              style: TextStyle(color: FrostedInk.of(context).danger),
            ),
          ),
        ),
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
                title: const Text('Perfil'),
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
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error al cerrar sesión: $e')));
        }
      }
    }
  }
}

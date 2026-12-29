import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../providers/tenant_admin_provider.dart';
import '../../domain/models/tenant_metrics_model.dart';
import '../../domain/models/onboarding_status_model.dart';
import '../widgets/day_summary_card.dart';
import '../widgets/join_code_dialog.dart';
import '../widgets/directory_listing_switch.dart';
import '../../../matches/presentation/widgets/club_pending_matches_panel.dart';

class TenantAdminHomeScreen extends ConsumerWidget {
  const TenantAdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(tenantMetricsProvider);
    ref.watch(onboardingStatusProvider);

    ref.listen<AsyncValue<OnboardingStatusModel>>(onboardingStatusProvider, (
      previous,
      next,
    ) {
      final status = next.value;
      final previousStatus = previous?.value;
      if (status == null || status.isComplete) return;
      if (previousStatus != null && !previousStatus.isComplete) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.push('/tenant-admin/onboarding');
        }
      });
    });

    return FrostedScope(
      palette: FrostedPalette.admin,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: metricsAsync.when(
          data: (metrics) => Builder(
            builder: (context) => _buildDashboard(context, metrics, ref),
          ),
          loading: () => const Center(
            child: FrostedPanel(
              margin: EdgeInsets.all(16),
              padding: EdgeInsets.all(24),
              child: IntrinsicHeight(
                child: LoadingWidget(message: 'Cargando métricas...'),
              ),
            ),
          ),
          error: (error, stackTrace) {
            // Check if it's an authentication error
            if (error is AuthException) {
              // Redirect to login on auth errors
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) {
                  context.go('/login');
                }
              });
              return const SizedBox.shrink();
            }
            return Center(
              child: FrostedPanel(
                margin: const EdgeInsets.all(16),
                child: IntrinsicHeight(
                  child: AppErrorWidget.fromError(
                    error,
                    onRetry: () => ref.invalidate(tenantMetricsProvider),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    TenantMetricsModel metrics,
    WidgetRef ref,
  ) {
    final insets = MediaQuery.paddingOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: BackdropGroup(
        child: RefreshIndicator(
          edgeOffset: insets.top,
          onRefresh: () async {
            ref.invalidate(tenantMetricsProvider);
            ref.invalidate(daySummaryProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverSafeArea(
                sliver: SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(context, ref),
                        const Gap(24),
                        const DaySummaryCard(),
                        const Gap(16),
                        const ClubPendingMatchesPanel(),
                        _buildQuickActionsSection(context),
                        const Gap(24),
                        _buildTopProfessorsSection(context, metrics),
                        const Gap(24),
                        _buildMetricsGrid(context, metrics),
                        const Gap(24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return FrostedPanel(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final ink = FrostedInk.of(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (Navigator.of(context).canPop()) const BackButton(),
                  Icon(Icons.admin_panel_settings, color: ink.accent, size: 32),
                  const Gap(12),
                  Expanded(
                    child: Text(
                      'Panel de Administración',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showProfileMenu(context, ref),
                    icon: const Icon(Icons.account_circle_outlined),
                  ),
                ],
              ),
              const Gap(8),
              Text(
                'Gestiona tu centro deportivo',
                style: theme.textTheme.bodyMedium?.copyWith(color: ink.ink),
              ),
              const Gap(16),
              OutlinedButton.icon(
                onPressed: () {
                  context.push('/tenant-admin-home/config');
                },
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Configurar Centro'),
                style: FrostedPanel.buttonStyle(context, emphasized: true),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return FrostedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(18),
      child: Builder(
        builder: (context) => Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: FrostedInk.of(context).ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildIconWell(BuildContext context, IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 18, color: FrostedInk.of(context).ink),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, metrics) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Métricas Principales'),
        const Gap(16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          clipBehavior: Clip.none,
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            _buildMetricCard(
              context,
              'Pagos',
              metrics.payments.total.toString(),
              Icons.payment,
              Colors.teal,
              onTap: () => context.push('/tenant-admin-home/payments'),
              hint: 'Ver detalle',
            ),
            _buildMetricCard(
              context,
              'Reservas',
              metrics.bookings.total.toString(),
              Icons.calendar_today,
              Colors.blue,
            ),
            _buildMetricCard(
              context,
              'Ingresos',
              CurrencyUtils.format(metrics.payments.revenue.toDouble()),
              Icons.attach_money,
              Colors.green,
            ),
            _buildMetricCard(
              context,
              'Por cobrar',
              CurrencyUtils.format(metrics.payments.receivable.toDouble()),
              Icons.pending_actions,
              Colors.amber,
            ),
            _buildMetricCard(
              context,
              'Saldo a favor de alumnos',
              CurrencyUtils.format(metrics.payments.studentCredit.toDouble()),
              Icons.account_balance_wallet_outlined,
              Colors.indigo,
            ),
            _buildMetricCard(
              context,
              'Profesores',
              metrics.users.professors.toString(),
              Icons.person,
              Colors.orange,
            ),
            _buildMetricCard(
              context,
              'Estudiantes',
              metrics.users.students.toString(),
              Icons.people,
              Colors.purple,
            ),
            _buildMetricCard(
              context,
              'Canchas',
              metrics.courts.total.toString(),
              Icons.sports_tennis,
              Colors.red,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
    String? hint,
  }) {
    return FrostedPanel(
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final ink = FrostedInk.of(context);

          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildIconWell(context, icon, color),
                    const Gap(12),
                    Text(
                      value,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Gap(4),
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink.ink,
                      ),
                    ),
                    if (hint != null) ...[
                      const Gap(4),
                      Row(
                        children: [
                          Text(
                            hint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: ink.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Gap(2),
                          Icon(
                            Icons.chevron_right,
                            size: 14,
                            color: ink.accent,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopProfessorsSection(BuildContext context, metrics) {
    if (metrics.topProfessors.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Profesores Más Activos'),
        const Gap(16),
        ...metrics.topProfessors.map(
          (professor) => FrostedPanel(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            child: Builder(
              builder: (context) {
                final theme = Theme.of(context);
                final ink = FrostedInk.of(context);

                return Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: ink.accent.withValues(alpha: 0.1),
                      child: Icon(Icons.person, color: ink.accent),
                    ),
                    const Gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            professor.professorName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ink.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${professor.bookingsCount} reservas',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: ink.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Accesos Rápidos'),
        const Gap(16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          clipBehavior: Clip.none,
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.3,
          children: [
            _buildQuickActionCard(
              context,
              title: 'Reservas',
              subtitle: 'Ver reservas',
              icon: Icons.calendar_today,
              color: Colors.purple,
              onTap: () => context.push('/tenant-admin-home/bookings'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Vista Canchas',
              subtitle: 'Grilla por cancha y hora',
              icon: Icons.grid_view_rounded,
              color: Colors.indigo,
              onTap: () => context.push('/tenant-admin-home/bookings/grid'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Profesores',
              subtitle: 'Gestionar profesores',
              icon: Icons.people,
              color: Colors.blue,
              onTap: () => context.push('/tenant-admin-home/professors'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Canchas',
              subtitle: 'Gestionar canchas',
              icon: Icons.sports_tennis,
              color: Colors.green,
              onTap: () => context.push('/tenant-admin-home/courts'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Estudiantes',
              subtitle: 'Gestionar estudiantes',
              icon: Icons.people_outline,
              color: Colors.orange,
              onTap: () => context.push('/tenant-admin-home/students'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Facturación',
              subtitle: 'Ver ingresos',
              icon: Icons.bar_chart,
              color: Colors.teal,
              onTap: () => context.push('/tenant-admin-home/bookings/stats'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Deudas',
              subtitle: 'Reporte deudores',
              icon: Icons.money_off_rounded,
              color: Colors.red,
              onTap: () => context.push('/tenant-admin-home/reports/debts'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Torneos',
              subtitle: 'Gestionar torneos',
              icon: Icons.emoji_events,
              color: const Color(0xFFFFD700),
              onTap: () => context.push('/tournaments'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Ranking',
              subtitle: 'Posiciones y partidos',
              icon: Icons.leaderboard,
              color: Colors.amber,
              onTap: () => context.push('/ranking'),
            ),
            _buildQuickActionCard(
              context,
              title: 'Código del club',
              subtitle: 'Invitar alumnos',
              icon: Icons.qr_code,
              color: Colors.teal,
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const JoinCodeDialog(),
              ),
            ),
            _buildQuickActionCard(
              context,
              title: 'Cobros online',
              subtitle: 'Configurar Wompi',
              icon: Icons.credit_card,
              color: Colors.deepOrange,
              onTap: () => context.push('/tenant-admin-home/payment-settings'),
            ),
          ],
        ),
        const Gap(16),
        const DirectoryListingSwitch(),
      ],
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return FrostedPanel(
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final ink = FrostedInk.of(context);

          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildIconWell(context, icon, color),
                    const Gap(6),
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Gap(4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ink.ink,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showProfileMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: FrostedPanel(
          margin: const EdgeInsets.all(16),
          child: Builder(
            builder: (context) => Column(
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
                    Icons.palette_outlined,
                    color: FrostedInk.of(context).ink,
                  ),
                  title: const Text('Configuración de Tema'),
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
                    _handleLogout(context, ref);
                  },
                ),
                const Gap(12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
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

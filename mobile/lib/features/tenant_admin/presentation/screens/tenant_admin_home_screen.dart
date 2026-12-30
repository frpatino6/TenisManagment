import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/friendly_error_message.dart';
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
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/action_tile_grid.dart';
import '../../../matches/presentation/widgets/club_pending_matches_panel.dart';

class TenantAdminHomeScreen extends ConsumerWidget {
  const TenantAdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(tenantMetricsProvider);
    ref.watch(onboardingStatusProvider);

    if (metricsAsync.error is AuthException) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go('/login');
        }
      });
    }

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
        body: metricsAsync.error is AuthException
            ? const SizedBox.shrink()
            : Builder(
                builder: (context) =>
                    _buildDashboard(context, metricsAsync, ref),
              ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    AsyncValue<TenantMetricsModel> metricsAsync,
    WidgetRef ref,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: BackdropGroup(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(tenantMetricsProvider);
              ref.invalidate(daySummaryProvider);
              ref.invalidate(tenantInfoProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverSafeArea(
                  top: false,
                  sliver: SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(context, ref),
                          const Gap(16),
                          const ClubPendingMatchesPanel(),
                          const DaySummaryCard(),
                          const Gap(16),
                          _buildQuickActionsSection(context),
                          const Gap(16),
                          ...metricsAsync.when(
                            skipLoadingOnRefresh: !metricsAsync.hasError,
                            loading: () => [_buildMetricsLoading()],
                            error: (error, stackTrace) => [
                              _buildMetricsError(error, ref),
                            ],
                            data: (metrics) => [
                              _buildMetricsSection(context, metrics),
                              if (metrics.topProfessors.isNotEmpty) ...[
                                const Gap(16),
                                _buildTopProfessorsSection(context, metrics),
                              ],
                            ],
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
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    final clubName = ref.watch(tenantInfoProvider).value?.name.trim() ?? '';

    return FrostedPanel(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Builder(
        builder: (context) => Row(
          children: [
            if (Navigator.of(context).canPop()) const BackButton(),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  clubName.isEmpty ? 'Panel de Administración' : clubName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: FrostedInk.of(context).ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: () => _showProfileMenu(context, ref),
              icon: const Icon(Icons.account_circle_outlined),
              tooltip: 'Mi cuenta',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsLoading() {
    return const FrostedPanel(
      padding: EdgeInsets.all(24),
      child: LoadingWidget(message: 'Cargando métricas...'),
    );
  }

  Widget _buildMetricsError(Object error, WidgetRef ref) {
    return FrostedPanel(
      child: AppErrorWidget.fromError(
        error,
        message: FriendlyErrorMessage.from(error),
        onRetry: () => ref.invalidate(tenantMetricsProvider),
      ),
    );
  }

  Widget _buildMetricsSection(
    BuildContext context,
    TenantMetricsModel metrics,
  ) {
    return FrostedGroupPanel(
      title: 'Totales del club',
      children: [
        _buildRow(
          title: 'Pagos desde el inicio',
          value: metrics.payments.total.toString(),
          icon: Icons.payment,
          color: Colors.teal,
          onTap: () => context.push('/tenant-admin-home/payments'),
        ),
        _buildRow(
          title: 'Ingresos desde el inicio',
          value: CurrencyUtils.format(metrics.payments.revenue.toDouble()),
          icon: Icons.attach_money,
          color: Colors.green,
        ),
        _buildRow(
          title: 'Profesores activos',
          value: metrics.users.professors.toString(),
          icon: Icons.person,
          color: Colors.orange,
        ),
        _buildRow(
          title: 'Estudiantes activos',
          value: metrics.users.students.toString(),
          icon: Icons.people,
          color: Colors.purple,
        ),
        _buildRow(
          title: 'Canchas activas',
          value: metrics.courts.total.toString(),
          icon: Icons.sports_tennis,
          color: Colors.red,
        ),
      ],
    );
  }

  Widget _buildRow({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final ink = FrostedInk.of(context);

        final content = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              FrostedIconWell(icon: icon, color: color),
              const Gap(12),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink.ink,
                      ),
                    ),
                    Text(
                      value,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(8),
              SizedBox(
                width: 20,
                child: onTap == null
                    ? null
                    : Icon(Icons.chevron_right, size: 20, color: ink.accent),
              ),
            ],
          ),
        );

        return MergeSemantics(
          child: onTap == null
              ? content
              : Semantics(
                  button: true,
                  child: InkWell(onTap: onTap, child: content),
                ),
        );
      },
    );
  }

  Widget _buildTopProfessorsSection(
    BuildContext context,
    TenantMetricsModel metrics,
  ) {
    return FrostedGroupPanel(
      title: 'Profesores Más Activos',
      children: [
        for (final professor in metrics.topProfessors)
          Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final ink = FrostedInk.of(context);
              final count = professor.bookingsCount;

              return MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      FrostedIconWell(icon: Icons.person, color: ink.accent),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              professor.professorName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ink.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '$count ${count == 1 ? 'reserva' : 'reservas'} en total',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: ink.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FrostedGroupPanel(
          title: 'Día a día',
          children: [
            ActionTileGrid(
              columnOptions: const [4, 2, 1],
              actions: [
                QuickAction(
                  title: 'Reservas',
                  icon: Icons.calendar_today,
                  color: Colors.purple,
                  onTap: () => context.push('/tenant-admin-home/bookings'),
                ),
                QuickAction(
                  title: 'Vista Canchas',
                  icon: Icons.grid_view_rounded,
                  color: Colors.indigo,
                  onTap: () => context.push('/tenant-admin-home/bookings/grid'),
                ),
                QuickAction(
                  title: 'Deudas',
                  icon: Icons.money_off_rounded,
                  color: Colors.red,
                  onTap: () => context.push('/tenant-admin-home/reports/debts'),
                ),
                QuickAction(
                  title: 'Facturación',
                  icon: Icons.bar_chart,
                  color: Colors.teal,
                  onTap: () =>
                      context.push('/tenant-admin-home/bookings/stats'),
                ),
              ],
            ),
          ],
        ),
        const Gap(16),
        FrostedGroupPanel(
          title: 'Gestión',
          children: [
            ActionTileGrid(
              columnOptions: const [3, 2, 1],
              actions: [
                QuickAction(
                  title: 'Canchas',
                  icon: Icons.sports_tennis,
                  color: Colors.green,
                  onTap: () => context.push('/tenant-admin-home/courts'),
                ),
                QuickAction(
                  title: 'Profesores',
                  icon: Icons.people,
                  color: Colors.blue,
                  onTap: () => context.push('/tenant-admin-home/professors'),
                ),
                QuickAction(
                  title: 'Estudiantes',
                  icon: Icons.people_outline,
                  color: Colors.orange,
                  onTap: () => context.push('/tenant-admin-home/students'),
                ),
                QuickAction(
                  title: 'Torneos',
                  icon: Icons.emoji_events,
                  color: const Color(0xFFFFD700),
                  onTap: () => context.push('/tournaments'),
                ),
                QuickAction(
                  title: 'Ranking',
                  icon: Icons.leaderboard,
                  color: Colors.amber,
                  onTap: () => context.push('/ranking'),
                ),
              ],
            ),
          ],
        ),
        const Gap(16),
        FrostedGroupPanel(
          title: 'Club',
          children: [
            ActionTileGrid(
              columnOptions: const [3, 2, 1],
              actions: [
                QuickAction(
                  title: 'Configurar centro',
                  icon: Icons.settings_outlined,
                  color: Colors.blueGrey,
                  onTap: () => context.push('/tenant-admin-home/config'),
                ),
                QuickAction(
                  title: 'Código del club',
                  icon: Icons.qr_code,
                  color: Colors.teal,
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => const JoinCodeDialog(),
                  ),
                ),
                QuickAction(
                  title: 'Cobros online',
                  icon: Icons.credit_card,
                  color: Colors.deepOrange,
                  onTap: () =>
                      context.push('/tenant-admin-home/payment-settings'),
                ),
              ],
            ),
            const Divider(height: 8, indent: 16, endIndent: 16),
            const DirectoryListingSwitch(),
          ],
        ),
      ],
    );
  }

  void _showProfileMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: FrostedPanel(
          margin: const EdgeInsets.all(16),
          child: Builder(
            builder: (sheetContext) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: FrostedInk.of(
                        sheetContext,
                      ).ink.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.palette_outlined,
                      color: FrostedInk.of(sheetContext).ink,
                    ),
                    title: const Text('Configuración de Tema'),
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
                      style: TextStyle(
                        color: FrostedInk.of(sheetContext).danger,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _handleLogout(context, ref);
                    },
                  ),
                  const Gap(12),
                ],
              ),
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

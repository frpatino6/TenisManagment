import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/models/recent_activity_model.dart';
import '../providers/student_provider.dart';
import '../utils/activity_text.dart';

class RecentActivityScreen extends ConsumerStatefulWidget {
  const RecentActivityScreen({super.key});

  @override
  ConsumerState<RecentActivityScreen> createState() =>
      _RecentActivityScreenState();
}

class _RecentActivityScreenState extends ConsumerState<RecentActivityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _typeFilter;
  String? _lastRouteName;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final currentRouteName = route?.settings.name;

    if (route != null &&
        route.isCurrent &&
        currentRouteName != null &&
        currentRouteName != _lastRouteName) {
      _lastRouteName = currentRouteName;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.invalidate(recentActivitiesTabProvider(_typeFilter));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FrostedScaffold(
      title: Text(
        AppStrings.recentActivity,
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.invalidate(recentActivitiesTabProvider(_typeFilter));
            if (_tabController.index == 1) {
              ref.invalidate(activityHistoryProvider(_typeFilter));
            }
          },
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        onTap: (index) {
          if (index == 1 && _tabController.previousIndex == 0) {
            ref.read(activityHistoryProvider(_typeFilter));
          }
        },
        tabs: const [
          Tab(icon: Icon(Icons.access_time, size: 20), text: 'Recientes'),
          Tab(icon: Icon(Icons.history, size: 20), text: 'Historial'),
        ],
      ),
      body: Builder(
        builder: (context) => TabBarView(
          controller: _tabController,
          children: [_buildRecentTab(context), _buildHistoryTab(context)],
        ),
      ),
    );
  }

  Widget _buildRecentTab(BuildContext context) {
    return Column(
      children: [
        _buildFilterChips(),
        Expanded(
          child: ref
              .watch(recentActivitiesTabProvider(_typeFilter))
              .when(
                data: (activities) {
                  if (activities.isEmpty) {
                    return _buildEmptyState(
                      context,
                      'No hay actividades recientes',
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(recentActivitiesTabProvider(_typeFilter));
                    },
                    child: _buildRecentList(context, activities),
                  );
                },
                loading: () => const LoadingWidget(),
                error: (error, stack) => FrostedSurface(
                  margin: const EdgeInsets.all(16),
                  child: AppErrorWidget.fromError(
                    error,
                    onRetry: () => ref.invalidate(
                      recentActivitiesTabProvider(_typeFilter),
                    ),
                  ),
                ),
              ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    return Column(
      children: [
        _buildFilterChips(),
        Expanded(
          child: ref
              .watch(activityHistoryProvider(_typeFilter))
              .when(
                data: (activities) {
                  if (activities.isEmpty) {
                    return _buildEmptyState(
                      context,
                      'No hay actividades en el historial',
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(activityHistoryProvider(_typeFilter));
                    },
                    child: _buildHistoryList(context, activities),
                  );
                },
                loading: () => const LoadingWidget(),
                error: (error, stack) => FrostedSurface(
                  margin: const EdgeInsets.all(16),
                  child: AppErrorWidget.fromError(
                    error,
                    onRetry: () =>
                        ref.invalidate(activityHistoryProvider(_typeFilter)),
                  ),
                ),
              ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('Todas', null),
            const Gap(8),
            _buildFilterChip('Reservas', 'booking'),
            const Gap(8),
            _buildFilterChip('Pagos', 'payment'),
            const Gap(8),
            _buildFilterChip('Solicitudes', 'service_request'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value) {
    final isSelected = _typeFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _typeFilter = selected ? value : null;
        });
        ref.invalidate(recentActivitiesTabProvider(_typeFilter));
        if (_tabController.index == 1) {
          ref.invalidate(activityHistoryProvider(_typeFilter));
        }
      },
    );
  }

  Widget _buildRecentList(
    BuildContext context,
    List<RecentActivityModel> activities,
  ) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = startOfToday.add(const Duration(days: 1));
    final startOfWeek = startOfToday.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    final todayActivities = <RecentActivityModel>[];
    final thisWeekActivities = <RecentActivityModel>[];
    final olderActivities = <RecentActivityModel>[];

    for (final activity in activities) {
      final activityDate = DateTime(
        activity.date.year,
        activity.date.month,
        activity.date.day,
      );

      if (activityDate.isAtSameMomentAs(startOfToday) ||
          (activityDate.isAfter(startOfToday) &&
              activityDate.isBefore(endOfToday))) {
        todayActivities.add(activity);
      } else if (activityDate.compareTo(startOfWeek) >= 0 &&
          activityDate.compareTo(endOfWeek) < 0) {
        thisWeekActivities.add(activity);
      } else {
        olderActivities.add(activity);
      }
    }

    final groups = [
      ('Hoy', todayActivities),
      ('Esta Semana', thisWeekActivities),
      ('Más antiguas', olderActivities),
    ].where((group) => group.$2.isNotEmpty).toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (title, items)) in groups.indexed) ...[
            if (index > 0) const Gap(16),
            GlassListGroup(
              title: title,
              detail: items.length == 1
                  ? '1 actividad'
                  : '${items.length} actividades',
              rows: [for (final activity in items) _buildActivityRow(activity)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryList(
    BuildContext context,
    List<RecentActivityModel> activities,
  ) {
    final sortedActivities = List<RecentActivityModel>.from(activities)
      ..sort((a, b) => b.date.compareTo(a.date));

    return CustomScrollView(
      slivers: [
        GlassSliverList(
          itemCount: sortedActivities.length,
          itemBuilder: (context, index) =>
              _buildActivityRow(sortedActivities[index]),
        ),
      ],
    );
  }

  Widget _buildActivityRow(RecentActivityModel activity) {
    return GlassListRow(
      leading: GlassListIconBlock(icon: _getIconFromString(activity.icon)),
      title: activity.title,
      subtitles: [
        if (activityDescription(activity.description).isNotEmpty)
          activityDescription(activity.description),
        activity.timeAgo,
      ],
      status: GlassListStatus(
        icon: _getStatusIcon(activity.status),
        label: _getStatusLabel(activity.status),
        isError: activity.status.toLowerCase() == 'cancelled',
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: FrostedSurface(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(32),
        child: Builder(
          builder: (context) {
            final theme = Theme.of(context);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.history, size: 64),
                const Gap(16),
                Text(
                  message,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const Gap(8),
                Text(
                  'Tus actividades aparecerán aquí',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  IconData _getIconFromString(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'calendar_today':
        return Icons.calendar_today;
      case 'payment':
        return Icons.payment;
      case 'support_agent':
        return Icons.support_agent;
      case 'sports_tennis':
        return Icons.sports_tennis;
      case 'book_online':
        return Icons.book_online;
      default:
        return Icons.info;
    }
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return 'Confirmado';
      case 'pending':
        return 'Pendiente';
      case 'cancelled':
        return 'Cancelado';
      case 'completed':
        return 'Completado';
      case 'requested':
        return 'Solicitado';
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'pending':
      case 'requested':
        return Icons.pending;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }
}

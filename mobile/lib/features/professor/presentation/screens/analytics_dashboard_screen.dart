import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../providers/analytics_provider.dart';
import '../../domain/models/analytics_error.dart';
import '../widgets/analytics_metric_card.dart';
import '../widgets/analytics_chart_widget.dart';
import '../widgets/analytics_filter_bar.dart';
import '../widgets/analytics_loading_widget.dart';
import '../widgets/analytics_error_widget.dart';
import 'metric_detail_screen.dart';

class AnalyticsDashboardScreen extends ConsumerStatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  ConsumerState<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState
    extends ConsumerState<AnalyticsDashboardScreen> {
  Map<String, String?> _filters = {
    'period': 'month',
    'serviceType': null,
    'status': null,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAnalytics();
    });
  }

  void _refreshAnalytics() {
    final period = _filters['period'] ?? 'month';

    ref.invalidate(analyticsOverviewProvider(_filters));
    ref.invalidate(analyticsRevenueProvider(period));
    ref.invalidate(analyticsBookingsProvider(period));
    ref.invalidate(analyticsStudentsProvider(period));
  }

  void _updateFilters(Map<String, String?> newFilters) {
    setState(() {
      _filters = newFilters;
    });
    _refreshAnalytics();
  }

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(analyticsOverviewProvider(_filters));

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Dashboard de Analytics'),
      ),
      actions: [
        IconButton(
          onPressed: _refreshAnalytics,
          icon: const Icon(Icons.refresh),
          tooltip: 'Actualizar datos',
        ),
      ],
      body: Builder(
        builder: (context) => analyticsAsync.when(
          data: (analytics) => _buildDashboard(context, analytics),
          loading: () => _buildLoadingState(context),
          error: (error, stackTrace) => _buildErrorState(context, error),
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, analytics) {
    return RefreshIndicator(
      onRefresh: () async {
        _refreshAnalytics();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnalyticsFilterBar(
              selectedPeriod: _filters['period'] ?? 'month',
              selectedServiceType: _filters['serviceType'],
              selectedStatus: _filters['status'],
              onPeriodChanged: (period) {
                _updateFilters({..._filters, 'period': period});
              },
              onServiceTypeChanged: (serviceType) {
                _updateFilters({..._filters, 'serviceType': serviceType});
              },
              onStatusChanged: (status) {
                _updateFilters({..._filters, 'status': status});
              },
              onRefresh: _refreshAnalytics,
            ),
            const Gap(16),
            _buildMetricsSection(
              context,
              analytics.metrics,
              analytics.lastUpdated,
            ),
            const Gap(24),
            _buildChartsSection(context, analytics.charts),
          ],
        ),
      ),
    );
  }

  Widget _buildLastUpdatedInfo(BuildContext context, DateTime lastUpdated) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Icon(Icons.update, size: 16, color: theme.colorScheme.onSurface),
          const Gap(8),
          Expanded(
            child: Text(
              'Última actualización: ${_formatDateTime(lastUpdated)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsSection(
    BuildContext context,
    metrics,
    DateTime lastUpdated,
  ) {
    return GlassListGroup(
      title: 'Métricas Principales',
      rows: [
        if (metrics.isEmpty)
          const AnalyticsSkeletonLoading(
            itemCount: 4,
            type: SkeletonType.metric,
          )
        else
          for (var index = 0; index < metrics.length; index++)
            AnalyticsMetricCard(
              key: ValueKey(
                'metric_${metrics[index].title}_${metrics[index].icon}_$index',
              ),
              metric: metrics[index],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        MetricDetailScreen(metric: metrics[index]),
                  ),
                );
              },
            ),
        Builder(
          builder: (context) => _buildLastUpdatedInfo(context, lastUpdated),
        ),
      ],
    );
  }

  Widget _buildChartsSection(BuildContext context, charts) {
    if (charts.isEmpty) {
      return _buildEmptyChartsState(context);
    }

    return GlassListGroup(
      title: 'Análisis Detallado',
      rows: [
        for (final chart in charts)
          AnalyticsChartWidget(chartData: chart, height: 250),
      ],
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return AnalyticsLoadingWidget(
      type: LoadingType.overview,
      title: 'Cargando Dashboard de Analytics',
      subtitle: 'Obteniendo métricas y gráficos actualizados',
      steps: [
        'Conectando con el servidor',
        'Obteniendo datos de métricas',
        'Generando gráficos',
        'Finalizando carga',
      ],
      currentStep: 2,
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    AnalyticsError? analyticsError;
    try {
      if (error is AnalyticsError) {
        analyticsError = error;
      } else {
        analyticsError = AnalyticsError(
          type: AnalyticsErrorType.unknownError,
          message: 'Error al cargar analytics',
          details: error.toString(),
          endpoint: 'analytics-overview',
          timestamp: DateTime.now(),
        );
      }
    } catch (e) {
      analyticsError = AnalyticsError(
        type: AnalyticsErrorType.unknownError,
        message: 'Error inesperado',
        details: error.toString(),
        endpoint: 'analytics-overview',
        timestamp: DateTime.now(),
      );
    }

    return AnalyticsErrorWidget(
      error: analyticsError,
      onRetry: _refreshAnalytics,
      showDetails: true,
    );
  }

  Widget _buildEmptyChartsState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: FrostedSurface(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bar_chart_outlined,
              size: 64,
              color: colorScheme.onSurfaceVariant,
            ),
            const Gap(16),
            Text(
              'No hay datos de gráficos disponibles',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const Gap(8),
            Text(
              'Los gráficos aparecerán cuando tengas más datos.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Hace un momento';
    } else if (difference.inMinutes < 60) {
      return 'Hace ${difference.inMinutes} minutos';
    } else if (difference.inHours < 24) {
      return 'Hace ${difference.inHours} horas';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}

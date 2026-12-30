import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../providers/tenant_admin_provider.dart';
import '../../domain/exceptions/court_exceptions.dart';
import '../../domain/models/tenant_court_model.dart';
import '../widgets/court_blocks_sheet.dart';

enum CourtFilter { all, active, inactive }

class TenantCourtsListScreen extends ConsumerStatefulWidget {
  const TenantCourtsListScreen({super.key});

  @override
  ConsumerState<TenantCourtsListScreen> createState() =>
      _TenantCourtsListScreenState();
}

class _TenantCourtsListScreenState
    extends ConsumerState<TenantCourtsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;
  CourtFilter _selectedFilter = CourtFilter.all;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(Timeouts.debounceSearch, () {
      setState(() {
        _searchQuery = value;
      });
    });
  }

  Future<void> _refreshCourts() async {
    ref.invalidate(tenantCourtsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final courtsAsync = ref.watch(tenantCourtsProvider);

    final filteredBySearch = ref.watch(
      filteredTenantCourtsProvider(_searchQuery),
    );
    final filteredByStatus = ref.watch(
      filteredTenantCourtsByStatusProvider(
        _selectedFilter == CourtFilter.active
            ? 'active'
            : _selectedFilter == CourtFilter.inactive
            ? 'inactive'
            : 'all',
      ),
    );

    // Combine filters
    final List<TenantCourtModel> finalFilteredList = filteredBySearch
        .where((court) => filteredByStatus.contains(court))
        .toList();

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Gestión de Canchas'),
      ),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.calendar_view_day),
          onPressed: () => context.push('/tenant-admin-home/courts/calendar'),
          tooltip: 'Calendario de canchas',
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _refreshCourts,
          tooltip: 'Actualizar lista',
        ),
      ],
      body: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return Column(
            children: [
              FrostedSurface(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Buscar por nombre, tipo o descripción...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                              )
                            : null,
                      ),
                      onChanged: _onSearchChanged,
                    ),
                    const Gap(16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: _selectedFilter == CourtFilter.all,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedFilter = CourtFilter.all;
                              });
                            }
                          },
                          labelStyle: TextStyle(color: colorScheme.onSurface),
                        ),
                        ChoiceChip(
                          label: const Text('Activas'),
                          selected: _selectedFilter == CourtFilter.active,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedFilter = CourtFilter.active;
                              });
                            }
                          },
                          labelStyle: TextStyle(color: colorScheme.onSurface),
                        ),
                        ChoiceChip(
                          label: const Text('Inactivas'),
                          selected: _selectedFilter == CourtFilter.inactive,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedFilter = CourtFilter.inactive;
                              });
                            }
                          },
                          labelStyle: TextStyle(color: colorScheme.onSurface),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: courtsAsync.when(
                  data: (courts) {
                    if (finalFilteredList.isEmpty) {
                      return _buildEmptyState(
                        context,
                        _searchQuery.isNotEmpty ||
                            _selectedFilter != CourtFilter.all,
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _refreshCourts,
                      child: CustomScrollView(
                        slivers: [
                          GlassSliverList(
                            itemCount: finalFilteredList.length,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                            itemBuilder: (context, index) => _buildCourtCard(
                              context,
                              finalFilteredList[index],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const FrostedSurface(
                    margin: EdgeInsets.all(16),
                    child: LoadingWidget(message: 'Cargando canchas...'),
                  ),
                  error: (error, stackTrace) {
                    if (error is AuthException) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        context.go('/login');
                      });
                      return const SizedBox.shrink();
                    }
                    return FrostedSurface(
                      margin: const EdgeInsets.all(16),
                      child: AppErrorWidget.fromError(
                        error,
                        onRetry: _refreshCourts,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/tenant-admin-home/courts/create');
        },
        icon: const Icon(Icons.add),
        label: const Text('Nueva Cancha'),
      ),
    );
  }

  Widget _buildCourtCard(BuildContext context, TenantCourtModel court) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    IconData typeIcon;
    switch (court.type) {
      case 'tennis':
        typeIcon = Icons.sports_tennis;
        break;
      case 'padel':
        typeIcon = Icons.sports_tennis;
        break;
      case 'multi':
        typeIcon = Icons.sports;
        break;
      default:
        typeIcon = Icons.sports_tennis;
    }

    final activeColor = theme.brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade900;

    return GlassListRow(
      leading: GlassListIconBlock(icon: typeIcon),
      title: court.name,
      subtitles: [court.typeDisplayName],
      status: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (court.description != null && court.description!.isNotEmpty) ...[
            Text(
              court.description!,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Gap(4),
          ],
          Text(
            '${court.formattedPrice}/hora',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
            ),
          ),
          const Gap(4),
          GlassListStatus(
            icon: court.isActive
                ? Icons.check_circle_outline
                : Icons.pause_circle_outline,
            label: court.isActive ? 'Activa' : 'Inactiva',
          ),
          if (court.features.isNotEmpty) ...[
            const Gap(8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: court.features.take(3).map((feature) {
                return Chip(
                  label: Text(feature, style: theme.textTheme.labelSmall),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
        ],
      ),
      onTap: () {
        context.push('/tenant-admin-home/courts/${court.id}/edit');
      },
      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_vert, color: colorScheme.onSurfaceVariant),
        onSelected: (value) {
          if (value == 'edit') {
            context.push('/tenant-admin-home/courts/${court.id}/edit');
          } else if (value == 'blocks') {
            showCourtBlocksSheet(context, court);
          } else if (value == 'toggle') {
            _toggleCourtStatus(context, court);
          } else if (value == 'delete') {
            _deleteCourt(context, court);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit, size: 20, color: colorScheme.onSurface),
                const Gap(8),
                const Flexible(child: Text('Editar')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'blocks',
            child: Row(
              children: [
                Icon(Icons.event_busy, size: 20, color: colorScheme.onSurface),
                const Gap(8),
                const Flexible(child: Text('Bloqueos')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'toggle',
            child: Row(
              children: [
                Icon(
                  court.isActive ? Icons.block : Icons.check_circle,
                  size: 20,
                  color: court.isActive ? colorScheme.error : activeColor,
                ),
                const Gap(8),
                Flexible(
                  child: Text(court.isActive ? 'Desactivar' : 'Activar'),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete, size: 20, color: colorScheme.error),
                const Gap(8),
                Text('Eliminar', style: TextStyle(color: colorScheme.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool hasFilters) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: FrostedSurface(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sports_tennis_outlined,
              size: 64,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const Gap(16),
            Text(
              hasFilters
                  ? 'No se encontraron canchas'
                  : 'No hay canchas registradas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const Gap(8),
            Text(
              hasFilters
                  ? 'Intenta cambiar los filtros o la búsqueda'
                  : 'Crea tu primera cancha para comenzar',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (!hasFilters) ...[
              const Gap(24),
              ElevatedButton.icon(
                onPressed: () {
                  context.push('/tenant-admin-home/courts/create');
                },
                icon: const Icon(Icons.add),
                label: const Text('Crear Cancha'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _toggleCourtStatus(
    BuildContext context,
    TenantCourtModel court,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(court.isActive ? 'Desactivar Cancha' : 'Activar Cancha'),
        content: Text(
          court.isActive
              ? '¿Estás seguro de que quieres desactivar "${court.name}"?'
              : '¿Estás seguro de que quieres activar "${court.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(court.isActive ? 'Desactivar' : 'Activar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _setCourtActive(court, !court.isActive);
  }

  Future<void> _setCourtActive(TenantCourtModel court, bool active) async {
    try {
      final repository = ref.read(tenantAdminRepositoryProvider);
      await repository.updateCourt(courtId: court.id, isActive: active);

      ref.invalidate(tenantCourtsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              active
                  ? 'Cancha activada exitosamente'
                  : 'Cancha desactivada exitosamente',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteCourt(
    BuildContext context,
    TenantCourtModel court,
  ) async {
    // Guardar el messenger antes de cualquier operación async
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Cancha'),
        content: Text(
          '¿Estás seguro de que quieres eliminar "${court.name}"? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final repository = ref.read(tenantAdminRepositoryProvider);
      await repository.deleteCourt(court.id);

      ref.invalidate(tenantCourtsProvider);

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Cancha eliminada exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
    } on CourtHasFutureBookingsException catch (e) {
      if (!mounted) return;
      await _offerDeactivation(
        context.mounted ? context : this.context,
        court,
        e.message,
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _offerDeactivation(
    BuildContext context,
    TenantCourtModel court,
    String message,
  ) async {
    final deactivate = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No se puede eliminar'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
    if (deactivate != true || !mounted) return;
    await _setCourtActive(court, false);
  }
}

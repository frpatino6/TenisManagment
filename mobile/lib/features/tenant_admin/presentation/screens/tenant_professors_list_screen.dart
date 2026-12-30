import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/glass_list.dart';

import '../../../../core/exceptions/exceptions.dart';
import '../providers/tenant_admin_provider.dart';
import '../../domain/models/tenant_professor_model.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/tenant_booking_card.dart';
import '../widgets/tenant_frosted.dart';

enum ProfessorFilter { all, active, inactive }

/// Provider for filtered professors based on search query and filter
final filteredTenantProfessorsProvider =
    Provider.family<List<TenantProfessorModel>, Map<String, dynamic>>((
      ref,
      params,
    ) {
      final professorsAsync = ref.watch(tenantProfessorsProvider);
      final searchQuery = params['searchQuery'] as String? ?? '';
      final filter =
          params['filter'] as ProfessorFilter? ?? ProfessorFilter.all;

      return professorsAsync.when(
        data: (professors) {
          var filtered = professors;

          // Apply filter
          switch (filter) {
            case ProfessorFilter.active:
              filtered = filtered.where((p) => p.isActive).toList();
              break;
            case ProfessorFilter.inactive:
              filtered = filtered.where((p) => !p.isActive).toList();
              break;
            case ProfessorFilter.all:
              break;
          }

          // Apply search
          if (searchQuery.isNotEmpty) {
            final query = searchQuery.toLowerCase();
            filtered = filtered.where((professor) {
              return professor.name.toLowerCase().contains(query) ||
                  professor.email.toLowerCase().contains(query) ||
                  (professor.phone?.toLowerCase().contains(query) ?? false);
            }).toList();
          }

          return filtered;
        },
        loading: () => [],
        error: (_, _) => [],
      );
    });

class TenantProfessorsListScreen extends ConsumerStatefulWidget {
  const TenantProfessorsListScreen({super.key});

  @override
  ConsumerState<TenantProfessorsListScreen> createState() =>
      _TenantProfessorsListScreenState();
}

class _TenantProfessorsListScreenState
    extends ConsumerState<TenantProfessorsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;
  ProfessorFilter _selectedFilter = ProfessorFilter.all;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final professorsAsync = ref.watch(tenantProfessorsProvider);
    final filteredProfessors = ref.watch(
      filteredTenantProfessorsProvider({
        'searchQuery': _searchQuery,
        'filter': _selectedFilter,
      }),
    );

    return FrostedScaffold(
      title: Text(
        'Profesores',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () {
            ref.invalidate(tenantProfessorsProvider);
          },
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    // Search bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Buscar profesor...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                      ),
                      onChanged: (value) {
                        _debounceTimer?.cancel();
                        _debounceTimer = Timer(Timeouts.debounceSearch, () {
                          setState(() {
                            _searchQuery = value;
                          });
                        });
                      },
                    ),
                    const Gap(16),

                    // Filter chips row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStyledFilterChip(
                            context,
                            label: 'Todos',
                            isSelected: _selectedFilter == ProfessorFilter.all,
                            onSelected: () {
                              setState(() {
                                _selectedFilter = ProfessorFilter.all;
                              });
                            },
                          ),
                          const Gap(8),
                          _buildStyledFilterChip(
                            context,
                            label: 'Activos',
                            isSelected:
                                _selectedFilter == ProfessorFilter.active,
                            onSelected: () {
                              setState(() {
                                _selectedFilter = ProfessorFilter.active;
                              });
                            },
                          ),
                          const Gap(8),
                          _buildStyledFilterChip(
                            context,
                            label: 'Inactivos',
                            isSelected:
                                _selectedFilter == ProfessorFilter.inactive,
                            onSelected: () {
                              setState(() {
                                _selectedFilter = ProfessorFilter.inactive;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // List Content
            professorsAsync.when(
              data: (professors) {
                if (filteredProfessors.isEmpty) {
                  return SliverFillRemaining(
                    child: _buildEmptyState(
                      context,
                      _searchQuery.isNotEmpty ||
                          _selectedFilter != ProfessorFilter.all,
                    ),
                  );
                }

                return GlassSliverList(
                  itemCount: filteredProfessors.length,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemBuilder: (context, index) =>
                      _buildProfessorCard(context, filteredProfessors[index]),
                );
              },
              loading: () => const SliverFillRemaining(
                child: TenantStatePanel(
                  child: LoadingWidget(message: 'Cargando profesores...'),
                ),
              ),
              error: (error, stackTrace) {
                if (error is AuthException) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    context.go('/login');
                  });
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverFillRemaining(
                  child: TenantStatePanel(
                    child: AppErrorWidget.fromError(
                      error,
                      onRetry: () => ref.invalidate(tenantProfessorsProvider),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/tenant-admin-home/professors/invite');
        },
        icon: const Icon(Icons.person_add_rounded),
        label: Text('Invitar', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildStyledFilterChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(),
        selectedColor: colorScheme.primary,
        checkmarkColor: colorScheme.onPrimary,
        backgroundColor: colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.5,
        ),
        labelStyle: TextStyle(
          color: isSelected
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: isSelected ? Colors.transparent : Colors.transparent,
          ),
        ),
        elevation: 0,
        pressElevation: 1,
        showCheckmark: false, // Cleaner look without checkmark usually
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      ),
    );
  }

  Widget _buildProfessorCard(
    BuildContext context,
    TenantProfessorModel professor,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final initials = professor.name.isNotEmpty
        ? professor.name
              .trim()
              .split(' ')
              .take(2)
              .map((e) => e.isNotEmpty ? e[0] : '')
              .join()
              .toUpperCase()
        : '?';
    final name = _capitalizeWords(professor.name);
    final action = professor.isActive ? 'Desactivar' : 'Activar';

    return GlassListRow(
      leading: Hero(
        tag: 'professor-avatar-${professor.id}',
        child: GlassListAvatarBlock(
          initials: initials,
          muted: !professor.isActive,
        ),
      ),
      title: name,
      subtitles: [
        professor.email,
        if (professor.phone != null && professor.phone!.isNotEmpty)
          professor.phone!,
        '${professor.bookingsCount} Reservas',
      ],
      status: GlassListStatus(
        icon: professor.isActive
            ? Icons.check_circle_outline
            : Icons.pause_circle_outline,
        label: professor.isActive ? 'Activo' : 'Inactivo',
      ),
      onTap: () {
        context.pushNamed(
          'tenant-admin-professor-details',
          pathParameters: {'id': professor.id},
        );
      },
      actionLabel: action,
      actionSemanticsLabel: '$action a $name',
      actionColor: professor.isActive
          ? colorScheme.error
          : tenantToneColor(context, Colors.green),
      onAction: () => _toggleProfessorStatus(context, professor),
    );
  }

  String _capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text
        .toLowerCase()
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  Widget _buildEmptyState(BuildContext context, bool hasFilters) {
    final colorScheme = Theme.of(context).colorScheme;

    return TenantStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person_off_rounded,
              size: 48,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ),
          const Gap(24),
          Text(
            hasFilters
                ? 'No se encontraron profesores'
                : 'No hay profesores registrados',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const Gap(8),
          Text(
            hasFilters
                ? 'Intenta ajustar los filtros de búsqueda'
                : 'Invita a tu primer profesor para comenzar a gestionar sus horarios.',
            style: TextStyle(
              fontSize: 15,
              color: colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _toggleProfessorStatus(
    BuildContext themedContext,
    TenantProfessorModel professor,
  ) async {
    final confirmed = await showDialog<bool>(
      context: themedContext,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          professor.isActive ? 'Desactivar Profesor' : 'Activar Profesor',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        content: Text(
          professor.isActive
              ? '¿Estás seguro de que quieres desactivar a ${professor.name}?\n\nNo podrá recibir nuevas reservas.'
              : '¿Estás seguro de que quieres activar a ${professor.name}?',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancelar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: professor.isActive
                  ? Colors.red.shade800
                  : Colors.green.shade800,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              professor.isActive ? 'Desactivar' : 'Activar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final repository = ref.read(tenantAdminRepositoryProvider);
      if (professor.isActive) {
        await repository.deactivateProfessor(professor.id);
      } else {
        await repository.activateProfessor(professor.id);
      }

      // Refresh list
      ref.invalidate(tenantProfessorsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              professor.isActive
                  ? 'Profesor desactivado exitosamente'
                  : 'Profesor activado exitosamente',
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            backgroundColor: professor.isActive
                ? Colors.orange.shade800
                : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

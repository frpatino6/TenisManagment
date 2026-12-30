import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../../booking/presentation/widgets/booking_frosted.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../widgets/schedule_day_group.dart';
import '../widgets/schedule_status_colors.dart';
import '../../domain/models/professor_schedule_model.dart';
import '../providers/professor_provider.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../../../booking/domain/models/court_model.dart';
import '../../../booking/presentation/providers/booking_provider.dart';

enum ScheduleFilter { all, available, blocked, booked }

class ManageSchedulesScreen extends ConsumerStatefulWidget {
  const ManageSchedulesScreen({super.key});

  @override
  ConsumerState<ManageSchedulesScreen> createState() =>
      _ManageSchedulesScreenState();
}

class _ManageSchedulesScreenState extends ConsumerState<ManageSchedulesScreen> {
  ScheduleFilter _selectedFilter = ScheduleFilter.all;
  List<CourtModel> _courts = [];
  bool _isLoadingCourts = false;

  @override
  void initState() {
    super.initState();
    _loadCourts();
  }

  Future<void> _loadCourts() async {
    setState(() {
      _isLoadingCourts = true;
    });

    try {
      final courtService = ref.read(courtServiceProvider);
      final courts = await courtService.getCourts();
      if (mounted) {
        setState(() {
          _courts = courts;
          _isLoadingCourts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCourts = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedulesAsync = ref.watch(professorSchedulesProvider);
    final currentTenant = ref.watch(currentTenantProvider);
    final isSuspended = ref.watch(currentTenantSuspendedProvider);
    return FrostedScaffold(
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.mySchedulesTitle,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            currentTenant.when(
              data: (tenant) => tenant != null
                  ? Text(
                      tenant.name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    )
                  : const SizedBox.shrink(),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      body: Builder(
        builder: (context) => Column(
          children: [
            if (isSuspended)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TenantSuspendedBanner(
                  message: AppStrings.clubSuspendedScheduleReadOnly,
                ),
              ),
            Expanded(
              child: schedulesAsync.when(
                data: (schedulesData) {
                  if (schedulesData.isEmpty) {
                    return _buildEmptyState(context);
                  }

                  final schedules = schedulesData;

                  final available = schedules
                      .where((s) => s.isAvailable && !s.isBlocked)
                      .toList();
                  final blocked = schedules.where((s) => s.isBlocked).toList();
                  final booked = schedules
                      .where(
                        (s) =>
                            !s.isAvailable &&
                            !s.isBlocked &&
                            s.studentName != null,
                      )
                      .toList();

                  List<ProfessorScheduleModel> filteredSchedules;
                  switch (_selectedFilter) {
                    case ScheduleFilter.available:
                      filteredSchedules = available;
                    case ScheduleFilter.blocked:
                      filteredSchedules = blocked;
                    case ScheduleFilter.booked:
                      filteredSchedules = booked;
                    case ScheduleFilter.all:
                      filteredSchedules = schedules;
                  }

                  final schedulesByDay = _groupSchedulesByDay(
                    filteredSchedules,
                  );

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(professorSchedulesProvider);
                    },
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _buildFilterChips(
                            available.length,
                            blocked.length,
                            booked.length,
                            schedules.length,
                          ),
                        ),
                        if (filteredSchedules.isEmpty)
                          SliverToBoxAdapter(
                            child: _buildNoResultsState(context),
                          )
                        else
                          _buildDayList(
                            context,
                            schedulesByDay,
                            isSuspended: isSuspended,
                          ),
                      ],
                    ),
                  );
                },
                loading: () => const LoadingWidget(),
                error: (error, stackTrace) => _buildErrorState(context, error),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(int available, int blocked, int booked, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: 8,
          children: [
            _buildFilterChip(AppStrings.all, total, ScheduleFilter.all),
            _buildFilterChip(AppStrings.booked, booked, ScheduleFilter.booked),
            _buildFilterChip(
              AppStrings.available,
              available,
              ScheduleFilter.available,
            ),
            _buildFilterChip(
              AppStrings.blocked,
              blocked,
              ScheduleFilter.blocked,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count, ScheduleFilter filter) {
    return FilterChip(
      label: Text('$label ($count)'),
      selected: _selectedFilter == filter,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = filter;
        });
      },
    );
  }

  Widget _buildNoResultsState(BuildContext context) {
    return BookingStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 64),
          const Gap(16),
          Text(
            AppStrings.noSchedules,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Gap(8),
          Text(
            AppStrings.noSchedulesWithFilter,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDayList(
    BuildContext context,
    Map<DateTime, List<ProfessorScheduleModel>> schedulesByDay, {
    required bool isSuspended,
  }) {
    final days = schedulesByDay.entries.toList();
    final courtNames = {for (final court in _courts) court.id: court.name};

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList.separated(
        itemCount: days.length,
        separatorBuilder: (_, _) => const Gap(16),
        itemBuilder: (_, index) => ScheduleDayGroup(
          day: days[index].key,
          schedules: days[index].value,
          courtNames: courtNames,
          onBlock: isSuspended
              ? null
              : (schedule) => _showBlockDialog(context, ref, schedule),
          onUnblock: isSuspended
              ? null
              : (schedule) => _unblockSchedule(context, ref, schedule.id),
          onDelete: isSuspended
              ? null
              : (schedule) => _deleteSchedule(context, ref, schedule.id),
        ),
      ),
    );
  }

  Future<void> _showBlockDialog(
    BuildContext context,
    WidgetRef ref,
    ProfessorScheduleModel schedule,
  ) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final reasonController = TextEditingController();
    String? selectedCourtId;

    bool isLoading = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(AppStrings.blockSchedule),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${schedule.formattedDate}\n${schedule.formattedTimeRange}',
                ),
                const Gap(16),
                if (_isLoadingCourts)
                  const Center(child: CircularProgressIndicator())
                else if (_courts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: 'Cancha (opcional)',
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                      initialValue: selectedCourtId,
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text('General (Todas)'),
                        ),
                        ..._courts.map(
                          (court) => DropdownMenuItem<String>(
                            value: court.id,
                            child: Text(court.name),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedCourtId = value;
                        });
                      },
                    ),
                  ),
                TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'Motivo (opcional)',
                    hintText: 'Ej: Almuerzo, reunión, etc.',
                    border: const OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.of(context).pop(),
                child: Text('Cancelar'),
              ),
              FilledButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        setState(() {
                          isLoading = true;
                        });

                        try {
                          final repository = ref.read(
                            professorRepositoryProvider,
                          );
                          await repository.blockSchedule(
                            schedule.id,
                            reasonController.text,
                            courtId: selectedCourtId,
                          );

                          ref.invalidate(professorSchedulesProvider);

                          if (context.mounted) {
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Horario bloqueado exitosamente'),
                                backgroundColor: ScheduleStatusColors.of(
                                  context,
                                ).blocked,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            setState(() {
                              isLoading = false;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString()),
                                backgroundColor: ScheduleStatusColors.of(
                                  context,
                                ).error,
                              ),
                            );
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: ScheduleStatusColors.of(context).blocked,
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Bloquear'),
              ),
            ],
          );
        },
      ),
    );

    reasonController.dispose();
  }

  Future<void> _unblockSchedule(
    BuildContext context,
    WidgetRef ref,
    String scheduleId,
  ) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Desbloquear Horario'),
        content: Text('¿Quieres hacer este horario disponible nuevamente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ScheduleStatusColors.of(context).available,
            ),
            child: Text('Desbloquear'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final repository = ref.read(professorRepositoryProvider);
        await repository.unblockSchedule(scheduleId);

        ref.invalidate(professorSchedulesProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Horario desbloqueado exitosamente'),
              backgroundColor: ScheduleStatusColors.of(context).available,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              backgroundColor: ScheduleStatusColors.of(context).error,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteSchedule(
    BuildContext context,
    WidgetRef ref,
    String scheduleId,
  ) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar Horario'),
        content: Text('¿Estás seguro de que quieres eliminar este horario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ScheduleStatusColors.of(context).error,
            ),
            child: Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final notifier = ref.read(professorNotifierProvider.notifier);
        await notifier.deleteSchedule(scheduleId);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Horario eliminado exitosamente'),
              backgroundColor: ScheduleStatusColors.of(context).error,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              backgroundColor: ScheduleStatusColors.of(context).error,
            ),
          );
        }
      }
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BookingStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_busy, size: 64, color: colorScheme.onSurfaceVariant),
          const Gap(16),
          Text(
            'No tienes horarios creados',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Gap(8),
          Text(
            'Usa el botón "Crear Horario" para agregar tu disponibilidad',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    final colorScheme = Theme.of(context).colorScheme;

    return BookingStatePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: colorScheme.error),
          const Gap(16),
          Text(
            'Error al cargar horarios',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Gap(8),
          Text(
            error.toString(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Map<DateTime, List<ProfessorScheduleModel>> _groupSchedulesByDay(
    List<ProfessorScheduleModel> schedules,
  ) {
    final Map<DateTime, List<ProfessorScheduleModel>> grouped = {};

    for (final schedule in schedules) {
      final dayDate = DateTime(
        schedule.date.year,
        schedule.date.month,
        schedule.date.day,
      );

      if (!grouped.containsKey(dayDate)) {
        grouped[dayDate] = [];
      }
      grouped[dayDate]!.add(schedule);
    }

    for (final daySchedules in grouped.values) {
      daySchedules.sort((a, b) => a.startTime.compareTo(b.startTime));
    }

    final sortedDays = grouped.keys.toList()..sort((a, b) => a.compareTo(b));

    return Map.fromEntries(
      sortedDays.map((day) => MapEntry(day, grouped[day]!)),
    );
  }
}

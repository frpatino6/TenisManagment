import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/schedule_status_colors.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../providers/professor_provider.dart';
import '../../../booking/domain/models/court_model.dart';
import '../../../booking/presentation/providers/booking_provider.dart';

class CreateScheduleScreen extends ConsumerStatefulWidget {
  const CreateScheduleScreen({super.key});

  @override
  ConsumerState<CreateScheduleScreen> createState() =>
      _CreateScheduleScreenState();
}

class _CreateScheduleScreenState extends ConsumerState<CreateScheduleScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = TimeOfDay.now();
  TimeOfDay _endTime = TimeOfDay.now();

  bool _isCreating = false;
  bool _generateMultipleSlots = false;
  int _slotDuration = 60;
  List<CourtModel> _courts = [];
  String? _selectedCourtId;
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
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return FrostedScaffold(
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          AppStrings.createScheduleTitle,
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
      ),
      body: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: FrostedSurface(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSuspended) ...[
                      const TenantSuspendedBanner(
                        message: AppStrings.clubSuspendedActionsDisabled,
                      ),
                      const Gap(16),
                    ],
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.3,
                              ),
                            ),
                            child: Icon(
                              Icons.event_available,
                              size: 40,
                              color: colorScheme.primary,
                            ),
                          ),
                          const Gap(16),
                          Text(
                            AppStrings.defineAvailability,
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Gap(8),
                          Text(
                            AppStrings.studentsCanBookMessage,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),

                    const Gap(32),

                    Text(
                      AppStrings.scheduleDate,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Gap(12),
                    InkWell(
                      onTap: _selectDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorScheme.outline),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: colorScheme.primary,
                            ),
                            const Gap(12),
                            Flexible(
                              child: Text(
                                DateFormat(
                                  'EEEE, d MMMM yyyy',
                                ).format(_selectedDate),
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Gap(24),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.startTime,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Gap(12),
                              InkWell(
                                onTap: () => _selectTime(true),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: colorScheme.outline,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        color: colorScheme.primary,
                                      ),
                                      const Gap(8),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _startTime.format(context),
                                            style: GoogleFonts.inter(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Gap(16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.endTime,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Gap(12),
                              InkWell(
                                onTap: () => _selectTime(false),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: colorScheme.outline,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        color: colorScheme.primary,
                                      ),
                                      const Gap(8),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _endTime.format(context),
                                            style: GoogleFonts.inter(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(24),

                    if (_isLoadingCourts)
                      const Center(child: CircularProgressIndicator())
                    else if (_courts.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cancha (opcional)',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Gap(12),
                          DropdownButtonFormField<String>(
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                            ),
                            initialValue: _selectedCourtId,
                            hint: Text(
                              'Seleccionar cancha',
                              style: GoogleFonts.inter(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            items: [
                              DropdownMenuItem<String>(
                                value: null,
                                child: Text(
                                  'Cualquiera',
                                  style: GoogleFonts.inter(),
                                ),
                              ),
                              ..._courts.map(
                                (court) => DropdownMenuItem<String>(
                                  value: court.id,
                                  child: Text(
                                    court.name,
                                    style: GoogleFonts.inter(),
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedCourtId = value;
                              });
                            },
                          ),
                          const Gap(24),
                        ],
                      ),

                    Card(
                      elevation: 0,
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  color: colorScheme.primary,
                                  size: 20,
                                ),
                                const Gap(8),
                                Expanded(
                                  child: Text(
                                    AppStrings.generateAutomaticSchedules,
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: _generateMultipleSlots,
                                  onChanged: (value) {
                                    setState(() {
                                      _generateMultipleSlots = value;
                                    });
                                  },
                                ),
                              ],
                            ),
                            if (_generateMultipleSlots) ...[
                              const Gap(16),
                              Text(
                                AppStrings.slotDuration,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const Gap(8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildDurationChip(context, 60, '1 hora'),
                                  _buildDurationChip(context, 90, '1.5 horas'),
                                  _buildDurationChip(context, 120, '2 horas'),
                                  _buildDurationChip(context, 180, '3 horas'),
                                ],
                              ),
                              const Gap(12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colorScheme.surface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 16,
                                      color: colorScheme.primary,
                                    ),
                                    const Gap(8),
                                    Expanded(
                                      child: Text(
                                        _getSlotGenerationInfo(),
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const Gap(24),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const Gap(12),
                          Expanded(
                            child: Text(
                              AppStrings.studentsCanChooseServiceMessage,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Gap(32),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: _isCreating || isSuspended
                            ? null
                            : _handleCreate,
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isCreating
                            ? const CircularProgressIndicator()
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle),
                                  const Gap(8),
                                  Text(
                                    AppStrings.createScheduleButton,
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const Gap(16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDurationChip(BuildContext context, int minutes, String label) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = _slotDuration == minutes;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _slotDuration = minutes;
          });
        }
      },
      selectedColor: colorScheme.primary,
      checkmarkColor: colorScheme.onPrimary,
      labelStyle: GoogleFonts.inter(
        fontWeight: FontWeight.w500,
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
      ),
    );
  }

  BuildContext get _themedContext => _formKey.currentContext ?? context;

  String _getSlotGenerationInfo() {
    final startDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startTime.hour,
      _startTime.minute,
    );

    final endDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    if (endDateTime.isBefore(startDateTime) ||
        endDateTime.isAtSameMomentAs(startDateTime)) {
      return AppStrings.adjustStartEndTimes;
    }

    final totalMinutes = endDateTime.difference(startDateTime).inMinutes;
    final numberOfSlots = (totalMinutes / _slotDuration).floor();

    if (numberOfSlots == 0) {
      return AppStrings.rangeTooShortForSlots;
    }

    return 'Se generarán $numberOfSlots horarios de ${_slotDuration ~/ 60}h ${_slotDuration % 60 > 0 ? '${_slotDuration % 60}min' : ''}';
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: _themedContext,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;

        final selectedDateOnly = DateTime(
          picked.year,
          picked.month,
          picked.day,
        );
        final isToday = selectedDateOnly == today;

        if (isToday) {
          final currentTime = TimeOfDay.fromDateTime(now);
          if (_startTime.hour < currentTime.hour ||
              (_startTime.hour == currentTime.hour &&
                  _startTime.minute < currentTime.minute)) {
            _startTime = TimeOfDay(
              hour: currentTime.hour,
              minute: currentTime.minute,
            );
          }
          if (_endTime.hour < _startTime.hour ||
              (_endTime.hour == _startTime.hour &&
                  _endTime.minute <= _startTime.minute)) {
            _endTime = TimeOfDay(
              hour: _startTime.hour,
              minute: _startTime.minute + 30,
            );
          }
        }
      });
    }
  }

  Future<void> _selectTime(bool isStartTime) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDateOnly = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final isToday = selectedDateOnly == today;

    TimeOfDay? minTime;
    if (isStartTime && isToday) {
      final currentTime = TimeOfDay.fromDateTime(now);
      minTime = TimeOfDay(hour: currentTime.hour, minute: currentTime.minute);
    } else if (!isStartTime && isToday) {
      final currentTime = TimeOfDay.fromDateTime(now);
      final minEndTime = TimeOfDay(
        hour: _startTime.hour,
        minute: _startTime.minute + 1,
      );

      if (minEndTime.hour < currentTime.hour ||
          (minEndTime.hour == currentTime.hour &&
              minEndTime.minute < currentTime.minute)) {
        minTime = TimeOfDay(
          hour: currentTime.hour,
          minute: currentTime.minute + 1,
        );
      } else {
        minTime = minEndTime;
      }
    } else if (!isStartTime) {
      minTime = TimeOfDay(hour: _startTime.hour, minute: _startTime.minute + 1);
    }

    final picked = await showTimePicker(
      context: _themedContext,
      initialTime: isStartTime ? _startTime : _endTime,
      helpText: isToday && isStartTime
          ? AppStrings.cannotSelectPastHours
          : null,
    );

    if (picked != null) {
      if (minTime != null) {
        final pickedMinutes = picked.hour * 60 + picked.minute;
        final minMinutes = minTime.hour * 60 + minTime.minute;

        if (pickedMinutes < minMinutes) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isToday
                    ? AppStrings.cannotSelectPastHours
                    : AppStrings.endTimeMustBeAfterStartTime,
                style: GoogleFonts.inter(),
              ),
              backgroundColor: ScheduleStatusColors.of(context).blocked,
            ),
          );
          return;
        }
      }

      setState(() {
        if (isStartTime) {
          _startTime = picked;
          if (_endTime.hour < picked.hour ||
              (_endTime.hour == picked.hour &&
                  _endTime.minute <= picked.minute)) {
            _endTime = TimeOfDay(hour: picked.hour, minute: picked.minute + 30);
          }
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _handleCreate() async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDateOnly = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (selectedDateOnly.isBefore(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.cannotCreatePastDates,
            style: GoogleFonts.inter(),
          ),
          backgroundColor: ScheduleStatusColors.of(context).error,
        ),
      );
      return;
    }

    final startDateTime = DateTime.utc(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startTime.hour,
      _startTime.minute,
    );

    final endDateTime = DateTime.utc(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    final nowUtc = DateTime.utc(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );

    if (selectedDateOnly == today && startDateTime.isBefore(nowUtc)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.cannotCreatePastHours,
            style: GoogleFonts.inter(),
          ),
          backgroundColor: ScheduleStatusColors.of(context).error,
        ),
      );
      return;
    }

    if (endDateTime.isBefore(startDateTime) ||
        endDateTime.isAtSameMomentAs(startDateTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.endTimeAfterStartTime,
            style: GoogleFonts.inter(),
          ),
          backgroundColor: ScheduleStatusColors.of(context).error,
        ),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      final notifier = ref.read(professorNotifierProvider.notifier);

      if (_generateMultipleSlots) {
        final slots = _generateTimeSlots(startDateTime, endDateTime);

        if (slots.isEmpty) {
          throw Exception(AppStrings.couldNotGenerateSlots);
        }

        final batchSchedules = <Map<String, dynamic>>[];
        for (final slot in slots) {
          if (selectedDateOnly == today && slot['start']!.isBefore(nowUtc)) {
            continue;
          }
          batchSchedules.add({
            'date': startDateTime.toIso8601String(),
            'startTime': slot['start']!.toIso8601String(),
            'endTime': slot['end']!.toIso8601String(),
            if (_selectedCourtId != null) 'courtId': _selectedCourtId,
          });
        }

        if (batchSchedules.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No hay horarios futuros válidos para crear en el rango seleccionado.',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: ScheduleStatusColors.of(context).blocked,
            ),
          );
          setState(() {
            _isCreating = false;
          });
          return;
        }

        final result = await notifier.createSchedulesBatch(
          schedules: batchSchedules,
        );

        final createdCount = result?['createdCount'] as int? ?? 0;
        final errors = result?['errors'] as List<dynamic>? ?? [];

        if (!mounted) return;

        if (errors.isNotEmpty && createdCount == 0) {
          await showDialog(
            context: _themedContext,
            builder: (context) => AlertDialog(
              title: Row(
                children: [
                  Icon(
                    Icons.error,
                    color: ScheduleStatusColors.of(context).error,
                  ),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      AppStrings.errorCreatingSchedules,
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: errors
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            e['message']?.toString() ?? 'Error desconocido',
                            style: GoogleFonts.inter(),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    AppStrings.understood,
                    style: GoogleFonts.inter(),
                  ),
                ),
              ],
            ),
          );
        } else if (errors.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Se crearon $createdCount horarios. ${errors.length} no se pudieron crear por conflictos.',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: ScheduleStatusColors.of(context).blocked,
              duration: Timeouts.snackbarError,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '¡$createdCount horarios creados exitosamente!',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: ScheduleStatusColors.of(context).available,
            ),
          );
        }
      } else {
        final result = await notifier.createSchedulesBatch(
          schedules: [
            {
              'date': startDateTime.toIso8601String(),
              'startTime': startDateTime.toIso8601String(),
              'endTime': endDateTime.toIso8601String(),
              if (_selectedCourtId != null) 'courtId': _selectedCourtId,
            },
          ],
        );

        if (!mounted) return;

        final createdCount = result?['createdCount'] as int? ?? 0;
        final errors = result?['errors'] as List<dynamic>? ?? [];

        if (errors.isNotEmpty && createdCount == 0) {
          final error = errors.first;
          await showDialog(
            context: _themedContext,
            builder: (context) => AlertDialog(
              title: Row(
                children: [
                  Icon(
                    Icons.warning,
                    color: ScheduleStatusColors.of(context).blocked,
                  ),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      'Conflicto de Horarios',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              content: Text(
                error['message']?.toString() ?? 'Error al crear horario',
                style: GoogleFonts.inter(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    AppStrings.understood,
                    style: GoogleFonts.inter(),
                  ),
                ),
              ],
            ),
          );
          setState(() {
            _isCreating = false;
          });
          return;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '¡Horario creado exitosamente!',
                style: GoogleFonts.inter(),
              ),
              backgroundColor: ScheduleStatusColors.of(context).available,
            ),
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true); // Return true to indicate success
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isCreating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString(), style: GoogleFonts.inter()),
          backgroundColor: ScheduleStatusColors.of(context).error,
        ),
      );
    }
  }

  List<Map<String, DateTime>> _generateTimeSlots(DateTime start, DateTime end) {
    final slots = <Map<String, DateTime>>[];
    DateTime currentStart = start;

    while (currentStart.isBefore(end)) {
      final currentEnd = currentStart.add(Duration(minutes: _slotDuration));

      if (currentEnd.isAfter(end)) {
        break;
      }

      slots.add({'start': currentStart, 'end': currentEnd});

      currentStart = currentEnd;
    }

    return slots;
  }
}

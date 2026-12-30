import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../../domain/models/booking_model.dart';
import '../../domain/models/cancellation_models.dart';
import '../providers/student_provider.dart';
import '../widgets/booking_row.dart';
import '../widgets/cancel_booking_dialog.dart';
import '../../../shared/domain/strategies/status_color_strategy_factory.dart';

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  final _statusStrategy = StatusColorStrategyFactory.getStrategy(
    StatusType.booking,
  );
  late TabController _tabController;
  String? _serviceTypeFilter;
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
          ref.invalidate(
            upcomingBookingsProvider(
              _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return FrostedScaffold(
      title: Text(
        AppStrings.myBookings,
        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.invalidate(
              upcomingBookingsProvider(
                _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
              ),
            );
            if (_tabController.index == 1) {
              ref.invalidate(
                bookingHistoryProvider(
                  _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
                ),
              );
            }
          },
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(),
        onTap: (index) {
          if (index == 1 && _tabController.previousIndex == 0) {
            ref.read(bookingHistoryProvider(_serviceTypeFilter));
          }
        },
        tabs: const [
          Tab(text: 'Próximas'),
          Tab(text: 'Historial'),
        ],
      ),
      body: Builder(
        builder: (context) => Column(
          children: [
            if (isSuspended)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TenantSuspendedBanner(),
              ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildUpcomingTab(context, isSuspended),
                  _buildHistoryTab(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingTab(BuildContext context, bool isSuspended) {
    return Column(
      children: [
        _buildFilterChips(),
        Expanded(
          child: ref
              .watch(
                upcomingBookingsProvider(
                  _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
                ),
              )
              .when(
                data: (bookings) {
                  final filteredBookings = _filterBookingsByServiceType(
                    bookings.where((b) => b.status != 'cancelled').toList(),
                    _serviceTypeFilter,
                  );
                  if (filteredBookings.isEmpty) {
                    return _scrollWhenTall(
                      FrostedSurface(
                        margin: const EdgeInsets.all(16),
                        child: EmptyStateWidget.booking(
                          action: isSuspended
                              ? null
                              : ElevatedButton.icon(
                                  onPressed: () => context.push('/book-class'),
                                  icon: const Icon(Icons.book_online),
                                  label: Text(AppStrings.bookClass),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    );
                  }
                  return _buildUpcomingList(
                    context,
                    filteredBookings,
                    isSuspended: isSuspended,
                  );
                },
                loading: () => const LoadingWidget(),
                error: (error, stack) => _scrollWhenTall(
                  FrostedSurface(
                    margin: const EdgeInsets.all(16),
                    child: AppErrorWidget.fromError(
                      error,
                      onRetry: () => ref.invalidate(
                        upcomingBookingsProvider(
                          _serviceTypeFilter == 'classes'
                              ? null
                              : _serviceTypeFilter,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        ),
      ],
    );
  }

  Widget _scrollWhenTall(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final upcoming = ref.watch(
      upcomingBookingsProvider(
        _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
      ),
    );
    final cancelledUpcoming = (upcoming.value ?? const <BookingModel>[]).where(
      (b) => b.status == 'cancelled',
    );
    return Column(
      children: [
        _buildFilterChips(),
        Expanded(
          child: ref
              .watch(
                bookingHistoryProvider(
                  _serviceTypeFilter == 'classes' ? null : _serviceTypeFilter,
                ),
              )
              .when(
                data: (bookings) {
                  final filteredBookings = _filterBookingsByServiceType([
                    ...bookings,
                    ...cancelledUpcoming,
                  ], _serviceTypeFilter);
                  if (filteredBookings.isEmpty) {
                    return const Center(
                      child: FrostedSurface(
                        margin: EdgeInsets.all(16),
                        padding: EdgeInsets.all(24),
                        child: Text('No hay reservas en el historial'),
                      ),
                    );
                  }
                  return _buildHistoryList(context, filteredBookings);
                },
                loading: () => const LoadingWidget(),
                error: (error, stack) => _scrollWhenTall(
                  FrostedSurface(
                    margin: const EdgeInsets.all(16),
                    child: AppErrorWidget.fromError(
                      error,
                      onRetry: () => ref.invalidate(
                        bookingHistoryProvider(_serviceTypeFilter),
                      ),
                    ),
                  ),
                ),
              ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: 8,
          children: [
            _buildFilterChip('Todas', null),
            _buildFilterChip('Clases', 'classes'),
            _buildFilterChip('Canchas', 'court_rental'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? value) {
    final isSelected = _serviceTypeFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _serviceTypeFilter = selected ? value : null;
        });
        ref.invalidate(upcomingBookingsProvider(_serviceTypeFilter));
        if (_tabController.index == 1) {
          ref.invalidate(bookingHistoryProvider(_serviceTypeFilter));
        }
      },
    );
  }

  List<BookingModel> _filterBookingsByServiceType(
    List<BookingModel> bookings,
    String? filter,
  ) {
    if (filter == null) {
      return bookings;
    }
    if (filter == 'classes') {
      return bookings
          .where(
            (b) =>
                b.serviceType == 'individual_class' ||
                b.serviceType == 'group_class',
          )
          .toList();
    }
    return bookings.where((b) => b.serviceType == filter).toList();
  }

  Widget _buildUpcomingList(
    BuildContext context,
    List<BookingModel> bookings, {
    required bool isSuspended,
  }) {
    final now = DateTime.now();
    final endOfWeek = now.add(Duration(days: 7 - now.weekday));
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDate = DateTime(
      startOfWeek.year,
      startOfWeek.month,
      startOfWeek.day,
    );
    final endOfWeekDate = DateTime(
      endOfWeek.year,
      endOfWeek.month,
      endOfWeek.day,
    );

    final thisWeekBookings = <BookingModel>[];
    final laterBookings = <BookingModel>[];

    for (final booking in bookings) {
      final startTime = DateTime.parse(booking.schedule.startTime);
      final bookingDate = DateTime(
        startTime.year,
        startTime.month,
        startTime.day,
      );

      if (bookingDate.isAfter(endOfWeekDate)) {
        laterBookings.add(booking);
      } else if (bookingDate.compareTo(startOfWeekDate) >= 0 &&
          bookingDate.compareTo(endOfWeekDate) <= 0) {
        thisWeekBookings.add(booking);
      } else {
        laterBookings.add(booking);
      }
    }

    thisWeekBookings.sort((a, b) {
      final dateA = DateTime.parse(a.schedule.startTime);
      final dateB = DateTime.parse(b.schedule.startTime);
      return dateA.compareTo(dateB);
    });

    laterBookings.sort((a, b) {
      final dateA = DateTime.parse(a.schedule.startTime);
      final dateB = DateTime.parse(b.schedule.startTime);
      return dateA.compareTo(dateB);
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (thisWeekBookings.isNotEmpty)
            _buildGroup(
              context,
              'Esta semana',
              thisWeekBookings,
              isSuspended: isSuspended,
            ),
          if (thisWeekBookings.isNotEmpty && laterBookings.isNotEmpty)
            const Gap(16),
          if (laterBookings.isNotEmpty)
            _buildGroup(
              context,
              'Más adelante',
              laterBookings,
              isSuspended: isSuspended,
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(BuildContext context, List<BookingModel> bookings) {
    final sortedBookings = List<BookingModel>.from(bookings)
      ..sort((a, b) {
        final dateA = DateTime.parse(a.schedule.startTime);
        final dateB = DateTime.parse(b.schedule.startTime);
        return dateB.compareTo(dateA);
      });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: FrostedSurface(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _divided([
            for (final booking in sortedBookings)
              BookingRow(
                booking: booking,
                alwaysShowStatus: true,
                onTap: () => _showBookingDetails(context, booking),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildGroup(
    BuildContext context,
    String title,
    List<BookingModel> bookings, {
    required bool isSuspended,
  }) {
    return FrostedGroupPanel(
      title: title,
      detail: bookings.length == 1
          ? '1 reserva'
          : '${bookings.length} reservas',
      children: _divided([
        for (final booking in bookings)
          BookingRow(
            booking: booking,
            onTap: () => _showBookingDetails(context, booking),
            onCancel:
                !isSuspended &&
                    (booking.status == 'confirmed' ||
                        booking.status == 'pending')
                ? () => _showCancelDialog(context, booking)
                : null,
          ),
      ]),
    );
  }

  List<Widget> _divided(List<Widget> rows) {
    return [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
        rows[i],
      ],
    ];
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final bookingDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (bookingDate == today) {
      return 'Hoy';
    } else if (bookingDate == today.add(const Duration(days: 1))) {
      return 'Mañana';
    } else if (bookingDate == today.subtract(const Duration(days: 1))) {
      return 'Ayer';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    BookingModel booking,
  ) async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    final result = await showDialog<CancellationResultModel>(
      context: context,
      builder: (context) => CancelBookingDialog(booking: booking),
    );
    if (result == null || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.refundedAmount > 0
              ? 'Reserva cancelada. Se devolvieron ${CurrencyUtils.format(result.refundedAmount)} a tu saldo del club'
              : 'Reserva cancelada',
        ),
      ),
    );
  }

  void _showBookingDetails(BuildContext context, BookingModel booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles de la Reserva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (booking.professor.name.trim().isNotEmpty)
              _buildDetailRow('Profesor', booking.professor.name),
            _buildDetailRow(
              'Servicio',
              bookingServiceLabel(booking.serviceType),
            ),
            _buildDetailRow(
              'Fecha',
              _formatDate(DateTime.parse(booking.schedule.startTime)),
            ),
            _buildDetailRow(
              'Hora',
              '${bookingTimeText(DateTime.parse(booking.schedule.startTime))} - ${bookingTimeText(DateTime.parse(booking.schedule.endTime))}',
            ),
            _buildDetailRow('Precio', CurrencyUtils.format(booking.price)),
            _buildDetailRow('Estado', _statusStrategy.getLabel(booking.status)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

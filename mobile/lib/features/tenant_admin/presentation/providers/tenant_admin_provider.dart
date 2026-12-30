import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/day_summary_model.dart';
import '../../domain/models/tenant_metrics_model.dart';
import '../../domain/models/tenant_config_model.dart';
import '../../domain/models/tenant_professor_model.dart';
import '../../domain/models/tenant_court_model.dart';
import '../../domain/models/tenant_debt_report_model.dart';
import '../../domain/repositories/tenant_admin_repository.dart';
import '../../infrastructure/repositories/tenant_admin_repository_impl.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../domain/models/tenant_student_model.dart';
import '../../domain/models/tenant_booking_model.dart';
import '../../domain/models/booking_stats_model.dart';
import '../../domain/models/tenant_payment_model.dart';
import '../../domain/models/tenant_payment_settings_model.dart';
import '../../domain/models/onboarding_status_model.dart';

import '../../../../core/services/http_client.dart';

/// Provider for TenantAdminRepository
final tenantAdminRepositoryProvider = Provider<TenantAdminRepository>((ref) {
  final httpClient = ref.watch(appHttpClientProvider);
  return TenantAdminRepositoryImpl(httpClient: httpClient);
});

/// Provider for tenant metrics
final tenantMetricsProvider = FutureProvider<TenantMetricsModel>((ref) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido. Cargando tenant...');
  }
  final repository = ref.read(tenantAdminRepositoryProvider);
  return await repository.getMetrics();
});

/// Provider for today's club summary
final daySummaryProvider = FutureProvider.autoDispose<DaySummaryModel>((
  ref,
) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido. Cargando tenant...');
  }
  final repository = ref.read(tenantAdminRepositoryProvider);
  return await repository.getDaySummary();
});

/// Provider for tenant configuration/info
final tenantInfoProvider = FutureProvider<TenantConfigModel>((ref) async {
  final repository = ref.read(tenantAdminRepositoryProvider);
  return await repository.getTenantInfo();
});

/// Provider for the club onboarding status
final onboardingStatusProvider =
    FutureProvider.autoDispose<OnboardingStatusModel>((ref) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }
      final repository = ref.read(tenantAdminRepositoryProvider);
      return await repository.getOnboardingStatus();
    });

/// Provider for list of professors
final tenantProfessorsProvider = FutureProvider<List<TenantProfessorModel>>((
  ref,
) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido');
  }
  final repository = ref.read(tenantAdminRepositoryProvider);
  return await repository.getProfessors();
});

/// Provider for list of courts
final tenantCourtsProvider = FutureProvider<List<TenantCourtModel>>((
  ref,
) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido');
  }
  final repository = ref.read(tenantAdminRepositoryProvider);
  return await repository.getCourts();
});

/// Provider for filtering professors by status (active/inactive)
final filteredTenantProfessorsByStatusProvider =
    Provider.family<List<TenantProfessorModel>, String>((ref, statusFilter) {
      final professorsAsync = ref.watch(tenantProfessorsProvider);

      return professorsAsync.when(
        data: (professors) {
          if (statusFilter == 'all') {
            return professors;
          }
          final bool isActive = statusFilter == 'active';
          return professors
              .where((professor) => professor.isActive == isActive)
              .toList();
        },
        loading: () => [],
        error: (_, _) => [],
      );
    });

/// Provider for filtering courts by status (active/inactive)
final filteredTenantCourtsByStatusProvider =
    Provider.family<List<TenantCourtModel>, String>((ref, statusFilter) {
      final courtsAsync = ref.watch(tenantCourtsProvider);

      return courtsAsync.when(
        data: (courts) {
          if (statusFilter == 'all') {
            return courts;
          }
          final bool isActive = statusFilter == 'active';
          return courts.where((court) => court.isActive == isActive).toList();
        },
        loading: () => [],
        error: (_, _) => [],
      );
    });

/// Provider for searching courts by name, type or description
final filteredTenantCourtsProvider =
    Provider.family<List<TenantCourtModel>, String>((ref, query) {
      final courtsAsync = ref.watch(tenantCourtsProvider);

      return courtsAsync.when(
        data: (courts) {
          if (query.isEmpty) {
            return courts;
          }
          final lowercaseQuery = query.toLowerCase();
          return courts.where((court) {
            return court.name.toLowerCase().contains(lowercaseQuery) ||
                court.type.toLowerCase().contains(lowercaseQuery) ||
                (court.description?.toLowerCase().contains(lowercaseQuery) ??
                    false);
          }).toList();
        },
        loading: () => [],
        error: (_, _) => [],
      );
    });

// ============================================================================
// BOOKING PROVIDERS
// ============================================================================

/// Provider for booking pagination
class BookingPageNotifier extends Notifier<int> {
  @override
  int build() => 1;
  void setPage(int page) => state = page;
}

final bookingPageProvider = NotifierProvider<BookingPageNotifier, int>(
  BookingPageNotifier.new,
);

/// Providers for filters
class BookingStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? value) => state = value;
}

final bookingStatusFilterProvider =
    NotifierProvider<BookingStatusFilterNotifier, String?>(
      BookingStatusFilterNotifier.new,
    );

class BookingCourtFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? value) => state = value;
}

final bookingCourtFilterProvider =
    NotifierProvider<BookingCourtFilterNotifier, String?>(
      BookingCourtFilterNotifier.new,
    );

class BookingProfessorFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? value) => state = value;
}

final bookingProfessorFilterProvider =
    NotifierProvider<BookingProfessorFilterNotifier, String?>(
      BookingProfessorFilterNotifier.new,
    );

class BookingStudentSearchNotifier extends Notifier<String> {
  @override
  String build() => "";
  void set(String value) => state = value;
}

final bookingStudentSearchProvider =
    NotifierProvider<BookingStudentSearchNotifier, String>(
      BookingStudentSearchNotifier.new,
    );

/// Provider for fetching bookings with advanced filters
final tenantBookingsProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) async {
    final tenantId = ref.watch(currentTenantIdProvider);
    if (tenantId == null || tenantId.isEmpty) {
      throw Exception('Tenant ID requerido');
    }

    final repository = ref.read(tenantAdminRepositoryProvider);
    final page = ref.watch(bookingPageProvider);

    // Watch filters
    final status = ref.watch(bookingStatusFilterProvider);
    final courtId = ref.watch(bookingCourtFilterProvider);
    final professorId = ref.watch(bookingProfessorFilterProvider);
    final studentSearch = ref.watch(bookingStudentSearchProvider);

    return await repository.getBookings(
      page: page,
      limit: 20,
      status: status,
      courtId: courtId,
      professorId: professorId,
      search: studentSearch.isEmpty ? null : studentSearch,
    );
  },
);

/// Provider for booking statistics
final bookingStatsProvider = FutureProvider.autoDispose<BookingStatsModel>((
  ref,
) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido');
  }
  final repository = ref.read(tenantAdminRepositoryProvider);
  final dateRange = ref.watch(bookingStatsDateRangeProvider);
  return await repository.getBookingStats(
    from: dateRange?.start,
    to: dateRange?.end,
  );
});

class BookingStatsDateRangeNotifier extends Notifier<DateTimeRange?> {
  @override
  DateTimeRange? build() => null;
  void setRange(DateTimeRange? range) => state = range;
}

final bookingStatsDateRangeProvider =
    NotifierProvider<BookingStatsDateRangeNotifier, DateTimeRange?>(
      BookingStatsDateRangeNotifier.new,
    );

// ============================================================================
// PAYMENTS PROVIDERS
// ============================================================================

class PaymentsPageNotifier extends Notifier<int> {
  @override
  int build() => 1;
  void setPage(int page) => state = page;
}

final paymentsPageProvider = NotifierProvider<PaymentsPageNotifier, int>(
  PaymentsPageNotifier.new,
);

class PaymentsDateRangeNotifier extends Notifier<DateTimeRange?> {
  @override
  DateTimeRange? build() => null;
  void setRange(DateTimeRange? range) => state = range;
}

final paymentsDateRangeProvider =
    NotifierProvider<PaymentsDateRangeNotifier, DateTimeRange?>(
      PaymentsDateRangeNotifier.new,
    );

class PaymentStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setStatus(String? value) => state = value;
}

final paymentStatusFilterProvider =
    NotifierProvider<PaymentStatusFilterNotifier, String?>(
      PaymentStatusFilterNotifier.new,
    );

class PaymentMethodFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setMethod(String? value) => state = value;
}

final paymentMethodFilterProvider =
    NotifierProvider<PaymentMethodFilterNotifier, String?>(
      PaymentMethodFilterNotifier.new,
    );

class PaymentChannelFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setChannel(String? value) => state = value;
}

final paymentChannelFilterProvider =
    NotifierProvider<PaymentChannelFilterNotifier, String?>(
      PaymentChannelFilterNotifier.new,
    );

class PaymentSearchQueryNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setQuery(String? value) => state = value;
}

final paymentSearchQueryProvider =
    NotifierProvider<PaymentSearchQueryNotifier, String?>(
      PaymentSearchQueryNotifier.new,
    );

final tenantPaymentsProvider =
    FutureProvider.autoDispose<TenantPaymentsResponse>((ref) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }
      final repository = ref.read(tenantAdminRepositoryProvider);
      final page = ref.watch(paymentsPageProvider);
      final dateRange = ref.watch(paymentsDateRangeProvider);
      final status = ref.watch(paymentStatusFilterProvider);
      final method = ref.watch(paymentMethodFilterProvider);
      final channel = ref.watch(paymentChannelFilterProvider);
      final search = ref.watch(paymentSearchQueryProvider);

      return await repository.getPayments(
        page: page,
        limit: 20,
        from: dateRange?.start,
        to: dateRange?.end,
        status: status,
        paymentMethodType: method,
        channel: channel,
        search: search,
      );
    });

/// Notifier for administrative actions (e.g., confirming payments)
class TenantAdminActionsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  Future<void> confirmPayment(
    String paymentId, {
    required String method,
    String? note,
  }) async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(tenantAdminRepositoryProvider);
      await repository.confirmPayment(paymentId, method: method, note: note);

      // Invalidate relevant providers to refresh UI
      ref.invalidate(tenantPaymentsProvider);
      ref.invalidate(tenantMetricsProvider);

      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

final tenantAdminActionsProvider =
    NotifierProvider<TenantAdminActionsNotifier, AsyncValue<void>>(
      TenantAdminActionsNotifier.new,
    );

/// Provider for booking calendar
final bookingCalendarProvider = FutureProvider.autoDispose
    .family<Map<String, List<dynamic>>, ({DateTime from, DateTime to})>((
      ref,
      range,
    ) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }
      final repository = ref.read(tenantAdminRepositoryProvider);
      return await repository.getBookingCalendar(
        from: range.from,
        to: range.to,
      );
    });

/// Data for admin court grid: courts + bookings for a single day
class AdminCourtGridData {
  final List<TenantCourtModel> courts;
  final List<TenantBookingModel> bookings;

  AdminCourtGridData({required this.courts, required this.bookings});
}

/// Provider for admin court grid view: courts and bookings for the given date
final adminCourtGridDataProvider = FutureProvider.autoDispose
    .family<AdminCourtGridData, DateTime>((ref, date) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }
      final repository = ref.read(tenantAdminRepositoryProvider);
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      final courtsResult = await ref.read(tenantCourtsProvider.future);
      final activeCourts = courtsResult.where((c) => c.isActive).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      final bookingsResult = await repository.getBookings(
        from: startOfDay,
        to: endOfDay,
        page: 1,
        limit: 500,
      );
      final bookings =
          (bookingsResult['bookings'] as List<TenantBookingModel>?)
              ?.where(
                (b) =>
                    b.court != null &&
                    b.startTime != null &&
                    b.endTime != null &&
                    b.status != 'cancelled',
              )
              .toList() ??
          [];
      return AdminCourtGridData(courts: activeCourts, bookings: bookings);
    });

// ============================================================================
// STUDENT PROVIDERS
// ============================================================================

class StudentSearchNotifier extends Notifier<String> {
  @override
  String build() => "";
  void set(String value) => state = value;
}

final studentSearchProvider = NotifierProvider<StudentSearchNotifier, String>(
  StudentSearchNotifier.new,
);

class StudentPageNotifier extends Notifier<int> {
  @override
  int build() => 1;
  void setPage(int page) => state = page;
}

final studentPageProvider = NotifierProvider<StudentPageNotifier, int>(
  StudentPageNotifier.new,
);

/// Provider for fetching students with search and pagination
final tenantStudentsProvider =
    FutureProvider.autoDispose<TenantStudentsResponse>((ref) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }

      final repository = ref.read(tenantAdminRepositoryProvider);
      final page = ref.watch(studentPageProvider);
      final search = ref.watch(studentSearchProvider);

      return await repository.getStudents(
        page: page,
        search: search.isEmpty ? null : search,
      );
    });

// ============================================================================
// PROFESSOR BOOKINGS PROVIDER
// ============================================================================

/// Provider for fetching bookings for a specific professor
final professorBookingsProvider = FutureProvider.autoDispose
    .family<List<TenantBookingModel>, String>((ref, professorId) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }

      final repository = ref.read(tenantAdminRepositoryProvider);

      // Fetch bookings for this professor (upcoming and recent)
      final result = await repository.getBookings(
        professorId: professorId,
        page: 1,
        limit: 50,
      );

      return (result['bookings'] as List<TenantBookingModel>);
    });

class DebtSearchNotifier extends Notifier<String> {
  @override
  String build() => "";
  void set(String value) => state = value;
}

final debtSearchProvider = NotifierProvider<DebtSearchNotifier, String>(
  DebtSearchNotifier.new,
);

/// Provider for fetching debt report
final debtReportProvider = FutureProvider.autoDispose<TenantDebtReportModel>((
  ref,
) async {
  final tenantId = ref.watch(currentTenantIdProvider);
  if (tenantId == null || tenantId.isEmpty) {
    throw Exception('Tenant ID requerido');
  }

  final search = ref.watch(debtSearchProvider);
  final repository = ref.read(tenantAdminRepositoryProvider);

  return await repository.getDebtReport(search: search.isEmpty ? null : search);
});

class DirectoryListingNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(tenantInfoProvider).value?.listedInDirectory ?? true;

  Future<void> setListed(bool listed) async {
    final previous = state;
    state = listed;
    try {
      state = await ref
          .read(tenantAdminRepositoryProvider)
          .setListedInDirectory(listed);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }
}

final directoryListingProvider =
    NotifierProvider<DirectoryListingNotifier, bool>(
      DirectoryListingNotifier.new,
    );

/// Estado de la configuración de cobros online (sin llaves).
final tenantPaymentSettingsProvider =
    FutureProvider<TenantPaymentSettingsModel>((ref) async {
      final tenantId = ref.watch(currentTenantIdProvider);
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID requerido');
      }
      return ref.read(tenantAdminRepositoryProvider).getPaymentSettings();
    });

/// Guarda la configuración de cobros online y refresca los datos del club.
class TenantPaymentSettingsActionsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  Future<TenantPaymentSettingsModel> save(
    TenantPaymentSettingsUpdate update,
  ) async {
    state = const AsyncValue.loading();
    try {
      final saved = await ref
          .read(tenantAdminRepositoryProvider)
          .updatePaymentSettings(update);
      ref.invalidate(tenantPaymentSettingsProvider);
      ref.invalidate(tenantInfoProvider);
      ref.invalidate(currentTenantProvider);
      state = const AsyncValue.data(null);
      return saved;
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

final tenantPaymentSettingsActionsProvider =
    NotifierProvider<TenantPaymentSettingsActionsNotifier, AsyncValue<void>>(
      TenantPaymentSettingsActionsNotifier.new,
    );

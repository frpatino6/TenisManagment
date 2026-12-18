import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_calendar_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/court_calendar_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/court_calendar_provider.dart';

class FakeCourtCalendarRepository implements CourtCalendarRepository {
  final List<String> requested = [];
  Object? error;

  @override
  Future<CourtCalendarModel> getCalendar(String date) async {
    requested.add(date);
    if (error != null) throw error!;
    return CourtCalendarModel(
      date: date,
      courts: const [CalendarCourtModel(id: 'c1', name: 'Cancha 1')],
    );
  }
}

void main() {
  late FakeCourtCalendarRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = FakeCourtCalendarRepository();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [courtCalendarRepositoryProvider.overrideWithValue(repo)],
    );
  });

  tearDown(() => container.dispose());

  test('formatCalendarDate usa YYYY-MM-DD', () {
    expect(formatCalendarDate(DateTime.utc(2030, 3, 5)), '2030-03-05');
  });

  test('carga el calendario del día seleccionado', () async {
    final sub = container.listen(courtCalendarProvider, (_, _) {});
    container
        .read(courtCalendarDateProvider.notifier)
        .select(DateTime.utc(2030, 1, 1));
    final calendar = await container.read(courtCalendarProvider.future);
    expect(calendar.date, '2030-01-01');
    expect(repo.requested.last, '2030-01-01');
    container.read(courtCalendarDateProvider.notifier).shift(1);
    final next = await container.read(courtCalendarProvider.future);
    expect(next.date, '2030-01-02');
    sub.close();
  });

  test('propaga el error del repositorio', () async {
    repo.error = Exception('falla');
    final sub = container.listen(courtCalendarProvider, (_, _) {});
    await expectLater(
      container.read(courtCalendarProvider.future),
      throwsA(anything),
    );
    sub.close();
  });
}

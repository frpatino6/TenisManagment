import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/providers/provider_retry.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/professor/domain/repositories/professor_repository.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';

class MockProfessorRepository extends Mock implements ProfessorRepository {}

void main() {
  test('schedule by date is fetched again when the center changes', () async {
    final date = DateTime(2026, 1, 15);
    final repository = MockProfessorRepository();
    when(() => repository.getScheduleByDate(date)).thenAnswer((_) async => []);
    final container = ProviderContainer(
      overrides: [professorRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(scheduleByDateProvider(date), (_, _) {});
    await container.read(scheduleByDateProvider(date).future);

    container.read(currentTenantIdProvider.notifier).update('tenant-2');
    await container.read(scheduleByDateProvider(date).future);

    verify(() => repository.getScheduleByDate(date)).called(2);
  });

  test('refreshAll waits for the selected day to be fetched again', () async {
    final date = DateTime(2026, 1, 15);
    final repository = MockProfessorRepository();
    var calls = 0;
    var reloaded = false;
    when(() => repository.getScheduleByDate(date)).thenAnswer((_) async {
      if (++calls > 1) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        reloaded = true;
      }
      return [];
    });
    final container = ProviderContainer(
      overrides: [professorRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(selectedScheduleDateProvider, (_, _) {});
    container.read(selectedScheduleDateProvider.notifier).select(date);
    container.listen(scheduleByDateProvider(date), (_, _) {});
    await container.read(scheduleByDateProvider(date).future);

    await container.read(professorNotifierProvider.notifier).refreshAll();

    expect(reloaded, isTrue);
  });

  test('refreshAll finishes when the reload fails', () async {
    final date = DateTime(2026, 1, 15);
    final repository = MockProfessorRepository();
    when(
      () => repository.getScheduleByDate(date),
    ).thenAnswer((_) async => throw Exception('network'));
    final container = ProviderContainer(
      retry: appProviderRetry,
      overrides: [professorRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(selectedScheduleDateProvider, (_, _) {});
    container.read(selectedScheduleDateProvider.notifier).select(date);
    container.listen(scheduleByDateProvider(date), (_, _) {});

    await container
        .read(professorNotifierProvider.notifier)
        .refreshAll()
        .timeout(const Duration(seconds: 2));
  });
}

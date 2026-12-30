import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
}

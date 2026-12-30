import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/student/domain/repositories/student_repository.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';

class MockStudentRepository extends Mock implements StudentRepository {}

void main() {
  test('bookings are fetched again when the active center changes', () async {
    final repository = MockStudentRepository();
    when(() => repository.getBookings()).thenAnswer((_) async => []);
    final container = ProviderContainer(
      overrides: [studentRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(studentBookingsProvider, (_, _) {});
    await container.read(studentBookingsProvider.future);

    container.read(currentTenantIdProvider.notifier).update('tenant-2');
    await container.read(studentBookingsProvider.future);

    verify(() => repository.getBookings()).called(2);
  });
}

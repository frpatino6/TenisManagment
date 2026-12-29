import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/providers/tenant_suspension_provider.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/professor/domain/repositories/professor_repository.dart';
import 'package:tennis_management/features/professor/infrastructure/repositories/professor_repository_impl.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

class _WriteCase {
  final String name;
  final int successStatus;
  final String successBody;
  final Future<void> Function(ProfessorRepository repository) invoke;

  const _WriteCase({
    required this.name,
    required this.successStatus,
    required this.successBody,
    required this.invoke,
  });
}

final _professorJson = jsonEncode({
  'id': 'prof-1',
  'name': 'Profesor',
  'email': 'prof@example.com',
  'specialties': ['Tenis'],
  'hourlyRate': 50.0,
  'experienceYears': 2,
  'rating': 4.5,
  'totalStudents': 1,
  'totalClasses': 2,
  'monthlyEarnings': 100.0,
  'weeklyEarnings': 25.0,
});

final _writeCases = <_WriteCase>[
  _WriteCase(
    name: 'updateProfile',
    successStatus: 200,
    successBody: _professorJson,
    invoke: (repository) => repository.updateProfile(
      name: 'Profesor',
      phone: '3000000000',
      specialties: ['Tenis'],
      hourlyRate: 50,
      experienceYears: 2,
    ),
  ),
  _WriteCase(
    name: 'confirmClass',
    successStatus: 200,
    successBody: '',
    invoke: (repository) => repository.confirmClass('class-1'),
  ),
  _WriteCase(
    name: 'cancelClass',
    successStatus: 200,
    successBody: '',
    invoke: (repository) => repository.cancelClass('class-1', 'reason'),
  ),
  _WriteCase(
    name: 'createSchedule',
    successStatus: 201,
    successBody: jsonEncode({'id': 'schedule-1'}),
    invoke: (repository) => repository.createSchedule(
      date: DateTime(2026, 1, 1),
      startTime: DateTime(2026, 1, 1, 10),
      endTime: DateTime(2026, 1, 1, 11),
    ),
  ),
  _WriteCase(
    name: 'createSchedulesBatch',
    successStatus: 200,
    successBody: jsonEncode({'items': []}),
    invoke: (repository) => repository.createSchedulesBatch(
      schedules: [
        {
          'date': '2026-01-01T00:00:00.000',
          'startTime': '2026-01-01T10:00:00.000',
          'endTime': '2026-01-01T11:00:00.000',
        },
      ],
    ),
  ),
  _WriteCase(
    name: 'deleteSchedule',
    successStatus: 200,
    successBody: '',
    invoke: (repository) => repository.deleteSchedule('schedule-1'),
  ),
  _WriteCase(
    name: 'blockSchedule',
    successStatus: 200,
    successBody: '',
    invoke: (repository) => repository.blockSchedule('schedule-1', 'reason'),
  ),
  _WriteCase(
    name: 'unblockSchedule',
    successStatus: 200,
    successBody: '',
    invoke: (repository) => repository.unblockSchedule('schedule-1'),
  ),
  _WriteCase(
    name: 'completeClass',
    successStatus: 200,
    successBody: '',
    invoke: (repository) =>
        repository.completeClass('schedule-1', paymentAmount: 50),
  ),
  _WriteCase(
    name: 'cancelBooking',
    successStatus: 200,
    successBody: '',
    invoke: (repository) =>
        repository.cancelBooking('schedule-1', reason: 'reason'),
  ),
];

void main() {
  late MockFirebaseAuth auth;
  late MockUser user;

  setUp(() {
    auth = MockFirebaseAuth();
    user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken(true)).thenAnswer((_) async => 'id-token');
  });

  ({ProfessorRepositoryImpl repository, ProviderContainer container})
  createRepository(http.Client client, {String? tenantId = 'tenant-1'}) {
    final container = ProviderContainer(
      overrides: [
        appHttpClientProvider.overrideWith(
          (ref) => AppHttpClient(ref, client: client),
        ),
      ],
    );
    addTearDown(container.dispose);
    if (tenantId != null) {
      container.read(currentTenantIdProvider.notifier).update(tenantId);
    }
    final repository = ProfessorRepositoryImpl(
      firebaseAuth: auth,
      httpClient: container.read(appHttpClientProvider),
    );
    return (repository: repository, container: container);
  }

  group('ProfessorRepositoryImpl writes', () {
    for (final writeCase in _writeCases) {
      test('${writeCase.name} sends X-Tenant-ID header', () async {
        String? tenantHeader;
        String? authHeader;
        final mockClient = MockClient((request) async {
          tenantHeader = request.headers['X-Tenant-ID'];
          authHeader = request.headers['Authorization'];
          return http.Response(writeCase.successBody, writeCase.successStatus);
        });
        final created = createRepository(mockClient);

        await writeCase.invoke(created.repository);

        expect(tenantHeader, equals('tenant-1'));
        expect(authHeader, equals('Bearer id-token'));
      });

      test(
        '${writeCase.name} throws TenantSuspendedException on TENANT_SUSPENDED',
        () async {
          var calls = 0;
          final mockClient = MockClient((request) async {
            calls++;
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Este club está suspendido temporalmente',
                'code': 'TENANT_SUSPENDED',
              }),
              403,
            );
          });
          final created = createRepository(mockClient);

          await expectLater(
            writeCase.invoke(created.repository),
            throwsA(isA<TenantSuspendedException>()),
          );
          expect(calls, equals(1));
          expect(
            created.container.read(tenantSuspendedProvider),
            equals('Este club está suspendido temporalmente'),
          );
        },
      );
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/balance/domain/models/balance_movement_model.dart';
import 'package:tennis_management/features/balance/presentation/screens/balance_movements_screen.dart';
import 'package:tennis_management/features/student/domain/repositories/student_repository.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';

import '../../helpers/large_text.dart';

class MockStudentRepository extends Mock implements StudentRepository {}

class MockTenantAdminRepository extends Mock implements TenantAdminRepository {}

BalanceMovementPage pageOf(
  int page,
  int total,
  String id, {
  String? createdByName,
}) => BalanceMovementPage.fromResponse({
  'success': true,
  'data': {
    'page': page,
    'limit': 20,
    'total': total,
    'items': [
      {
        'id': id,
        'type': 'adjustment',
        'amount': -5000,
        'balanceBefore': 10000,
        'balanceAfter': 5000,
        'reason': 'Motivo $id',
        'createdByName': ?createdByName,
        'createdAt': '2026-12-17T10:00:00.000Z',
      },
    ],
  },
});

void main() {
  late MockStudentRepository studentRepository;
  late MockTenantAdminRepository adminRepository;

  setUpAll(() => initializeDateFormatting());

  setUp(() {
    studentRepository = MockStudentRepository();
    adminRepository = MockTenantAdminRepository();
  });

  Future<void> pump(WidgetTester tester, {String? studentId}) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
            studentRepositoryProvider.overrideWithValue(studentRepository),
            tenantAdminRepositoryProvider.overrideWithValue(adminRepository),
          ],
          child: MaterialApp(
            home: BalanceMovementsScreen(studentId: studentId),
          ),
        ),
      );

  testWidgets('shows loading first and then the empty state', (tester) async {
    when(() => studentRepository.getBalanceMovements(page: 1)).thenAnswer(
      (_) async => const BalanceMovementPage(page: 1, total: 0, items: []),
    );

    await pump(tester);
    expect(find.text('Sin movimientos'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('Sin movimientos'), findsOneWidget);
    expect(find.byType(FrostedScaffold), findsOneWidget);
  });

  testWidgets('admin view shows the author and loads the next page', (
    tester,
  ) async {
    when(
      () => adminRepository.getStudentBalanceMovements('s1', page: 1),
    ).thenAnswer((_) async => pageOf(1, 2, 'a', createdByName: 'Ana'));
    when(
      () => adminRepository.getStudentBalanceMovements('s1', page: 2),
    ).thenAnswer((_) async => pageOf(2, 2, 'b'));

    await pump(tester, studentId: 's1');
    await tester.pumpAndSettle();
    expect(find.textContaining('Hecho por: Ana'), findsOneWidget);

    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Motivo a'), findsOneWidget);
    expect(find.textContaining('Motivo b'), findsOneWidget);
    expect(find.text('Cargar más'), findsNothing);
    verifyZeroInteractions(studentRepository);
  });

  testWidgets('keeps the items when the next page fails', (tester) async {
    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => pageOf(1, 2, 'a'));
    when(
      () => studentRepository.getBalanceMovements(page: 2),
    ).thenAnswer((_) async => throw Exception('boom'));

    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Motivo a'), findsOneWidget);
    expect(find.textContaining('Hecho por'), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('scales down large movement amounts on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final page = BalanceMovementPage.fromResponse({
      'success': true,
      'data': {
        'page': 1,
        'limit': 20,
        'total': 1,
        'items': [
          {
            'id': 'big',
            'type': 'topup',
            'amount': 1234567890,
            'balanceBefore': 0,
            'balanceAfter': 1234567890,
            'createdAt': '2026-12-17T10:00:00.000Z',
          },
        ],
      },
    });
    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => page);

    await pump(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('+\$1.234.567.890'), findsOneWidget);
  });

  testWidgets('rows fit a small phone with large text', (tester) async {
    useSmallPhone(tester);
    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => pageOf(1, 2, 'a', createdByName: 'Ana'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          studentRepositoryProvider.overrideWithValue(studentRepository),
        ],
        child: largeTextApp(const BalanceMovementsScreen(), Brightness.dark),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(GlassListRow), findsOneWidget);
  });

  testWidgets('shows an error with retry', (tester) async {
    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => throw Exception('boom'));

    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Reintentar'), findsOneWidget);

    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => pageOf(1, 1, 'a'));
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Motivo a'), findsOneWidget);
  });

  testWidgets('panel con título y contador de movimientos', (tester) async {
    when(
      () => studentRepository.getBalanceMovements(page: 1),
    ).thenAnswer((_) async => pageOf(1, 1, 'a'));

    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Movimientos'), findsOneWidget);
    expect(find.text('1 movimiento'), findsOneWidget);
  });
}

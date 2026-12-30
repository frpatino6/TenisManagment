import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/student/domain/models/recent_activity_model.dart';
import 'package:tennis_management/features/student/domain/models/student_payment_model.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';
import 'package:tennis_management/features/student/presentation/screens/my_bookings_screen.dart';
import 'package:tennis_management/features/student/presentation/screens/recent_activity_screen.dart';
import 'package:tennis_management/features/student/presentation/screens/request_service_screen.dart';
import 'package:tennis_management/features/student/presentation/screens/student_payment_history_screen.dart';

import '../../../../helpers/large_text.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  const screens = <String, Widget>{
    'MyBookingsScreen': MyBookingsScreen(),
    'RecentActivityScreen': RecentActivityScreen(),
    'RequestServiceScreen': RequestServiceScreen(),
    'StudentPaymentHistoryScreen': StudentPaymentHistoryScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} uses the glass scaffold', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
            currentTenantProvider.overrideWith((ref) async => null),
            upcomingBookingsProvider.overrideWith((ref, filter) async => []),
            recentActivitiesTabProvider.overrideWith((ref, filter) async => []),
            paymentHistoryProvider.overrideWith((ref, filter) async => []),
          ],
          child: MaterialApp(home: entry.value),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FrostedScaffold), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('MyBookingsScreen empty state fits large text', (tester) async {
    useSmallPhone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          currentTenantProvider.overrideWith((ref) async => null),
          upcomingBookingsProvider.overrideWith((ref, filter) async => []),
        ],
        child: largeTextApp(const MyBookingsScreen(), Brightness.dark),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  final activity = RecentActivityModel(
    id: 'a1',
    type: 'booking',
    title: 'Reserva de clase individual',
    description: 'Clase con Maximiliano Rodríguez Fernández en Cancha 1',
    date: DateTime.now(),
    status: 'confirmed',
    icon: 'calendar_today',
    color: 'blue',
  );
  final payment = StudentPaymentModel(
    id: 'p1',
    amount: 1234567,
    date: DateTime(2024, 3, 5, 18, 30),
    status: 'pending',
    method: 'cash',
    description: 'Pago con saldo: individual_class',
    professorName: 'Maximiliano',
    tenantName: 'Club Deportivo Central',
  );
  final lists = <String, (Widget, String, String)>{
    'RecentActivityScreen': (
      const RecentActivityScreen(),
      activity.title,
      'Confirmado',
    ),
    'StudentPaymentHistoryScreen': (
      const StudentPaymentHistoryScreen(),
      'Pago con saldo: Clase individual',
      'PENDIENTE',
    ),
  };

  for (final entry in lists.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('${entry.key} list fits large text in ${brightness.name}', (
        tester,
      ) async {
        useSmallPhone(tester);
        final (screen, title, status) = entry.value;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
              recentActivitiesTabProvider.overrideWith(
                (ref, filter) async => [activity],
              ),
              activityHistoryProvider.overrideWith(
                (ref, filter) async => [activity],
              ),
              paymentHistoryProvider.overrideWith(
                (ref, filter) async => [payment],
              ),
            ],
            child: largeTextApp(screen, brightness),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(GlassListRow), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.text(status), findsOneWidget);
      });
    }
  }

  testWidgets('RecentActivityScreen history tab lists the activities', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          recentActivitiesTabProvider.overrideWith((ref, filter) async => []),
          activityHistoryProvider.overrideWith(
            (ref, filter) async => [activity],
          ),
        ],
        child: const MaterialApp(home: RecentActivityScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.byType(GlassListRow), findsOneWidget);
  });

  testWidgets(
    'RecentActivityScreen cuenta con sustantivo y sin Profesor solo',
    (tester) async {
      final nameless = RecentActivityModel(
        id: 'n1',
        type: 'booking',
        title: 'Reserva cancelada',
        description: 'Profesor ',
        date: DateTime.now(),
        status: 'cancelled',
        icon: 'calendar_today',
        color: 'red',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
            recentActivitiesTabProvider.overrideWith(
              (ref, filter) async => [nameless],
            ),
            activityHistoryProvider.overrideWith((ref, filter) async => []),
          ],
          child: const MaterialApp(home: RecentActivityScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 actividad'), findsOneWidget);
      expect(find.textContaining('Profesor'), findsNothing);
    },
  );
}

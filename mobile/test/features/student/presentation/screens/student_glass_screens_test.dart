import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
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
}

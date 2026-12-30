import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/super_admin/presentation/screens/owner_account_screen.dart';

import '../../../../helpers/large_text.dart';

void main() {
  testWidgets('should show the owner panel message and sign out button', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OwnerAccountScreen())),
    );

    expect(
      find.text('Esta cuenta se gestiona desde el panel del dueño'),
      findsOneWidget,
    );
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(find.byType(FrostedScaffold), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('should fit large text in ${brightness.name} mode', (
      tester,
    ) async {
      useSmallPhone(tester);

      await tester.pumpWidget(
        ProviderScope(
          child: largeTextApp(const OwnerAccountScreen(), brightness),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Cerrar sesión').hitTestable(), findsOneWidget);
    });
  }
}

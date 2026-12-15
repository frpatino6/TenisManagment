import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/super_admin/presentation/screens/owner_account_screen.dart';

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
  });
}

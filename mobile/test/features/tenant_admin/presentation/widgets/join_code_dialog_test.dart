import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/join_code_dialog.dart';

class MockTenantAdminRepository extends Mock implements TenantAdminRepository {}

void main() {
  testWidgets('should show the club code and regenerate it', (tester) async {
    final repository = MockTenantAdminRepository();
    when(repository.getJoinCode).thenAnswer((_) async => 'ABCD2345');
    when(repository.regenerateJoinCode).thenAnswer((_) async => 'WXYZ6789');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tenantAdminRepositoryProvider.overrideWithValue(repository),
          frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
        ],
        child: const MaterialApp(home: JoinCodeDialog()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ABCD2345'), findsOneWidget);

    await tester.tap(find.text('Cambiar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('dejará de funcionar'), findsOneWidget);
    verifyNever(repository.regenerateJoinCode);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    verifyNever(repository.regenerateJoinCode);
    expect(find.text('ABCD2345'), findsOneWidget);

    await tester.tap(find.text('Cambiar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cambiar código'));
    await tester.pumpAndSettle();
    expect(find.text('WXYZ6789'), findsOneWidget);
  });
}

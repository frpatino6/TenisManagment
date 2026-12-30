import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_payment_model.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_payments_list_screen.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('shows payments list with refresh action', (tester) async {
    final response = TenantPaymentsResponse(
      payments: [
        TenantPaymentModel(
          id: 'p1',
          reference: 'TRX-1',
          amount: 50000,
          currency: 'COP',
          status: 'APPROVED',
          gateway: 'WOMPI',
          date: DateTime(2026, 1, 10),
          studentName: 'Cliente Pago',
          customerEmail: 'cliente2@gmail.com',
          paymentMethodType: 'CARD',
          channel: 'direct',
        ),
      ],
      pagination: PaymentsPagination(
        page: 1,
        limit: 20,
        total: 1,
        totalPages: 1,
      ),
      totalAmount: 50000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
          tenantPaymentsProvider.overrideWithValue(AsyncValue.data(response)),
        ],
        child: const MaterialApp(home: TenantPaymentsListScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pagos'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.text('Ref: TRX-1'), findsOneWidget);
    expect(find.text('Cliente Pago'), findsOneWidget);
    expect(find.text('PAGO ONLINE'), findsOneWidget);
    expect(find.text('Estado'), findsOneWidget);
    expect(find.text('Método'), findsOneWidget);
    expect(find.text('Canal'), findsOneWidget);
    expect(find.text('7 días'), findsOneWidget);
    expect(find.text('30 días'), findsOneWidget);
    expect(find.text('90 días'), findsOneWidget);
  });
}

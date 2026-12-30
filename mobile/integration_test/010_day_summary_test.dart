import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tenant_admin/presentation/widgets/day_summary_card.dart';
import 'helpers/e2e_api.dart';
import 'helpers/e2e_ui.dart';

/// Spec 010 v1: resumen del día
/// - Admin ve la tarjeta "Resumen de hoy" en el home
/// - Valores coinciden con /metrics (paridad de cifras)
/// - Alumno y profesor reciben 403 en /reports/day-summary
void main() {
  initE2eBinding();

  testWidgets('spec 010: resumen del día', (tester) async {
    final errors = captureAppErrors();

    await startApp(tester);

    // === Setup: login como admin1 y obtener datos de /metrics ===
    await login(tester, 'admin1', 'Día a día');
    await wait(tester);

    final api = await ApiSession.signIn('admin1');
    final tenant = await api.call('GET', '/tenant/me') as Map<String, dynamic>;
    final tenantId = tenant['id'] ?? tenant['_id'];
    api.tenantId = tenantId.toString();

    // Obtener métricas actuales para comparar
    final metrics =
        await api.call('GET', '/tenant/metrics') as Map<String, dynamic>;
    final expectedCollected = metrics['collected'] ?? 0;
    final expectedReceivable = metrics['receivable'] ?? 0;

    debugPrint(
      'DATA: métricas collected=$expectedCollected receivable=$expectedReceivable',
    );

    // === Test 1: Admin ve la tarjeta ===
    final summaryCard = find.text('Resumen de hoy');
    await waitFor(tester, summaryCard);
    debugPrint('CHECK: tarjeta visible');

    // Verificar que los campos de dinero están presentes (dentro de la tarjeta del resumen)
    final daySummaryCard = find.byType(DaySummaryCard);

    final cobradoLabel = find.descendant(
      of: daySummaryCard,
      matching: find.text('Cobrado'),
    );
    final porCobrarLabel = find.descendant(
      of: daySummaryCard,
      matching: find.text('Por cobrar'),
    );
    final saldoFavorLabel = find.descendant(
      of: daySummaryCard,
      matching: find.text('Saldo a favor'),
    );

    expect(
      cobradoLabel,
      findsOneWidget,
      reason: 'Label Cobrado visible en tarjeta',
    );
    expect(
      porCobrarLabel,
      findsOneWidget,
      reason: 'Label Por cobrar visible en tarjeta',
    );
    expect(
      saldoFavorLabel,
      findsOneWidget,
      reason: 'Label Saldo a favor visible en tarjeta',
    );

    // Extraer valores de la tarjeta (solo los que están dentro de la tarjeta del resumen)
    final allTexts = tester
        .widgetList<Text>(
          find.descendant(of: daySummaryCard, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .toList();

    String? cobradoText, porCobrarText;

    for (int i = 0; i < allTexts.length; i++) {
      if (allTexts[i].startsWith(r'$')) {
        // El valor después de "Cobrado" es cobrado, después de "Por cobrar" es porCobrar
        if (cobradoText == null) {
          cobradoText = allTexts[i];
        } else if (porCobrarText == null) {
          porCobrarText = allTexts[i];
        }
      }
    }

    cobradoText ??= r'$0';
    porCobrarText ??= r'$0';

    debugPrint('DATA: tarjeta cobrado=$cobradoText porCobrar=$porCobrarText');

    // === Test 2: Paridad con /metrics ===
    // Los valores pueden diferir por formato (puntos vs comas), normalizar
    final cobradoValue =
        int.tryParse(cobradoText.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final porCobrarValue =
        int.tryParse(porCobrarText.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    // Permitir diferencia menor por timing (pagos en el instante del test)
    final collectedDiff = (cobradoValue - expectedCollected).abs();
    final receivableDiff = (porCobrarValue - expectedReceivable).abs();

    expect(
      collectedDiff < 1000,
      isTrue,
      reason:
          'Paridad collected: tarjeta=$cobradoValue metrics=$expectedCollected diff=$collectedDiff',
    );
    expect(
      receivableDiff < 1000,
      isTrue,
      reason:
          'Paridad receivable: tarjeta=$porCobrarValue metrics=$expectedReceivable diff=$receivableDiff',
    );

    debugPrint('CHECK: paridad con /metrics OK');

    // === Test 3: Permisos - alumno recibe 403 ===
    await logout(tester);
    await wait(tester);
    await login(tester, 'est1', 'Mis Reservas');
    await wait(tester);

    final studentApi = await ApiSession.signIn('est1');
    studentApi.tenantId = tenantId.toString();

    final studentResponse = await studentApi.send(
      'GET',
      '/tenant/reports/day-summary',
    );
    expect(
      studentResponse.status,
      403,
      reason: 'Alumno recibe 403 en /reports/day-summary',
    );

    debugPrint('CHECK: alumno 403 OK');

    // === Test 4: Permisos - profesor recibe 403 ===
    await logout(tester);
    await wait(tester);
    await login(tester, 'prof1', 'Panel del Profesor');
    await wait(tester);

    final profApi = await ApiSession.signIn('prof1');
    profApi.tenantId = tenantId.toString();

    final profResponse = await profApi.send(
      'GET',
      '/tenant/reports/day-summary',
    );
    expect(
      profResponse.status,
      403,
      reason: 'Profesor recibe 403 en /reports/day-summary',
    );

    debugPrint('CHECK: profesor 403 OK');

    // Cleanup
    await logout(tester);

    final errorCount = errors.length;
    debugPrint('CHECK errores-de-app: $errorCount');
    expect(errorCount, 0, reason: 'Sin errores de app');
  });
}

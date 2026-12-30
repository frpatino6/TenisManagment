import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/owner_panel/domain/models/owner_models.dart';
import 'package:tennis_management/features/owner_panel/presentation/providers/owner_panel_providers.dart';
import 'package:tennis_management/features/owner_panel/presentation/screens/owner_panel_screen.dart';
import '../../fake_owner_panel_repository.dart';
import '../../../../helpers/large_text.dart';

Future<FakeOwnerPanelRepository> pump(
  WidgetTester tester, {
  void Function(FakeOwnerPanelRepository)? setup,
}) async {
  final repository = FakeOwnerPanelRepository();
  setup?.call(repository);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [ownerPanelRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: OwnerPanelScreen()),
    ),
  );
  return repository;
}

void main() {
  testWidgets('muestra cargando en el primer frame', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('panel_loading')), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('clubes vacío muestra texto claro', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('No hay clubes para mostrar'), findsOneWidget);
  });

  testWidgets('error muestra mensaje y reintentar', (tester) async {
    await pump(tester, setup: (r) => r.error = Exception('boom'));
    await tester.pumpAndSettle();

    expect(find.textContaining('boom'), findsNothing);
    expect(find.textContaining('Exception'), findsNothing);
    expect(
      find.text('No pudimos cargar los datos. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('desactivar club pide confirmación', (tester) async {
    final repository = await pump(
      tester,
      setup: (r) => r.tenants = [
        const OwnerTenant(id: 't1', name: 'Club Uno', isActive: true),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tenant_switch_t1')));
    await tester.pumpAndSettle();
    expect(find.text('Desactivar club'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.activations, isEmpty);

    await tester.tap(find.byKey(const Key('tenant_switch_t1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();
    expect(repository.activations, ['t1:false']);
    expect(find.textContaining('Inactivo'), findsOneWidget);
  });

  testWidgets('prospectos vacío y cambio de estado', (tester) async {
    final repository = await pump(
      tester,
      setup: (r) => r.leads = [
        const OwnerLead(
          id: 'l1',
          clubName: 'Club Nuevo',
          contactName: 'Ana',
          email: 'a@a.com',
          phone: '123',
          status: LeadStatus.nuevo,
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prospectos'));
    await tester.pumpAndSettle();
    expect(find.text('Club Nuevo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lead_status_l1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contactado').last);
    await tester.pumpAndSettle();
    expect(repository.statusChanges, ['l1:contactado']);

    await tester.tap(find.byKey(const Key('lead_filter_descartado')));
    await tester.pumpAndSettle();
    expect(find.text('No hay prospectos para mostrar'), findsOneWidget);
  });

  testWidgets('métricas muestran cobrado y pendiente por separado', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Métricas'));
    await tester.pumpAndSettle();

    expect(find.text('\$1.500'), findsOneWidget);
    expect(find.text('\$300'), findsOneWidget);
    expect(find.text('\$1.800'), findsNothing);
  });

  testWidgets('auditoría vacío y con registros', (tester) async {
    await pump(
      tester,
      setup: (r) => r.audit = [
        AuditEntry(
          id: 'a1',
          action: 'tenant.deactivated',
          targetId: 't1',
          targetName: 'Club Uno',
          createdAt: DateTime(2026, 1, 2, 3, 4),
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auditoría'));
    await tester.pumpAndSettle();

    expect(find.text('Club desactivado: Club Uno'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('las listas caben con letra grande en ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      final repository = FakeOwnerPanelRepository()
        ..total = 40
        ..tenants = [
          const OwnerTenant(
            id: 't1',
            name: 'Club Deportivo Central del Norte',
            isActive: false,
          ),
        ]
        ..leads = [
          const OwnerLead(
            id: 'l1',
            clubName: 'Club Deportivo Nuevo del Sur',
            contactName: 'Maximiliano Rodríguez',
            email: 'maximiliano.rodriguez@example.com',
            phone: '3001234567',
            status: LeadStatus.contactado,
          ),
        ]
        ..audit = [
          AuditEntry(
            id: 'a1',
            action: 'tenant.deactivated',
            targetId: 't1',
            targetName: 'Club Deportivo Central del Norte',
            createdAt: DateTime(2026, 1, 2, 3, 4),
          ),
        ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ownerPanelRepositoryProvider.overrideWithValue(repository),
          ],
          child: largeTextApp(const OwnerPanelScreen(), brightness),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tenant_switch_t1')), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (final (tab, finder) in [
        ('Prospectos', find.byKey(const Key('lead_status_l1'))),
        ('Auditoría', find.textContaining('Club desactivado')),
      ]) {
        await tester.ensureVisible(find.text(tab));
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(finder, findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Cargar más'),
          100,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('las cuatro pestañas caben en un teléfono pequeño', (
    tester,
  ) async {
    useSmallPhone(tester);
    await pump(tester);
    await tester.pumpAndSettle();

    for (final label in ['Clubes', 'Prospectos', 'Métricas', 'Auditoría']) {
      expect(tester.getTopLeft(find.text(label)).dx, greaterThanOrEqualTo(0));
      expect(tester.getTopRight(find.text(label)).dx, lessThanOrEqualTo(360));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('clubes muestra título, contador y oculta el alta sin fecha', (
    tester,
  ) async {
    await pump(
      tester,
      setup: (r) => r.tenants = [
        const OwnerTenant(id: 't1', name: 'Club Uno', isActive: true),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Clubes registrados'), findsOneWidget);
    expect(find.text('1 club'), findsOneWidget);
    expect(find.textContaining('Alta'), findsNothing);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/owner_panel/domain/models/owner_models.dart';
import 'package:tennis_management/features/owner_panel/presentation/providers/owner_panel_providers.dart';
import '../../fake_owner_panel_repository.dart';

void main() {
  late FakeOwnerPanelRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeOwnerPanelRepository()
      ..tenants = [
        const OwnerTenant(id: 't1', name: 'Club Uno', isActive: true),
        const OwnerTenant(id: 't2', name: 'Club Dos', isActive: false),
      ]
      ..leads = [
        const OwnerLead(
          id: 'l1',
          clubName: 'Prospecto',
          contactName: 'Ana',
          email: 'a@a.com',
          phone: '1',
          status: LeadStatus.nuevo,
        ),
      ];
    container = ProviderContainer(
      overrides: [ownerPanelRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  test('setActive actualiza el estado local del club', () async {
    await container.read(ownerTenantsProvider.future);
    await container
        .read(ownerTenantsProvider.notifier)
        .setActive(repository.tenants.first, active: false);

    expect(repository.activations, ['t1:false']);
    expect(container.read(ownerTenantsProvider).value!.first.isActive, false);
  });

  test('la búsqueda recarga clubes con el texto', () async {
    await container.read(ownerTenantsProvider.future);
    container.read(tenantSearchProvider.notifier).update('  Uno ');
    await container.read(ownerTenantsProvider.future);

    expect(repository.searches.last, 'Uno');
  });

  test('changeStatus quita el prospecto si no cumple el filtro', () async {
    container.read(leadStatusFilterProvider.notifier).select(LeadStatus.nuevo);
    final page = await container.read(ownerLeadsProvider.future);
    await container
        .read(ownerLeadsProvider.notifier)
        .changeStatus(page.items.first, LeadStatus.contactado);

    expect(repository.statusChanges, ['l1:contactado']);
    expect(container.read(ownerLeadsProvider).value!.items, isEmpty);
  });

  test('changeStatus conserva el prospecto sin filtro', () async {
    final page = await container.read(ownerLeadsProvider.future);
    await container
        .read(ownerLeadsProvider.notifier)
        .changeStatus(page.items.first, LeadStatus.descartado);

    expect(
      container.read(ownerLeadsProvider).value!.items.first.status,
      LeadStatus.descartado,
    );
  });

  test('métricas mantienen cobrado y pendiente separados', () async {
    final metrics = await container.read(ownerMetricsProvider.future);

    expect(metrics.collected, 1500);
    expect(metrics.pending, 300);
  });

  test('un error del repositorio llega como AsyncError', () async {
    repository.error = Exception('fallo');
    await expectLater(
      container.read(ownerAuditProvider.future),
      throwsException,
    );
  });

  test('modelos parsean JSON del backend', () {
    final metrics = OwnerMetrics.fromJson({
      'collected': 10,
      'pending': 5,
      'tenants': {'total': 2, 'active': 1},
    });
    final entry = AuditEntry.fromJson({
      'id': 'a',
      'action': 'tenant.activated',
      'targetId': 't',
      'meta': {'name': 'Club'},
      'createdAt': '2026-01-02T03:04:00Z',
    });

    expect(metrics.activeTenants, 1);
    expect(entry.actionLabel, 'Club activado');
    expect(entry.targetName, 'Club');
  });
}

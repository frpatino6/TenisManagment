import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennis_management/features/professor/presentation/widgets/tenant_selector_widget.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';

void main() {
  group('TenantSelectorWidget', () {
    testWidgets('should display tenant selector widget', (
      WidgetTester tester,
    ) async {
      final testTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
      );

      final container = ProviderContainer(
        overrides: [
          // Override professorTenantsProvider directly instead of the service
          professorTenantsProvider.overrideWith((ref) async => [testTenant]),
          currentTenantProvider.overrideWith((ref) async => testTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 800,
                  height: 2000,
                  child: TenantSelectorWidget(),
                ),
              ),
            ),
          ),
        ),
      );

      // Pump multiple times to handle async providers and animations
      await tester.pump();
      await tester.pump();

      expect(find.byType(TenantSelectorWidget), findsOneWidget);

      // Wait for animations to complete before cleanup
      await tester.pump(const Duration(seconds: 2));

      // Clean up
      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should label suspended club', (WidgetTester tester) async {
      final suspendedTenant = TenantModel(
        id: 'tenant-1',
        name: 'Test Center',
        slug: 'test-center',
        isActive: true,
        tenantActive: false,
      );

      final container = ProviderContainer(
        overrides: [
          professorTenantsProvider.overrideWith(
            (ref) async => [
              suspendedTenant,
              TenantModel(
                id: 'tenant-2',
                name: 'Other Center',
                slug: 'other-center',
                isActive: true,
              ),
            ],
          ),
          currentTenantProvider.overrideWith((ref) async => suspendedTenant),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 800,
                  height: 2000,
                  child: TenantSelectorWidget(),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump();

      expect(find.text('club suspendido'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('should display when no tenant is selected', (
      WidgetTester tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          // Override professorTenantsProvider directly instead of the service
          professorTenantsProvider.overrideWith((ref) async => <TenantModel>[]),
          currentTenantProvider.overrideWith((ref) async => null),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 800,
                  height: 2000,
                  child: TenantSelectorWidget(),
                ),
              ),
            ),
          ),
        ),
      );

      // Pump multiple times to handle async providers
      await tester.pump();
      await tester.pump();

      // Widget should be visible even when no tenant is selected
      expect(find.byType(TenantSelectorWidget), findsOneWidget);

      // Wait for animations to complete before cleanup
      await tester.pump(const Duration(seconds: 2));

      // Clean up
      await tester.pumpWidget(Container());
      container.dispose();
    });

    testWidgets('is hidden with a single center', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            professorTenantsProvider.overrideWith(
              (ref) async => [
                for (var i = 1; i <= 1; i++)
                  TenantModel(
                    id: 'tenant-$i',
                    name: 'Center $i',
                    slug: 'center-$i',
                    isActive: true,
                  ),
              ],
            ),
            currentTenantProvider.overrideWith((ref) async => null),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: TenantSelectorWidget()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Seleccionar centro'), findsNothing);
    });

    testWidgets('is shown with two centers', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            professorTenantsProvider.overrideWith(
              (ref) async => [
                for (var i = 1; i <= 2; i++)
                  TenantModel(
                    id: 'tenant-$i',
                    name: 'Center $i',
                    slug: 'center-$i',
                    isActive: true,
                  ),
              ],
            ),
            currentTenantProvider.overrideWith((ref) async => null),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: TenantSelectorWidget()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Seleccionar centro'), findsOneWidget);
    });

    for (final (saved, message) in [
      (true, 'Centro cambiado a Center 2'),
      (false, 'No pudimos cambiar de centro. Inténtalo de nuevo.'),
    ]) {
      testWidgets('tells whether the center was saved: $saved', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tenantNotifierProvider.overrideWith(
                () => _FakeTenantNotifier(saved),
              ),
              professorTenantsProvider.overrideWith(
                (ref) async => [
                  for (var i = 1; i <= 2; i++)
                    TenantModel(
                      id: 'tenant-$i',
                      name: 'Center $i',
                      slug: 'center-$i',
                      isActive: true,
                    ),
                ],
              ),
              currentTenantProvider.overrideWith((ref) async => null),
            ],
            child: const MaterialApp(
              home: Scaffold(body: TenantSelectorWidget()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Seleccionar centro'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Center 2'));
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
      });
    }
  });
}

class _FakeTenantNotifier extends TenantNotifier {
  _FakeTenantNotifier(this.saved);

  final bool saved;

  @override
  AsyncValue<String?> build() => const AsyncValue.data(null);

  @override
  Future<bool> switchTenant(String tenantId) async => saved;
}

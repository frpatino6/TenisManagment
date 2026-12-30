import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/services/tenant_service.dart' as core;
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/preferences/presentation/providers/preferences_provider.dart';
import 'package:tennis_management/features/tenant/domain/models/directory_tenant_model.dart';
import 'package:tennis_management/features/tenant/domain/models/tenant_model.dart';
import 'package:tennis_management/features/tenant/domain/services/tenant_service.dart';
import 'package:tennis_management/features/tenant/presentation/screens/select_tenant_screen.dart';

import '../../../../helpers/large_text.dart';

class MockTenantService extends Mock implements TenantService {}

class MockCoreTenantService extends Mock implements core.TenantService {}

class FakeTenantId extends CurrentTenantIdNotifier {
  FakeTenantId(this.id);

  final String id;

  @override
  String? build() => id;
}

class FakeAuthNotifier extends AuthNotifier {
  int signOutCalls = 0;

  @override
  AsyncValue<UserModel?> build() => const AsyncValue.data(null);

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

void main() {
  late MockTenantService service;
  late MockCoreTenantService coreService;
  late FakeAuthNotifier authNotifier;

  setUp(() {
    service = MockTenantService();
    coreService = MockCoreTenantService();
    authNotifier = FakeAuthNotifier();
    when(() => service.getDirectory()).thenAnswer(
      (_) async => [const DirectoryTenant(id: 'd1', name: 'Club Directorio')],
    );
    when(() => coreService.loadTenant()).thenAnswer((_) async => null);
    when(() => coreService.setTenant(any())).thenAnswer((_) async => true);
  });

  Future<void> pump(WidgetTester tester, {String? currentTenantId}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (currentTenantId != null)
            currentTenantIdProvider.overrideWith(
              () => FakeTenantId(currentTenantId),
            ),
          tenantDomainServiceProvider.overrideWithValue(service),
          tenantServiceProvider.overrideWithValue(coreService),
          favoriteTenantsProvider.overrideWithValue(const []),
          authNotifierProvider.overrideWith(() => authNotifier),
        ],
        child: const MaterialApp(home: SelectTenantScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('SelectTenantScreen', () {
    testWidgets('should show other clubs excluding linked ones', (
      tester,
    ) async {
      when(() => service.getAvailableTenants()).thenAnswer(
        (_) async => [
          TenantModel(
            id: 't1',
            name: 'Club Vinculado',
            slug: 'vinculado',
            isActive: true,
          ),
        ],
      );

      await pump(tester);

      expect(find.text('Club Vinculado'), findsOneWidget);
      expect(find.text('Otros clubes'), findsOneWidget);
      expect(find.text('Club Directorio'), findsOneWidget);
      expect(find.text('Unirme'), findsNWidgets(2));
    });

    testWidgets('should not list linked club in other clubs', (tester) async {
      when(() => service.getAvailableTenants()).thenAnswer(
        (_) async => [
          TenantModel(id: 'a', name: 'Club A', slug: 'a', isActive: true),
        ],
      );
      when(() => service.getDirectory()).thenAnswer(
        (_) async => [
          const DirectoryTenant(id: 'a', name: 'Club A'),
          const DirectoryTenant(id: 'b', name: 'Club B'),
        ],
      );

      await pump(tester);

      expect(find.text('Club A'), findsOneWidget);
      expect(find.text('Club B'), findsOneWidget);
      expect(find.text('Otros clubes'), findsOneWidget);
      expect(find.text('Unirme'), findsNWidgets(2));
    });

    testWidgets('should show directory when student has no clubs', (
      tester,
    ) async {
      when(() => service.getAvailableTenants()).thenAnswer((_) async => []);

      await pump(tester);

      expect(find.text('Club Directorio'), findsOneWidget);
      expect(find.text('Unirme'), findsNWidgets(2));
    });

    testWidgets('should join directory club and reload clubs', (tester) async {
      var calls = 0;
      when(() => service.getAvailableTenants()).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? []
            : [
                TenantModel(
                  id: 'd1',
                  name: 'Club Directorio',
                  slug: 'dir',
                  isActive: false,
                ),
              ];
      });
      when(() => service.joinTenant('d1')).thenAnswer((_) async => 'd1');

      await pump(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Unirme'));
      await tester.pumpAndSettle();

      verify(() => service.joinTenant('d1')).called(1);
      verify(() => service.getAvailableTenants()).called(2);
    });

    testWidgets('should keep join code field visible when no clubs', (
      tester,
    ) async {
      when(() => service.getAvailableTenants()).thenAnswer((_) async => []);

      await pump(tester);

      expect(find.text('Ingresar código del centro'), findsOneWidget);
      expect(find.text('Unirme'), findsNWidgets(2));
    });

    testWidgets('should show suspended club with label', (tester) async {
      when(() => service.getAvailableTenants()).thenAnswer((_) async => []);
      when(() => service.getMyTenants()).thenAnswer(
        (_) async => [
          TenantModel(
            id: 's1',
            name: 'Club Suspendido',
            slug: 'suspendido',
            isActive: true,
            tenantActive: false,
          ),
        ],
      );

      await pump(tester);

      expect(find.text('Club Suspendido'), findsOneWidget);
      expect(find.text('club suspendido'), findsOneWidget);
    });

    testWidgets('should persist suspended club selection via backend', (
      tester,
    ) async {
      when(() => service.getAvailableTenants()).thenAnswer((_) async => []);
      when(() => service.getMyTenants()).thenAnswer(
        (_) async => [
          TenantModel(
            id: 's1',
            name: 'Club Suspendido',
            slug: 'suspendido',
            isActive: true,
            tenantActive: false,
          ),
        ],
      );
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SelectTenantScreen()),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tenantDomainServiceProvider.overrideWithValue(service),
            tenantServiceProvider.overrideWithValue(coreService),
            favoriteTenantsProvider.overrideWithValue(const []),
            authNotifierProvider.overrideWith(() => authNotifier),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Club Suspendido'));
      await tester.pumpAndSettle();

      verify(() => coreService.setTenant('s1')).called(1);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('should sign out when logout button is tapped', (tester) async {
      when(() => service.getAvailableTenants()).thenAnswer((_) async => []);

      await pump(tester);
      await tester.tap(find.byTooltip('Cerrar sesión'));
      await tester.pump();

      expect(authNotifier.signOutCalls, equals(1));
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'should fit large text on a small phone in ${brightness.name}',
        (tester) async {
          useSmallPhone(tester);
          when(() => service.getAvailableTenants()).thenAnswer(
            (_) async => [
              TenantModel(
                id: 't1',
                name: 'Club Deportivo Vinculado del Norte',
                slug: 'vinculado-del-norte',
                isActive: true,
              ),
            ],
          );
          when(() => service.getMyTenants()).thenAnswer((_) async => []);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                tenantDomainServiceProvider.overrideWithValue(service),
                tenantServiceProvider.overrideWithValue(coreService),
                favoriteTenantsProvider.overrideWithValue(const []),
                authNotifierProvider.overrideWith(() => authNotifier),
              ],
              child: largeTextApp(const SelectTenantScreen(), brightness),
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Club Directorio'),
            100,
            scrollable: find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(FrostedSurface), findsAtLeastNWidgets(1));
          expect(find.byType(GlassListRow), findsAtLeastNWidgets(1));
        },
      );
    }

    testWidgets('should not overflow with large text and open keyboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);
      when(() => service.getAvailableTenants()).thenAnswer(
        (_) async => [
          TenantModel(id: 't1', name: 'Club A', slug: 'a', isActive: true),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tenantDomainServiceProvider.overrideWithValue(service),
            tenantServiceProvider.overrideWithValue(coreService),
            favoriteTenantsProvider.overrideWithValue(const []),
            authNotifierProvider.overrideWith(() => authNotifier),
          ],
          child: largeTextApp(const SelectTenantScreen(), Brightness.light),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('should fit large text when loading clubs fails', (
      tester,
    ) async {
      useSmallPhone(tester);
      when(
        () => service.getAvailableTenants(),
      ).thenThrow(Exception('sin conexión con el servidor de clubes'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tenantDomainServiceProvider.overrideWithValue(service),
            tenantServiceProvider.overrideWithValue(coreService),
            favoriteTenantsProvider.overrideWithValue(const []),
            authNotifierProvider.overrideWith(() => authNotifier),
          ],
          child: largeTextApp(const SelectTenantScreen(), Brightness.light),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Reintentar'), findsOneWidget);
    });
  });

  testWidgets('el campo de código ocupa todo el ancho del buscador', (
    tester,
  ) async {
    when(() => service.getAvailableTenants()).thenAnswer((_) async => []);

    await pump(tester);

    final fields = find.byType(TextField);
    expect(
      tester.getSize(fields.at(1)).width,
      tester.getSize(fields.at(0)).width,
    );
  });

  testWidgets('el resaltado del club elegido queda dentro del panel', (
    tester,
  ) async {
    when(() => service.getAvailableTenants()).thenAnswer(
      (_) async => [
        TenantModel(id: 't1', name: 'Club Uno', slug: 'uno', isActive: true),
      ],
    );

    await pump(tester, currentTenantId: 't1');

    final highlight = tester.widget<Material>(
      find
          .ancestor(of: find.text('Club Uno'), matching: find.byType(Material))
          .at(0),
    );
    expect(highlight.borderRadius, isNotNull);
  });
}

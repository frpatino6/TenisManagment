import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/ranking/presentation/providers/ranking_user_provider.dart';
import 'package:tennis_management/features/ranking/presentation/screens/ranking_screen.dart';
import 'package:tennis_management/features/ranking/presentation/widgets/ranking_podium.dart';

import 'package:tennis_management/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tennis_management/features/ranking/infrastructure/repositories/mock_ranking_repository.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';

import '../../../../helpers/large_text.dart';

void main() {
  setUpAll(() {
    // Evitar errores de HTTP request en tests para NetworkImage
    HttpOverrides.global = null;
  });

  testWidgets('RankingScreen renders tabs and leaderboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rankingRepositoryProvider.overrideWithValue(MockRankingRepository()),
          rankingUserProvider.overrideWithValue(null),
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
        ],
        child: const MaterialApp(home: RankingScreen()),
      ),
    );

    // Verificar que el título esté presente
    expect(find.text('Rankings CourtHub'), findsOneWidget);

    // Verificar que las pestañas existan
    expect(find.text('Nivel (ELO)'), findsOneWidget);
    expect(find.text('La Raza (Mensual)'), findsOneWidget);

    // Esperar a que se carguen los datos mock
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Verificar que el podio esté presente
    expect(find.byType(RankingPodium), findsOneWidget);

    // Verificar que algunos de los jugadores mock estén en la lista
    // En el podio solo mostramos el primer nombre
    expect(find.text('Carlos'), findsOneWidget);
    expect(find.text('Jannik'), findsOneWidget);

    // Cambiar a la pestaña de Race
    await tester.tap(find.text('La Raza (Mensual)'));
    await tester.pumpAndSettle();

    // Verificar que los datos de Race se carguen
    // Jannik Sinner tiene 450 en Race en el mock
    expect(find.text('450'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('RankingScreen fits 411px in ${brightness.name} mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rankingRepositoryProvider.overrideWithValue(
              MockRankingRepository(),
            ),
            rankingUserProvider.overrideWithValue(null),
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const RankingScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(RankingPodium), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('should list rows at 360px x2 in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rankingRepositoryProvider.overrideWithValue(
              MockRankingRepository(),
            ),
            rankingUserProvider.overrideWithValue(null),
            frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          ],
          child: largeTextApp(const RankingScreen(), brightness),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.byType(GlassListRow), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}

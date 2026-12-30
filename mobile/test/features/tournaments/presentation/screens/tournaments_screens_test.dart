import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/tournaments/domain/models/tournament_model.dart';
import 'package:tennis_management/features/tournaments/domain/repositories/tournament_repository.dart';
import 'package:tennis_management/features/tournaments/presentation/providers/tournaments_provider.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/tournament_detail_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/tournaments_list_screen.dart';

import '../../../../helpers/large_text.dart';

class MockTournamentRepository extends Mock implements TournamentRepository {}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  final tournament = TournamentModel(
    id: 't',
    name: 'Campeonato Interclubes de Verano',
    description: 'Torneo abierto para todas las categorías del club',
    startDate: DateTime(2026, 12, 28),
    endDate: DateTime(2027, 1, 15),
    status: TournamentStatus.draft,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    categories: const [
      TournamentCategoryModel(
        id: 'c1',
        name: 'Categoría Intermedia',
        gender: CategoryGender.mixed,
        participants: [],
        format: TournamentFormat.hybrid,
        groupStageConfig: GroupStageConfig(
          numberOfGroups: 4,
          playersAdvancingPerGroup: 2,
          seedingMethod: SeedingMethod.random,
          pointsForWin: 3,
          pointsForDraw: 1,
          pointsForLoss: 0,
        ),
      ),
      TournamentCategoryModel(
        id: 'c2',
        name: 'Primera',
        gender: CategoryGender.female,
        participants: [],
        championId: 'x',
        championName: 'Valentina Rodríguez',
      ),
    ],
  );

  Widget app(Widget screen, Brightness brightness, String role) {
    final repository = MockTournamentRepository();
    when(
      () => repository.getTournaments(),
    ).thenAnswer((_) async => [tournament]);
    when(
      () => repository.getTournamentById('t'),
    ).thenAnswer((_) async => tournament);
    return ProviderScope(
      overrides: [
        tournamentRepositoryProvider.overrideWithValue(repository),
        frostedPaletteProvider.overrideWithValue(frostedPaletteForRole(role)),
        currentUserProvider.overrideWithValue(
          UserModel(id: 'u', email: 'u@test.com', name: 'U', role: role),
        ),
      ],
      child: largeTextApp(screen, brightness),
    );
  }

  for (final brightness in Brightness.values) {
    for (final role in ['student', 'tenant_admin']) {
      testWidgets(
        'should show the list without overflow in ${brightness.name} as $role',
        (tester) async {
          useSmallPhone(tester);
          await tester.pumpWidget(
            app(const TournamentsListScreen(), brightness, role),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text(tournament.name), findsOneWidget);
          expect(find.byType(GlassSliverList), findsOneWidget);
          expect(find.byType(GlassListRow), findsOneWidget);
        },
      );

      testWidgets(
        'should show the detail without overflow in ${brightness.name} as $role',
        (tester) async {
          useSmallPhone(tester);
          await tester.pumpWidget(
            app(
              const TournamentDetailScreen(tournamentId: 't'),
              brightness,
              role,
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Valentina Rodríguez'),
            300,
            scrollable: find.byType(Scrollable).first,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(FrostedSurface), findsWidgets);
        },
      );
    }
  }
}

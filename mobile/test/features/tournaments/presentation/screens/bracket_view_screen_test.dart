import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/tournaments/domain/models/bracket_model.dart';
import 'package:tennis_management/features/tournaments/domain/repositories/tournament_repository.dart';
import 'package:tennis_management/features/tournaments/presentation/providers/tournaments_provider.dart';
import 'package:tennis_management/features/tournaments/presentation/screens/bracket_view_screen.dart';
import 'package:tennis_management/features/tournaments/presentation/widgets/bracket_tree_widget.dart';

class MockTournamentRepository extends Mock implements TournamentRepository {}

class MockUser extends Mock implements UserModel {}

void main() {
  Future<BracketTreeWidget> pumpFor(
    WidgetTester tester, {
    required bool isAdmin,
  }) async {
    final repository = MockTournamentRepository();
    final user = MockUser();
    when(() => user.isTenantAdmin).thenReturn(isAdmin);
    when(() => repository.getBracket('t', 'c')).thenAnswer(
      (_) async => BracketModel(
        id: 'b',
        tournamentId: 't',
        categoryId: 'c',
        matches: const [BracketMatchModel(id: 'm', round: 1, position: 1)],
        status: BracketStatus.values.first,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tournamentRepositoryProvider.overrideWithValue(repository),
          currentUserProvider.overrideWithValue(user),
        ],
        child: const MaterialApp(
          home: BracketViewScreen(tournamentId: 't', categoryId: 'c'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<BracketTreeWidget>(find.byType(BracketTreeWidget));
  }

  testWidgets('should not let a non admin record results', (tester) async {
    final tree = await pumpFor(tester, isAdmin: false);

    expect(tree.onMatchTap, isNull);
  });

  testWidgets('should let the club admin record results', (tester) async {
    final tree = await pumpFor(tester, isAdmin: true);

    expect(tree.onMatchTap, isNotNull);
  });
}

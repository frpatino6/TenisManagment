import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/matches/domain/models/club_player.dart';
import 'package:tennis_management/features/matches/domain/repositories/match_repository.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/matches/presentation/screens/report_match_screen.dart';

import '../../../../helpers/large_text.dart';

class MockMatchRepository extends Mock implements MatchRepository {}

void main() {
  const rival = ClubPlayer(userId: 'u2', name: 'Maximiliano Fernández');

  Widget app(Brightness brightness, {required bool isStaff}) {
    final matches = MockMatchRepository();
    when(() => matches.getOpponents()).thenAnswer((_) async => [rival]);
    return ProviderScope(
      overrides: [
        matchRepositoryProvider.overrideWithValue(matches),
        frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
      ],
      child: largeTextApp(
        ReportMatchScreen(opponent: isStaff ? null : rival, isStaff: isStaff),
        brightness,
      ),
    );
  }

  for (final brightness in Brightness.values) {
    for (final isStaff in [false, true]) {
      testWidgets('should not overflow with large text in ${brightness.name}, '
          'staff $isStaff', (tester) async {
        useSmallPhone(tester);
        await tester.pumpWidget(app(brightness, isStaff: isStaff));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Confirmar Resultado'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(FrostedScaffold), findsOneWidget);
      });
    }
  }
}

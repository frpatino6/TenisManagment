import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/glass_list.dart';
import 'package:tennis_management/features/matches/domain/models/pending_match.dart';
import 'package:tennis_management/features/matches/presentation/providers/match_providers.dart';
import 'package:tennis_management/features/ranking/presentation/widgets/pending_matches_panel.dart';

import '../../../../helpers/large_text.dart';

void main() {
  const matches = [
    PendingMatch(
      id: '1',
      opponentName: 'Valentina Rodríguez',
      iWon: false,
      score: '6-4 3-6 7-5',
      canConfirm: true,
    ),
    PendingMatch(
      id: '2',
      opponentName: 'Ana',
      iWon: true,
      score: '6-0',
      canConfirm: false,
    ),
  ];

  for (final brightness in Brightness.values) {
    testWidgets('should keep actions at 360px x2 in ${brightness.name}', (
      tester,
    ) async {
      useSmallPhone(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pendingMatchesProvider.overrideWith((ref) async => matches),
          ],
          child: largeTextApp(
            const Scaffold(body: PendingMatchesPanel()),
            brightness,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GlassListPanel), findsOneWidget);
      expect(find.text('Rechazar'), findsOneWidget);
      expect(find.text('Confirmar'), findsOneWidget);
      expect(
        find.text('Esperando confirmación de Ana', skipOffstage: false),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

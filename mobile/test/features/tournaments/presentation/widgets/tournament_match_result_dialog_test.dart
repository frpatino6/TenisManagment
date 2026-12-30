import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tournaments/domain/models/bracket_model.dart';
import 'package:tennis_management/features/tournaments/presentation/widgets/tournament_match_result_dialog.dart';

void main() {
  testWidgets('should announce which winner is selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TournamentMatchResultDialog(
            match: BracketMatchModel(
              id: 'm',
              round: 1,
              position: 1,
              player1Id: 'a',
              player2Id: 'b',
            ),
            player1Name: 'Ana',
            player2Name: 'Bea',
          ),
        ),
      ),
    );
    final option = find.ancestor(
      of: find.byIcon(Icons.radio_button_unchecked).first,
      matching: find.byType(InkWell),
    );

    await tester.tap(option);
    await tester.pump();

    expect(
      tester.getSemantics(
        find.ancestor(
          of: find.byIcon(Icons.radio_button_checked),
          matching: find.byType(InkWell),
        ),
      ),
      isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true),
    );
    expect(
      tester.getSemantics(
        find.ancestor(
          of: find.byIcon(Icons.radio_button_unchecked),
          matching: find.byType(InkWell),
        ),
      ),
      isSemantics(isSelected: false, isInMutuallyExclusiveGroup: true),
    );
    semantics.dispose();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/tournaments/presentation/widgets/tournament_snack_bar.dart';

void main() {
  testWidgets('should tell error and success apart', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (builderContext) {
            context = builderContext;
            return const SizedBox();
          },
        ),
      ),
    );
    final colors = Theme.of(context).colorScheme;

    final success = tournamentSnackBar(context, 'ok');
    final error = tournamentSnackBar(context, 'fallo', isError: true);

    expect(success.backgroundColor, colors.primary);
    expect(error.backgroundColor, colors.error);
    expect((success.content as Text).style?.color, colors.onPrimary);
    expect((error.content as Text).style?.color, colors.onError);
  });
}

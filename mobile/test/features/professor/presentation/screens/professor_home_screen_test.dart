import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/features/professor/presentation/providers/professor_provider.dart';
import 'package:tennis_management/features/professor/presentation/screens/professor_home_screen.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('shows frosted panels while loading in ${brightness.name}', (
      tester,
    ) async {
      final pending = Completer<Never>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            professorInfoProvider.overrideWith((ref) => pending.future),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const ProfessorHomeScreen(),
          ),
        ),
      );

      expect(find.byType(FrostedBackground), findsOneWidget);
      expect(find.byType(FrostedPanel), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        FrostedPalette.of(tester.element(find.byType(FrostedPanel).first)),
        FrostedPalette.professor,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}

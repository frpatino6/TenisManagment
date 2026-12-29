import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tennis_management/core/widgets/action_tile_grid.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/features/home/presentation/widgets/quick_actions_grid.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';

void main() {
  group('QuickActionsGrid', () {
    testWidgets('should display quick actions for student', (
      WidgetTester tester,
    ) async {
      final user = UserModel(
        id: '1',
        name: 'John Doe',
        email: 'john@example.com',
        role: 'student',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: QuickActionsGrid(user: user)),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(FrostedIconWell), findsNWidgets(6));
    });

    testWidgets('should open ranking from student quick actions', (
      WidgetTester tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(
              body: SingleChildScrollView(
                child: QuickActionsGrid(
                  user: UserModel(
                    id: '1',
                    name: 'John Doe',
                    email: 'john@example.com',
                    role: 'student',
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/ranking',
            builder: (context, state) => const Text('ranking screen'),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ranking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ranking'));
      await tester.pumpAndSettle();

      expect(find.text('ranking screen'), findsOneWidget);
    });

    testWidgets('should display quick actions for professor', (
      WidgetTester tester,
    ) async {
      final user = UserModel(
        id: '1',
        name: 'John Doe',
        email: 'john@example.com',
        role: 'professor',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: QuickActionsGrid(user: user)),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(FrostedIconWell), findsNWidgets(4));
    });

    testWidgets('should not add its own glass or subtitles', (
      WidgetTester tester,
    ) async {
      const user = UserModel(
        id: '1',
        name: 'John Doe',
        email: 'john@example.com',
        role: 'student',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: QuickActionsGrid(user: user)),
        ),
      );

      expect(find.byType(FrostedPanel), findsNothing);
      expect(find.text('Revisa tu saldo'), findsNothing);
    });
  });
}

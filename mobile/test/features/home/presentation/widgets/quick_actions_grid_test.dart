import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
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

      // Should display grid
      expect(find.byType(GridView), findsOneWidget);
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

      // Should display grid
      expect(find.byType(GridView), findsOneWidget);
    });

    testWidgets('should not add extra top space or card margins', (
      WidgetTester tester,
    ) async {
      const user = UserModel(
        id: '1',
        name: 'John Doe',
        email: 'john@example.com',
        role: 'student',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(padding: EdgeInsets.only(top: 44)),
              child: SingleChildScrollView(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Acciones Rápidas'),
                    Gap(12),
                    QuickActionsGrid(user: user),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final grid = tester.widget<GridView>(find.byType(GridView));
      expect(grid.padding, EdgeInsets.zero);
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.mainAxisSpacing, 12);
      expect(delegate.crossAxisSpacing, 12);

      final cards = tester
          .widgetList<Card>(
            find.descendant(
              of: find.byType(GridView),
              matching: find.byType(Card),
            ),
          )
          .toList();
      expect(cards, isNotEmpty);
      for (final card in cards) {
        expect(card.margin, EdgeInsets.zero);
      }

      final titleBottom = tester
          .getBottomLeft(find.text('Acciones Rápidas'))
          .dy;
      final firstCardTop = tester
          .getTopLeft(
            find
                .descendant(
                  of: find.byType(GridView),
                  matching: find.byType(Card),
                )
                .first,
          )
          .dy;
      expect(firstCardTop - titleBottom, closeTo(12, 0.5));
    });
  });
}

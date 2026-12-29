import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/features/home/presentation/widgets/user_profile_card.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';

const _user = UserModel(
  id: '1',
  name: 'John Doe',
  email: 'john@example.com',
  role: 'student',
);

void main() {
  group('UserProfileCard', () {
    testWidgets('should greet by first name only', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserProfileCard(user: _user, onAccountTap: () {}),
          ),
        ),
      );

      expect(find.text('Hola, John'), findsOneWidget);
      expect(find.text('John Doe'), findsNothing);
      expect(find.text('john@example.com'), findsNothing);
      expect(find.text('Estudiante'), findsNothing);
    });

    testWidgets('should notify account button taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserProfileCard(user: _user, onAccountTap: () => taps++),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Cuenta'));

      expect(taps, 1);
    });
  });
}

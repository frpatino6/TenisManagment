import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/providers/tenant_provider.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/core/widgets/frosted_scaffold.dart';
import 'package:tennis_management/features/booking/presentation/providers/booking_provider.dart';
import 'package:tennis_management/features/booking/presentation/screens/book_class_screen.dart';
import 'package:tennis_management/features/preferences/domain/models/user_preferences_model.dart';
import 'package:tennis_management/features/preferences/presentation/providers/preferences_provider.dart';

class _LoadingPreferences extends PreferencesNotifier {
  @override
  AsyncValue<UserPreferencesModel> build() => const AsyncValue.loading();
}

void main() {
  testWidgets('BookClassScreen uses the frosted scaffold', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          frostedPaletteProvider.overrideWithValue(FrostedPalette.student),
          hasTenantProvider.overrideWith((ref) => false),
          currentTenantSuspendedProvider.overrideWith((ref) => false),
          professorsProvider.overrideWith((ref) async => []),
          preferencesNotifierProvider.overrideWith(_LoadingPreferences.new),
        ],
        child: const MaterialApp(home: BookClassScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FrostedScaffold), findsOneWidget);
    expect(find.text('Selecciona un centro primero'), findsOneWidget);
  });
}

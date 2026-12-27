import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/main_common.dart';
import 'package:tennis_management/main_prod.dart' as app;
import '../test_credentials.dart';

/// Acciones de UI compartidas. Las líneas `SHOT:<nombre>` marcan el momento de
/// capturar la pantalla desde el host.
void initE2eBinding() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
}

Future<void> wait(WidgetTester tester, [int seconds = 2]) async {
  for (var i = 0; i < seconds * 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 450 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  if (finder.evaluate().isEmpty) debugPrint('NOTFOUND: ${screenTexts(tester)}');
  expect(finder, findsWidgets);
  await wait(tester, 1);
}

Future<void> waitUntilGone(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 450 && finder.evaluate().isNotEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  expect(finder, findsNothing);
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await wait(tester, 1);
  await tester.tap(finder.first);
  await wait(tester, 1);
}

String screenTexts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join(' | ')
    .replaceAll('\n', ' / ');

Future<void> shot(WidgetTester tester, String name) async {
  await wait(tester, 2);
  debugPrint('TEXTS:$name: ${screenTexts(tester)}', wrapWidth: 100000);
  debugPrint('SHOT:$name');
  await wait(tester, 4);
}

Future<void> back(WidgetTester tester) => tap(tester, find.byType(BackButton));

Future<void> login(WidgetTester tester, String user, String home) async {
  await waitFor(tester, find.text('Inicia sesión en tu cuenta'));
  await tester.enterText(find.byType(TextFormField).at(0), '$user@tennis.test');
  await tester.enterText(find.byType(TextFormField).at(1), testUserPassword);
  FocusManager.instance.primaryFocus?.unfocus();
  await wait(tester);
  await tap(tester, find.text('Iniciar Sesión'));
  await waitFor(tester, find.text(home));
  await wait(tester, 4);
}

Future<void> logout(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TennisManagementApp)),
  );
  await container.read(authNotifierProvider.notifier).signOut();
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(key: UniqueKey(), child: const TennisManagementApp()),
  );
  await wait(tester, 4);
}

/// Arranca la app de producción y deja la pantalla de login.
Future<void> startApp(WidgetTester tester) async {
  app.main();
  await wait(tester, 5);
  if (find.text('Inicia sesión en tu cuenta').evaluate().isEmpty) {
    await logout(tester);
  }
}

/// Registra los errores de la app sin abortar el test.
List<String> captureAppErrors() {
  final errors = <String>[];
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is TestFailure) {
      originalOnError?.call(details);
      return;
    }
    final message = details.exceptionAsString();
    errors.add(message);
    debugPrint('APPERROR: $details', wrapWidth: 100000);
  };
  addTearDown(() => FlutterError.onError = originalOnError);
  return errors;
}

/// Primer ancestro del texto [time] que también contiene [control].
Finder inCardWith(Pattern time, Finder control) {
  final texts = find.textContaining(time);
  for (final element in texts.evaluate()) {
    Element? match;
    element.visitAncestorElements((ancestor) {
      final inside = find.descendant(
        of: find.byElementPredicate((e) => e == ancestor),
        matching: control,
      );
      final count = inside.evaluate().length;
      if (count == 0) return true;
      if (count == 1) match = inside.evaluate().first;
      return false;
    });
    if (match != null) {
      final found = match;
      return find.byElementPredicate((e) => e == found);
    }
  }
  return find.byElementPredicate((_) => false);
}

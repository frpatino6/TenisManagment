import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tennis_management/core/widgets/frosted_panel.dart';
import 'package:tennis_management/core/utils/club_time.dart';
import 'package:tennis_management/features/auth/domain/models/user_model.dart';
import 'package:tennis_management/features/auth/presentation/providers/auth_provider.dart';
import 'package:tennis_management/features/home/presentation/screens/home_screen.dart';
import 'package:tennis_management/features/home/presentation/widgets/next_class_card.dart';
import 'package:tennis_management/features/preferences/domain/models/user_preferences_model.dart';
import 'package:tennis_management/features/preferences/presentation/providers/preferences_provider.dart';
import 'package:tennis_management/features/student/domain/models/booking_model.dart';
import 'package:tennis_management/features/student/presentation/providers/student_provider.dart';

const _user = UserModel(
  id: '1',
  name: 'Maximiliano Rodriguez',
  email: 'maximiliano.rodriguez@example.com',
  role: 'student',
);

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this.initial);

  final AsyncValue<UserModel?> initial;

  @override
  AsyncValue<UserModel?> build() => initial;
}

BookingModel _booking(
  String id,
  String professor,
  Duration offset, {
  String status = 'confirmed',
}) => BookingModel.fromJson({
  'id': id,
  'status': status,
  'professor': {'id': id, 'name': professor},
  'schedule': {'startTime': clubNow().add(offset).toIso8601String()},
});

Future<void> _pumpHome(
  WidgetTester tester, {
  double textScale = 1,
  AsyncValue<UserModel?> auth = const AsyncValue.data(_user),
  bool favorites = true,
  Future<List<BookingModel>> Function()? bookings,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      for (final path in ['/book-class', '/my-bookings'])
        GoRoute(path: path, builder: (context, state) => Text('ruta $path')),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        authNotifierProvider.overrideWith(() => _FakeAuthNotifier(auth)),
        favoriteProfessorsProvider.overrideWithValue([
          if (favorites)
            FavoriteProfessor.fromJson(const {
              'id': 'p1',
              'name': 'Alejandro Fernandez',
              'email': 'ale@example.com',
              'specialties': ['Saque', 'Volea'],
            }),
        ]),
        favoriteTenantsProvider.overrideWithValue([
          if (favorites)
            FavoriteTenant.fromJson(const {
              'id': 't1',
              'name': 'Club Deportivo Central',
              'slug': 'club-deportivo-central',
            }),
        ]),
        studentBookingsProvider.overrideWith(
          (ref) => bookings?.call() ?? Future.value(<BookingModel>[]),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('es');
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    for (final favorites in [true, false]) {
      testWidgets('no overflow at scale $scale, favorites $favorites', (
        tester,
      ) async {
        await _pumpHome(tester, textScale: scale, favorites: favorites);

        expect(tester.takeException(), isNull);
        expect(find.text('Hola, Maximiliano'), findsOneWidget);
        expect(find.text('Reservar clase'), findsOneWidget);
        expect(find.text(_user.email), findsNothing);
        expect(find.text('Reservar Clase'), findsNothing);
      });
    }
  }

  testWidgets('account menu has no dead entries', (tester) async {
    await _pumpHome(tester, textScale: 2);

    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
    await tester.tap(find.byTooltip('Cuenta'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Perfil'), findsNothing);
    expect(find.text('Cerrar Sesión'), findsOneWidget);
  });

  testWidgets('exposes tooltips and header semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpHome(tester);

    expect(find.byIcon(Icons.arrow_forward_ios), findsNothing);
    expect(find.text('Ver horarios'), findsNothing);
    expect(find.text('Ver profesores'), findsNothing);
    expect(find.text('Reservar'), findsOneWidget);
    expect(find.text('Reservar cancha'), findsOneWidget);
    for (final title in ['Favoritos', 'Acciones Rápidas']) {
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: title, isHeader: true),
      );
    }
    handle.dispose();
  });

  testWidgets('groups have no nested glass', (tester) async {
    await _pumpHome(tester);

    expect(
      find.descendant(
        of: find.byType(FrostedPanel),
        matching: find.byType(FrostedPanel),
      ),
      findsNothing,
    );
  });

  testWidgets('error state hides technical details', (tester) async {
    await _pumpHome(
      tester,
      textScale: 2,
      auth: AsyncValue.error(Exception('secreto'), StackTrace.empty),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('secreto'), findsNothing);
    expect(
      find.text('Revisa tu conexión a internet e inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('primary booking button is visible without scrolling', (
    tester,
  ) async {
    await _pumpHome(tester);

    final button = find.text('Reservar clase');
    expect(tester.getBottomLeft(button).dy, lessThan(740));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('ruta /book-class'), findsOneWidget);
  });

  testWidgets('shows the nearest active class and opens bookings', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      textScale: 2,
      bookings: () async => [
        _booking('a', 'Lejano', const Duration(days: 9)),
        _booking('b', 'Cercano', const Duration(days: 3)),
        _booking('c', 'Pasado', const Duration(days: -1)),
        _booking(
          'd',
          'Cancelado',
          const Duration(days: 1),
          status: 'cancelled',
        ),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Cercano'), findsOneWidget);
    for (final name in ['Lejano', 'Pasado', 'Cancelado']) {
      expect(find.text(name), findsNothing);
    }
    await tester.ensureVisible(find.text('Cercano'));
    await tester.pump();
    await tester.tap(find.text('Cercano'));
    await tester.pumpAndSettle();
    expect(find.text('ruta /my-bookings'), findsOneWidget);
  });

  testWidgets('keeps the booking button while loading or on error', (
    tester,
  ) async {
    final pending = Completer<List<BookingModel>>();
    await _pumpHome(tester, bookings: () => pending.future);

    expect(find.text('Cargando tu próxima clase…'), findsOneWidget);
    expect(find.text('No tienes próximas clases'), findsNothing);
    expect(find.text('Reservar clase'), findsOneWidget);

    pending.completeError(Exception('secreto'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(NextClassCard), findsOneWidget);
    expect(find.text('No pudimos cargar tu próxima clase.'), findsOneWidget);
    expect(find.text('Reservar clase'), findsOneWidget);
  });
}

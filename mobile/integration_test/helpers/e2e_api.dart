import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tennis_management/core/utils/club_time.dart';
import '../test_credentials.dart';

const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://tenismanagment.onrender.com/api',
);
const _price = 50000;

/// Sesión por API de un usuario de prueba, en una app de Firebase secundaria
/// para no tocar la sesión de la interfaz.
class ApiSession {
  ApiSession._(this._auth, this.tenantId);

  final FirebaseAuth _auth;
  String? tenantId;

  static Future<ApiSession> signIn(String user, {String? tenantId}) async {
    final name = 'e2e-$user';
    final app = Firebase.apps.any((app) => app.name == name)
        ? Firebase.app(name)
        : await Firebase.initializeApp(
            name: name,
            options: Firebase.app().options,
          );
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth.signInWithEmailAndPassword(
      email: '$user@tennis.test',
      password: testUserPassword,
    );
    return ApiSession._(auth, tenantId);
  }

  Future<String?> idToken() => _auth.currentUser!.getIdToken();

  Future<({int status, dynamic body})> send(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final request = http.Request(method, Uri.parse('$_baseUrl$path'));
    request.headers.addAll({
      'Authorization': 'Bearer ${await _auth.currentUser!.getIdToken()}',
      'Content-Type': 'application/json',
      'X-Tenant-ID': ?tenantId,
    });
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await request.send());
    return (
      status: response.statusCode,
      body: response.body.isEmpty ? null : jsonDecode(response.body),
    );
  }

  Future<dynamic> call(
    String method,
    String path, [
    Map<String, Object?>? body,
  ]) async {
    final response = await send(method, path, body);
    if (response.status >= 300) {
      throw StateError('$method $path -> ${response.status} ${response.body}');
    }
    return response.body;
  }
}

class TestBooking {
  TestBooking(this.id, this.scheduleId, this.start, this.price);

  final String id;
  final String scheduleId;
  final DateTime start;
  final num price;

  /// Hora guardada, tal como la muestran las pantallas.
  String get time =>
      '${start.hour.toString().padLeft(2, '0')}:'
      '${start.minute.toString().padLeft(2, '0')}';
}

/// Datos propios de un test en el club biosalud: crea horarios y reservas de
/// est1 con prof1 y, al limpiar, cancela, deja el saldo en 0 y restaura el
/// centro activo y la configuración del club.
class E2eFixture {
  E2eFixture._(this.admin, this.professor, this.student);

  final ApiSession admin;
  final ApiSession professor;
  final ApiSession student;
  final List<TestBooking> _bookings = [];
  final List<String> _scheduleIds = [];
  final Set<String> _uiBookingIds = {};
  Set<String>? _previousBookingIds;
  late final String tenantName;
  String? studentId;
  Map<String, dynamic>? originalConfig;
  String? _studentTenant;
  String? _professorTenant;

  static Future<E2eFixture> create() async {
    final admin = await ApiSession.signIn('admin1');
    final tenant = await admin.call('GET', '/tenant/me') as Map;
    final tenantId = (tenant['id'] ?? tenant['_id']) as String;
    admin.tenantId = tenantId;
    final fixture = E2eFixture._(
      admin,
      await ApiSession.signIn('prof1', tenantId: tenantId),
      await ApiSession.signIn('est1', tenantId: tenantId),
    )..tenantName = tenant['name'] as String;
    fixture.originalConfig = Map<String, dynamic>.from(
      (tenant['config'] as Map?) ?? {},
    );
    fixture._studentTenant = await fixture._activeTenant(
      fixture.student,
      'student',
    );
    fixture._professorTenant = await fixture._activeTenant(
      fixture.professor,
      'professor',
    );
    await fixture.student.call('POST', '/student-dashboard/active-tenant', {
      'tenantId': tenantId,
    });
    await fixture.professor.call('POST', '/professor-dashboard/active-tenant', {
      'tenantId': tenantId,
    });
    return fixture;
  }

  Future<String?> _activeTenant(ApiSession session, String role) async {
    final response = await session.send(
      'GET',
      '/$role-dashboard/active-tenant',
    );
    final body = response.body;
    return response.status == 200 && body is Map
        ? body['tenantId'] as String?
        : null;
  }

  /// Horario de prof1 que empieza [fromNow] a partir de la hora actual del club.
  Future<({String id, DateTime start})> createSchedule(Duration fromNow) async {
    final target = clubNow().add(fromNow);
    final start = DateTime.utc(
      target.year,
      target.month,
      target.day,
      target.hour,
      target.minute,
    );
    final schedule = await professor
        .call('POST', '/professor-dashboard/schedules', {
          'date': start.toIso8601String(),
          'startTime': start.toIso8601String(),
          'endTime': start.add(const Duration(hours: 1)).toIso8601String(),
          'tenantId': admin.tenantId,
        });
    final scheduleId = schedule['id'] as String;
    _scheduleIds.add(scheduleId);
    return (id: scheduleId, start: start);
  }

  /// Recuerda las reservas actuales de est1 para reconocer (y cancelar) las
  /// que se creen desde la interfaz.
  Future<void> trackUiBookings() async {
    final me = await student.call('GET', '/student-dashboard/me');
    studentId = me['id'] as String;
    _previousBookingIds = {
      for (final item in await _studentBookings()) item['id'] as String,
    };
  }

  Future<List<Map<String, dynamic>>> newBookings() async {
    final created = [
      for (final item in await _studentBookings())
        if (!_previousBookingIds!.contains(item['id'])) item,
    ];
    _uiBookingIds.addAll(created.map((item) => item['id'] as String));
    return created;
  }

  Future<List<Map<String, dynamic>>> _studentBookings() async {
    final response = await student.call('GET', '/student-dashboard/bookings');
    return (response['items'] as List).cast<Map<String, dynamic>>();
  }

  /// Reserva de est1 que empieza [fromNow] a partir de la hora actual del club.
  Future<TestBooking> book(Duration fromNow, {bool paid = false}) async {
    final (id: scheduleId, :start) = await createSchedule(fromNow);
    final created = await student.call(
      'POST',
      '/student-dashboard/book-lesson',
      {
        'scheduleId': scheduleId,
        'serviceType': 'individual_class',
        'price': _price,
      },
    );
    studentId = created['studentId'] as String;
    final booking = TestBooking(
      created['id'] as String,
      scheduleId,
      start,
      created['price'] as num,
    );
    _bookings.add(booking);
    if (paid) {
      await admin.call('PATCH', '/tenant/bookings/${booking.id}/confirm', {
        'paymentStatus': 'paid',
        'method': 'cash',
      });
    }
    debugPrint('DATA: reserva ${booking.id} ${start.toIso8601String()}');
    return booking;
  }

  Future<num> balance() async {
    final details = await admin.call('GET', '/tenant/students/$studentId');
    return details['balance'] as num;
  }

  Future<String> status(TestBooking booking) async {
    final response = await admin.call('GET', '/tenant/bookings/${booking.id}');
    final data = response['data'] ?? response;
    return data['status'] as String;
  }

  Future<void> setBalance(num amount) => admin.call(
    'PATCH',
    '/tenant/students/$studentId/balance',
    {'amount': amount, 'type': 'set', 'reason': 'limpieza test e2e'},
  );

  Future<void> cleanUp() async {
    if (_previousBookingIds != null) {
      await _try('buscar reservas de la interfaz', newBookings);
    }
    for (final id in {..._bookings.map((b) => b.id), ..._uiBookingIds}) {
      await _try(
        'cancelar $id',
        () => admin.send('PATCH', '/tenant/bookings/$id/cancel', {}),
      );
    }
    if (studentId != null) {
      await _try('saldo a 0', () async {
        await setBalance(0);
        debugPrint('CLEAN: saldo=${await balance()}');
        return null;
      });
    }
    for (final id in _scheduleIds) {
      await _try(
        'borrar horario $id',
        () => professor.send('DELETE', '/professor-dashboard/schedules/$id'),
      );
    }
    await _try('restaurar configuración', () {
      return admin.send('PUT', '/tenant/me', {
        'config': {
          'cancellationPolicy': {'windowHours': 24},
          ...?originalConfig,
        },
      });
    });
    if (_studentTenant != null) {
      await _try(
        'centro activo alumno',
        () => student.call('POST', '/student-dashboard/active-tenant', {
          'tenantId': _studentTenant,
        }),
      );
    }
    if (_professorTenant != null) {
      await _try(
        'centro activo profesor',
        () => professor.call('POST', '/professor-dashboard/active-tenant', {
          'tenantId': _professorTenant,
        }),
      );
    }
  }

  Future<void> _try(String step, Future<Object?> Function() action) async {
    try {
      final result = await action();
      if (result is ({int status, dynamic body})) {
        debugPrint('CLEAN: $step -> ${result.status}');
      }
    } catch (error) {
      debugPrint('CLEAN-ERROR: $step: $error');
    }
  }
}

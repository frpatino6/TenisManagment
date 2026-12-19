import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/owner_panel/infrastructure/repositories/http_owner_panel_repository.dart';

class MockHttpClient extends Mock implements AppHttpClient {}

void main() {
  late MockHttpClient client;

  setUpAll(() => registerFallbackValue(Uri.parse('http://localhost')));

  setUp(() {
    client = MockHttpClient();
    when(
      () => client.get(any(), headers: any(named: 'headers')),
    ).thenAnswer((_) async => http.Response('{"tenants": []}', 200));
  });

  Map<String, String> sentHeaders() =>
      verify(
            () => client.get(any(), headers: captureAny(named: 'headers')),
          ).captured.single
          as Map<String, String>;

  test('envía Authorization Bearer con el token del tokenProvider', () async {
    final repo = HttpOwnerPanelRepository(
      client,
      tokenProvider: () async => 'firebase-token',
    );

    await repo.listTenants();

    expect(sentHeaders()['Authorization'], 'Bearer firebase-token');
  });

  test('sin token no envía Authorization y no falla', () async {
    final repo = HttpOwnerPanelRepository(
      client,
      tokenProvider: () async => null,
    );

    final tenants = await repo.listTenants();

    expect(tenants, isEmpty);
    expect(sentHeaders().containsKey('Authorization'), isFalse);
  });
}

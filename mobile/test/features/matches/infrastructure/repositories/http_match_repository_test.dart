import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/matches/infrastructure/repositories/http_match_repository.dart';

class MockHttpClient extends Mock implements AppHttpClient {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  test('should post the result as JSON with the token', () async {
    final client = MockHttpClient();
    final auth = MockFirebaseAuth();
    final user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken()).thenAnswer((_) async => 'token');
    when(
      () => client.post(
        any(),
        headers: any(named: 'headers'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => http.Response('{}', 201));

    await HttpMatchRepository(
      client,
      null,
      auth: auth,
    ).recordMatchResult(winnerId: 'a', loserId: 'b', score: '6-2');

    final captured = verify(
      () => client.post(
        any(),
        headers: captureAny(named: 'headers'),
        body: captureAny(named: 'body'),
      ),
    ).captured;
    expect(captured.first, {'Authorization': 'Bearer token'});
    expect(jsonDecode(captured.last as String)['winnerId'], 'a');
  });
}

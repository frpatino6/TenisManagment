import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/services/http_client.dart';
import 'package:tennis_management/features/ranking/infrastructure/repositories/http_ranking_repository.dart';

class MockHttpClient extends Mock implements AppHttpClient {}

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

void main() {
  late MockHttpClient client;
  late MockFirebaseAuth auth;
  late HttpRankingRepository repository;

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    client = MockHttpClient();
    auth = MockFirebaseAuth();
    final user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken()).thenAnswer((_) async => 'token');
    repository = HttpRankingRepository(client, null, auth: auth);
  });

  test('should send the token and parse the ELO ranking', () async {
    when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
      (_) async => http.Response(
        '[{"userId":"a","userName":"Ana","position":1,"eloScore":1216}]',
        200,
      ),
    );

    final rankings = await repository.getEloRankings();

    expect(rankings.single.name, 'Ana');
    expect(rankings.single.score, 1216);
    verify(
      () => client.get(any(), headers: {'Authorization': 'Bearer token'}),
    ).called(1);
  });

  test('should fail when there is no session', () {
    when(() => auth.currentUser).thenReturn(null);

    expect(repository.getRaceRankings(), throwsA(isA<Exception>()));
  });
}

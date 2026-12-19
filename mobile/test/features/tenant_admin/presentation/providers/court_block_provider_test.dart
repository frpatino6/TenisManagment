import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/exceptions/exceptions.dart';
import 'package:tennis_management/features/tenant_admin/domain/exceptions/court_exceptions.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/court_block_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/court_block_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/court_block_provider.dart';

class FakeCourtBlockRepository implements CourtBlockRepository {
  Object? createError;
  Object? deleteError;
  List<CourtBlockModel> blocks = [];
  int createCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<CourtBlockModel>> getBlocks({
    required String courtId,
    required DateTime from,
    DateTime? to,
  }) async => blocks;

  @override
  Future<CourtBlockModel> createBlock({
    required String courtId,
    required DateTime startTime,
    required DateTime endTime,
    required String reason,
  }) async {
    createCalls++;
    if (createError != null) throw createError!;
    return CourtBlockModel(
      id: 'new',
      courtId: courtId,
      startTime: startTime,
      endTime: endTime,
      reason: reason,
    );
  }

  @override
  Future<void> deleteBlock({
    required String courtId,
    required String blockId,
  }) async {
    deleteCalls++;
    if (deleteError != null) throw deleteError!;
  }
}

void main() {
  late FakeCourtBlockRepository repo;
  late ProviderContainer container;
  final start = DateTime.utc(2030, 1, 1, 10);
  final end = DateTime.utc(2030, 1, 1, 12);

  setUp(() {
    repo = FakeCourtBlockRepository();
    container = ProviderContainer(
      overrides: [courtBlockRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(courtBlockFormProvider, (_, _) {});
  });

  CourtBlockFormNotifier notifier() =>
      container.read(courtBlockFormProvider.notifier);

  test('courtBlocksProvider ordena por inicio', () async {
    repo.blocks = [
      CourtBlockModel(id: 'b', courtId: 'c', startTime: end, endTime: end),
      CourtBlockModel(id: 'a', courtId: 'c', startTime: start, endTime: end),
    ];
    final result = await container.read(courtBlocksProvider('c').future);
    expect(result.map((b) => b.id), ['a', 'b']);
  });

  test('create exitoso', () async {
    final ok = await notifier().create(
      courtId: 'c',
      startTime: start,
      endTime: end,
      reason: ' lluvia ',
    );
    expect(ok, isTrue);
    expect(container.read(courtBlockFormProvider).created, isTrue);
  });

  test('create valida fechas faltantes y rango inválido', () async {
    expect(
      await notifier().create(
        courtId: 'c',
        startTime: null,
        endTime: end,
        reason: '',
      ),
      isFalse,
    );
    expect(container.read(courtBlockFormProvider).errorMessage, isNotNull);
    expect(
      await notifier().create(
        courtId: 'c',
        startTime: end,
        endTime: start,
        reason: '',
      ),
      isFalse,
    );
    expect(repo.createCalls, 0);
  });

  test('create con conflictos expone la lista y no crea', () async {
    repo.createError = const CourtBlockConflictException('Conflicto', [
      BlockConflictModel(bookingId: '1', studentName: 'Ana'),
    ]);
    final ok = await notifier().create(
      courtId: 'c',
      startTime: start,
      endTime: end,
      reason: '',
    );
    final state = container.read(courtBlockFormProvider);
    expect(ok, isFalse);
    expect(state.hasConflicts, isTrue);
    expect(state.created, isFalse);
    expect(state.errorMessage, 'Conflicto');
  });

  test('create con error genérico deja mensaje', () async {
    repo.createError = NetworkException.serverError(statusCode: 500);
    await notifier().create(
      courtId: 'c',
      startTime: start,
      endTime: end,
      reason: '',
    );
    expect(container.read(courtBlockFormProvider).errorMessage, isNotNull);
  });

  test('delete devuelve null en éxito y mensaje en error', () async {
    expect(await notifier().delete(courtId: 'c', blockId: 'b'), isNull);
    repo.deleteError = NetworkException.serverError(statusCode: 500);
    expect(await notifier().delete(courtId: 'c', blockId: 'b'), isNotNull);
    expect(repo.deleteCalls, 2);
  });
}

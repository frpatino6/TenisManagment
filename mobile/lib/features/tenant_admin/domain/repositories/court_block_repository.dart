import '../models/court_block_model.dart';

abstract class CourtBlockRepository {
  Future<List<CourtBlockModel>> getBlocks({
    required String courtId,
    required DateTime from,
    DateTime? to,
  });

  Future<CourtBlockModel> createBlock({
    required String courtId,
    required DateTime startTime,
    required DateTime endTime,
    required String reason,
  });

  Future<void> deleteBlock({required String courtId, required String blockId});
}

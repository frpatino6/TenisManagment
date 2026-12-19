import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../../../../core/services/http_client.dart';
import '../../../../core/utils/club_time.dart';
import '../../domain/exceptions/court_exceptions.dart';
import '../../domain/models/court_block_model.dart';
import '../../domain/repositories/court_block_repository.dart';
import '../../infrastructure/repositories/court_block_repository_impl.dart';

final courtBlockRepositoryProvider = Provider<CourtBlockRepository>((ref) {
  final httpClient = ref.watch(appHttpClientProvider);
  return CourtBlockRepositoryImpl(httpClient: httpClient);
});

final courtBlocksProvider = FutureProvider.autoDispose
    .family<List<CourtBlockModel>, String>((ref, courtId) async {
      final repository = ref.watch(courtBlockRepositoryProvider);
      final blocks = await repository.getBlocks(
        courtId: courtId,
        from: clubNow(),
      );
      final sorted = [...blocks]
        ..sort((a, b) => a.startTime.compareTo(b.startTime));
      return sorted;
    });

class CourtBlockFormState {
  final bool isSubmitting;
  final String? errorMessage;
  final List<BlockConflictModel> conflicts;
  final bool created;

  const CourtBlockFormState({
    this.isSubmitting = false,
    this.errorMessage,
    this.conflicts = const [],
    this.created = false,
  });

  bool get hasConflicts => conflicts.isNotEmpty;
}

class CourtBlockFormNotifier extends Notifier<CourtBlockFormState> {
  @override
  CourtBlockFormState build() => const CourtBlockFormState();

  void reset() {
    state = const CourtBlockFormState();
  }

  Future<bool> create({
    required String courtId,
    required DateTime? startTime,
    required DateTime? endTime,
    required String reason,
  }) async {
    if (startTime == null || endTime == null) {
      state = const CourtBlockFormState(
        errorMessage: 'Selecciona fecha y hora de inicio y fin',
      );
      return false;
    }
    if (!endTime.isAfter(startTime)) {
      state = const CourtBlockFormState(
        errorMessage: 'La hora de fin debe ser posterior a la de inicio',
      );
      return false;
    }
    state = const CourtBlockFormState(isSubmitting: true);
    try {
      await ref
          .read(courtBlockRepositoryProvider)
          .createBlock(
            courtId: courtId,
            startTime: startTime,
            endTime: endTime,
            reason: reason.trim(),
          );
      ref.invalidate(courtBlocksProvider(courtId));
      state = const CourtBlockFormState(created: true);
      return true;
    } on CourtBlockConflictException catch (e) {
      state = CourtBlockFormState(
        errorMessage: e.message,
        conflicts: e.conflicts,
      );
      return false;
    } on AppException catch (e) {
      state = CourtBlockFormState(errorMessage: e.userMessage);
      return false;
    } catch (e) {
      state = CourtBlockFormState(errorMessage: e.toString());
      return false;
    }
  }

  Future<String?> delete({
    required String courtId,
    required String blockId,
  }) async {
    try {
      await ref
          .read(courtBlockRepositoryProvider)
          .deleteBlock(courtId: courtId, blockId: blockId);
      ref.invalidate(courtBlocksProvider(courtId));
      return null;
    } on AppException catch (e) {
      return e.userMessage;
    } catch (e) {
      return e.toString();
    }
  }
}

final courtBlockFormProvider =
    NotifierProvider.autoDispose<CourtBlockFormNotifier, CourtBlockFormState>(
      CourtBlockFormNotifier.new,
    );

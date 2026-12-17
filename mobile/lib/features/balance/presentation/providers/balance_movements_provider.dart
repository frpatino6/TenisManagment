import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../student/presentation/providers/student_provider.dart';
import '../../../tenant_admin/presentation/providers/tenant_admin_provider.dart';
import '../../domain/models/balance_movement_model.dart';

class BalanceMovementsState {
  final List<BalanceMovementModel> items;
  final int page;
  final int total;
  final bool isLoadingMore;
  final Object? loadMoreError;

  const BalanceMovementsState({
    required this.items,
    required this.page,
    required this.total,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  bool get hasMore => items.length < total;
}

/// A null [studentId] means the authenticated student's own history.
class BalanceMovementsNotifier extends AsyncNotifier<BalanceMovementsState> {
  BalanceMovementsNotifier(this.studentId);

  final String? studentId;

  @override
  Future<BalanceMovementsState> build() async {
    final result = await _fetch(1);
    return BalanceMovementsState(
      items: result.items,
      page: result.page,
      total: result.total,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(
      BalanceMovementsState(
        items: current.items,
        page: current.page,
        total: current.total,
        isLoadingMore: true,
      ),
    );
    try {
      final result = await _fetch(current.page + 1);
      if (!ref.mounted) return;
      final knownIds = current.items.map((item) => item.id).toSet();
      state = AsyncData(
        BalanceMovementsState(
          items: [
            ...current.items,
            ...result.items.where((item) => !knownIds.contains(item.id)),
          ],
          page: result.page,
          total: result.items.isEmpty ? current.items.length : result.total,
        ),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        BalanceMovementsState(
          items: current.items,
          page: current.page,
          total: current.total,
          loadMoreError: error,
        ),
      );
    }
  }

  Future<BalanceMovementPage> _fetch(int page) {
    final id = studentId;
    return id == null
        ? ref.read(studentRepositoryProvider).getBalanceMovements(page: page)
        : ref
              .read(tenantAdminRepositoryProvider)
              .getStudentBalanceMovements(id, page: page);
  }
}

final balanceMovementsProvider = AsyncNotifierProvider.autoDispose
    .family<BalanceMovementsNotifier, BalanceMovementsState, String?>(
      BalanceMovementsNotifier.new,
      retry: (_, _) => null,
    );

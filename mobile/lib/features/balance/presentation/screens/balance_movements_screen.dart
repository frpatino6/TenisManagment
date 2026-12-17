import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../providers/balance_movements_provider.dart';
import '../widgets/balance_movement_list.dart';

class BalanceMovementsScreen extends ConsumerWidget {
  final String? studentId;

  const BalanceMovementsScreen({super.key, this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = balanceMovementsProvider(studentId);
    final history = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(title: const Text('Movimientos de saldo')),
      body: history.when(
        skipLoadingOnRefresh: false,
        loading: () => const LoadingWidget(),
        error: (error, _) => AppErrorWidget.fromError(
          error,
          onRetry: () => ref.invalidate(provider),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.refresh(provider.future),
          child: data.items.isEmpty
              ? const CustomScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverFillRemaining(
                      child: EmptyStateWidget(
                        title: 'Sin movimientos',
                        message: 'Aún no hay movimientos de saldo.',
                        icon: Icons.receipt_long_outlined,
                      ),
                    ),
                  ],
                )
              : BalanceMovementList(
                  history: data,
                  onLoadMore: () => ref.read(provider.notifier).loadMore(),
                ),
        ),
      ),
    );
  }
}

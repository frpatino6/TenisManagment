import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/glass_list.dart';
import '../providers/owner_panel_providers.dart';
import 'panel_states.dart';

class AuditTab extends ConsumerWidget {
  const AuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audit = ref.watch(ownerAuditProvider);

    return audit.when(
      loading: () => const PanelLoading(),
      error: (error, _) => PanelError(
        message: panelErrorMessage(error),
        onRetry: () => ref.invalidate(ownerAuditProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return const PanelEmpty(
            icon: Icons.history,
            message: 'Aún no hay acciones registradas',
          );
        }
        return CustomScrollView(
          slivers: [
            GlassSliverList(
              title: 'Historial',
              detail: page.hasMore
                  ? '${page.items.length} cargadas'
                  : page.items.length == 1
                  ? '1 acción'
                  : '${page.items.length} acciones',
              itemCount: page.items.length,
              itemBuilder: (context, index) {
                final entry = page.items[index];
                return GlassListRow(
                  leading: const GlassListIconBlock(icon: Icons.history),
                  title: entry.targetName == null
                      ? entry.actionLabel
                      : '${entry.actionLabel}: ${entry.targetName}',
                  subtitles: [formatPanelDateTime(entry.createdAt)],
                );
              },
            ),
            if (page.hasMore)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: PanelLoadMore(
                    onPressed: () async {
                      try {
                        await ref.read(ownerAuditProvider.notifier).loadMore();
                      } catch (error) {
                        if (context.mounted) showPanelError(context, error);
                      }
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

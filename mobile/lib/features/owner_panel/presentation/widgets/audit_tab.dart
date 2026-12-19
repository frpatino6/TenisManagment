import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/owner_panel_providers.dart';
import 'panel_states.dart';

class AuditTab extends ConsumerWidget {
  const AuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audit = ref.watch(ownerAuditProvider);
    final theme = Theme.of(context);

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
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: page.items.length + (page.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == page.items.length) {
              return TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () async {
                  try {
                    await ref.read(ownerAuditProvider.notifier).loadMore();
                  } catch (error) {
                    if (context.mounted) showPanelError(context, error);
                  }
                },
                child: const Text('Cargar más'),
              );
            }
            final entry = page.items[index];
            return Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  entry.targetName == null
                      ? entry.actionLabel
                      : '${entry.actionLabel}: ${entry.targetName}',
                  style: theme.textTheme.titleSmall,
                ),
                subtitle: Text(formatPanelDateTime(entry.createdAt)),
              ),
            );
          },
        );
      },
    );
  }
}

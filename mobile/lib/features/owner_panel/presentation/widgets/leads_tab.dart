import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../domain/models/owner_models.dart';
import '../providers/owner_panel_providers.dart';
import 'panel_states.dart';

class LeadsTab extends ConsumerWidget {
  const LeadsTab({super.key});

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    OwnerLead lead,
    LeadStatus status,
  ) async {
    try {
      await ref.read(ownerLeadsProvider.notifier).changeStatus(lead, status);
    } catch (error) {
      if (context.mounted) showPanelError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(ownerLeadsProvider);
    final filter = ref.watch(leadStatusFilterProvider);
    final theme = Theme.of(context);

    final ink = FrostedInk.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textStyle = theme.textTheme.bodySmall?.copyWith(color: ink.ink);

    return Column(
      children: [
        FrostedPanel(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final option in <LeadStatus?>[null, ...LeadStatus.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('lead_filter_${option?.value ?? 'todos'}'),
                      label: Text(option?.label ?? 'Todos'),
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        color: filter == option ? ink.accent : ink.ink,
                      ),
                      backgroundColor: ink.well,
                      selectedColor: ink.accent.withValues(
                        alpha: isDark
                            ? FrostedPanel.darkButtonTintAlpha
                            : FrostedPanel.buttonTintAlpha,
                      ),
                      checkmarkColor: ink.accent,
                      side: BorderSide(
                        color: ink.accent.withValues(
                          alpha: filter == option ? 0.55 : 0.25,
                        ),
                      ),
                      selected: filter == option,
                      onSelected: (_) => ref
                          .read(leadStatusFilterProvider.notifier)
                          .select(option),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: leads.when(
            loading: () => const PanelLoading(),
            error: (error, _) => PanelError(
              message: panelErrorMessage(error),
              onRetry: () => ref.invalidate(ownerLeadsProvider),
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return const PanelEmpty(
                  icon: Icons.person_search_outlined,
                  message: 'No hay prospectos para mostrar',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: page.items.length + (page.hasMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == page.items.length) {
                    return PanelLoadMore(
                      onPressed: () async {
                        try {
                          await ref
                              .read(ownerLeadsProvider.notifier)
                              .loadMore();
                        } catch (error) {
                          if (context.mounted) showPanelError(context, error);
                        }
                      },
                    );
                  }
                  final lead = page.items[index];
                  return FrostedPanel(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lead.clubName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: ink.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${lead.contactName} · ${lead.email}',
                                  style: textStyle,
                                ),
                                Text(
                                  '${lead.phone} · ${formatPanelDate(lead.createdAt)}',
                                  style: textStyle,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<LeadStatus>(
                            key: Key('lead_status_${lead.id}'),
                            tooltip: 'Cambiar estado',
                            constraints: const BoxConstraints(minHeight: 48),
                            onSelected: (status) =>
                                _change(context, ref, lead, status),
                            itemBuilder: (_) => [
                              for (final status in LeadStatus.values)
                                PopupMenuItem(
                                  value: status,
                                  child: Text(status.label),
                                ),
                            ],
                            child: Chip(
                              label: Text(lead.status.label),
                              labelStyle: theme.textTheme.labelLarge?.copyWith(
                                color: ink.accent,
                              ),
                              backgroundColor: ink.well,
                              side: BorderSide(
                                color: ink.accent.withValues(alpha: 0.25),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/glass_list.dart';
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

  Widget _buildLead(BuildContext context, WidgetRef ref, OwnerLead lead) {
    final theme = Theme.of(context);
    final ink = FrostedInk.of(context);
    final large = GlassListRow.isLargeText(context);
    final statusMenu = PopupMenuButton<LeadStatus>(
      key: Key('lead_status_${lead.id}'),
      tooltip: 'Cambiar estado',
      constraints: const BoxConstraints(minHeight: 48),
      onSelected: (status) => _change(context, ref, lead, status),
      itemBuilder: (_) => [
        for (final status in LeadStatus.values)
          PopupMenuItem(value: status, child: Text(status.label)),
      ],
      child: Chip(
        label: Text(lead.status.label),
        labelStyle: theme.textTheme.labelLarge?.copyWith(color: ink.accent),
        backgroundColor: ink.well,
        side: BorderSide(color: ink.accent.withValues(alpha: 0.25)),
      ),
    );
    final row = GlassListRow(
      leading: const GlassListIconBlock(icon: Icons.person_search_outlined),
      title: lead.clubName,
      subtitles: [
        '${lead.contactName} · ${lead.email}',
        '${lead.phone} · ${formatPanelDate(lead.createdAt)}',
      ],
      trailing: large ? null : statusMenu,
    );
    if (!large) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: statusMenu,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(ownerLeadsProvider);
    final filter = ref.watch(leadStatusFilterProvider);
    final theme = Theme.of(context);

    final ink = FrostedInk.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
              return CustomScrollView(
                slivers: [
                  GlassSliverList(
                    title: 'Solicitudes',
                    detail: page.hasMore
                        ? '${page.items.length} cargados'
                        : page.items.length == 1
                        ? '1 prospecto'
                        : '${page.items.length} prospectos',
                    itemCount: page.items.length,
                    itemBuilder: (context, index) =>
                        _buildLead(context, ref, page.items[index]),
                  ),
                  if (page.hasMore)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverToBoxAdapter(
                        child: PanelLoadMore(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(ownerLeadsProvider.notifier)
                                  .loadMore();
                            } catch (error) {
                              if (context.mounted) {
                                showPanelError(context, error);
                              }
                            }
                          },
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

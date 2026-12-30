import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';

/// Active center of the user; opens the center selection.
class ActiveCenterButton extends ConsumerWidget {
  const ActiveCenterButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ink = FrostedInk.of(context);
    final label = ref
        .watch(currentTenantProvider)
        .when(
          data: (tenant) => tenant?.name ?? 'Seleccionar centro',
          loading: () => 'Cargando centro…',
          error: (error, stackTrace) => 'Centro no disponible',
        );

    return Semantics(
      button: true,
      hint: 'Cambiar de centro',
      child: InkWell(
        onTap: onTap ?? () => context.push('/select-tenant'),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(Icons.business, size: 20, color: ink.accent),
                const Gap(8),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: ink.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.expand_more, color: ink.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

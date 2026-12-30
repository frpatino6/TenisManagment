import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/audit_tab.dart';
import '../widgets/leads_tab.dart';
import '../widgets/metrics_tab.dart';
import '../widgets/tenants_tab.dart';

class OwnerPanelScreen extends ConsumerWidget {
  const OwnerPanelScreen({super.key});

  static const _tabs = ['Clubes', 'Prospectos', 'Métricas', 'Auditoría'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: _tabs.length,
      child: FrostedScaffold(
        palette: FrostedPalette.owner,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Panel del dueño'),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
          ),
        ],
        bottom: TabBar(
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            for (final label in _tabs)
              Tab(
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
              ),
          ],
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(
            children: [TenantsTab(), LeadsTab(), MetricsTab(), AuditTab()],
          ),
        ),
      ),
    );
  }
}

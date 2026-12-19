import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/audit_tab.dart';
import '../widgets/leads_tab.dart';
import '../widgets/metrics_tab.dart';
import '../widgets/tenants_tab.dart';

class OwnerPanelScreen extends ConsumerWidget {
  const OwnerPanelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Panel del dueño'),
          actions: [
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  ref.read(authNotifierProvider.notifier).signOut(),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Clubes'),
              Tab(text: 'Prospectos'),
              Tab(text: 'Métricas'),
              Tab(text: 'Auditoría'),
            ],
          ),
        ),
        body: const SafeArea(
          child: TabBarView(
            children: [TenantsTab(), LeadsTab(), MetricsTab(), AuditTab()],
          ),
        ),
      ),
    );
  }
}

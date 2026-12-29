import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/audit_tab.dart';
import '../widgets/leads_tab.dart';
import '../widgets/metrics_tab.dart';
import '../widgets/tenants_tab.dart';

class OwnerPanelScreen extends ConsumerWidget {
  const OwnerPanelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DefaultTabController(
      length: 4,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: FrostedScope(
          palette: FrostedPalette.owner,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(122),
              child: SafeArea(
                bottom: false,
                child: Builder(
                  builder: (context) => _buildHeader(context, ref),
                ),
              ),
            ),
            body: SafeArea(
              top: false,
              child: BackdropGroup(
                child: const TabBarView(
                  children: [
                    TenantsTab(),
                    LeadsTab(),
                    MetricsTab(),
                    AuditTab(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final ink = FrostedInk.of(context);

    return FrostedPanel(
      grouped: false,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  if (Navigator.of(context).canPop())
                    BackButton(color: ink.ink),
                  Icon(Icons.sports_tennis, color: ink.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Panel del dueño',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: ink.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar sesión',
                    icon: Icon(Icons.logout, color: ink.ink),
                    onPressed: () =>
                        ref.read(authNotifierProvider.notifier).signOut(),
                  ),
                ],
              ),
            ),
          ),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: ink.accent,
            unselectedLabelColor: ink.ink,
            indicatorColor: ink.accent,
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(text: 'Clubes'),
              Tab(text: 'Prospectos'),
              Tab(text: 'Métricas'),
              Tab(text: 'Auditoría'),
            ],
          ),
        ],
      ),
    );
  }
}

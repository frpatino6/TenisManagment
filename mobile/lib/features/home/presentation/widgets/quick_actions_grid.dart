import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../auth/domain/models/user_model.dart';

class QuickActionsGrid extends StatelessWidget {
  final UserModel user;

  const QuickActionsGrid({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final actions = user.isProfessor
        ? _getProfessorActions(context)
        : _getStudentActions(context);

    final columns = MediaQuery.textScalerOf(context).scale(10) > 13 ? 1 : 2;

    return Column(
      children: [
        for (var start = 0; start < actions.length; start += columns) ...[
          if (start > 0) const Gap(12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + columns; i++) ...[
                  if (i > start) const Gap(12),
                  Expanded(
                    child: i < actions.length
                        ? _buildActionCard(context, actions[i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActionCard(BuildContext context, QuickAction action) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.transparent,
      child: FrostedPanel(
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: action.color.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    action.icon,
                    size: 18,
                    color: FrostedInk.of(context).ink,
                  ),
                ),

                const Gap(6),

                Flexible(
                  child: Text(
                    action.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: FrostedInk.of(context).ink,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const Gap(4),

                Text(
                  action.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: FrostedInk.of(context).ink,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<QuickAction> _getProfessorActions(BuildContext context) {
    return [
      QuickAction(
        title: 'Publicar Horario',
        subtitle: 'Gestiona tu disponibilidad',
        icon: Icons.schedule,
        color: Colors.blue,
        onTap: () {
          // TODO: Implement schedule publishing
        },
      ),
      QuickAction(
        title: 'Mis Estudiantes',
        subtitle: 'Ve tus estudiantes',
        icon: Icons.people,
        color: Colors.green,
        onTap: () {
          context.push('/students-list');
        },
      ),
      QuickAction(
        title: 'Ingresos',
        subtitle: 'Revisa tus ganancias',
        icon: Icons.attach_money,
        color: Colors.orange,
        onTap: () {
          // TODO: Implement earnings tracking
        },
      ),
      QuickAction(
        title: 'Servicios',
        subtitle: 'Gestiona servicios',
        icon: Icons.sports_tennis,
        color: Colors.purple,
        onTap: () {
          // TODO: Implement service management
        },
      ),
    ];
  }

  List<QuickAction> _getStudentActions(BuildContext context) {
    return [
      QuickAction(
        title: 'Reservar Cancha',
        subtitle: 'Alquila una cancha directamente',
        icon: Icons.sports_tennis,
        color: Colors.teal,
        onTap: () {
          context.push('/book-court');
        },
      ),
      QuickAction(
        title: 'Mis Reservas',
        subtitle: 'Ve tus clases reservadas',
        icon: Icons.calendar_today,
        color: Colors.green,
        onTap: () {
          context.push('/my-bookings');
        },
      ),
      QuickAction(
        title: 'Actividad Reciente',
        subtitle: 'Consulta tu historial',
        icon: Icons.history,
        color: Colors.purple,
        onTap: () {
          context.push('/recent-activity');
        },
      ),
      QuickAction(
        title: 'Ranking',
        subtitle: 'Ver posiciones y puntuaciones',
        icon: Icons.leaderboard,
        color: const Color(0xFFCCFF00),
        onTap: () {
          context.push('/ranking');
        },
      ),
      QuickAction(
        title: 'Torneos',
        subtitle: 'Inscríbete y compite',
        icon: Icons.emoji_events,
        color: Colors.amber,
        onTap: () {
          context.push('/tournaments');
        },
      ),
      QuickAction(
        title: 'Mi Balance',
        subtitle: 'Revisa tu saldo',
        icon: Icons.account_balance_wallet,
        color: Colors.orange,
        onTap: () {
          context.push('/my-balance');
        },
      ),
    ];
  }
}

class QuickAction {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

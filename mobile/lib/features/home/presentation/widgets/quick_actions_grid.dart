import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/action_tile_grid.dart';
import '../../../auth/domain/models/user_model.dart';

class QuickActionsGrid extends StatelessWidget {
  final UserModel user;

  const QuickActionsGrid({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final actions = user.isProfessor
        ? _getProfessorActions(context)
        : _getStudentActions(context);

    return ActionTileGrid(
      columnOptions: user.isProfessor ? const [4, 2, 1] : const [3, 2, 1],
      actions: actions,
    );
  }

  List<QuickAction> _getProfessorActions(BuildContext context) {
    return [
      QuickAction(
        title: 'Publicar Horario',
        icon: Icons.schedule,
        color: Colors.blue,
        onTap: () {
          // TODO: Implement schedule publishing
        },
      ),
      QuickAction(
        title: 'Mis Estudiantes',
        icon: Icons.people,
        color: Colors.green,
        onTap: () {
          context.push('/students-list');
        },
      ),
      QuickAction(
        title: 'Ingresos',
        icon: Icons.attach_money,
        color: Colors.orange,
        onTap: () {
          // TODO: Implement earnings tracking
        },
      ),
      QuickAction(
        title: 'Servicios',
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
        icon: Icons.sports_tennis,
        color: Colors.teal,
        onTap: () {
          context.push('/book-court');
        },
      ),
      QuickAction(
        title: 'Mis Reservas',
        icon: Icons.calendar_today,
        color: Colors.green,
        onTap: () {
          context.push('/my-bookings');
        },
      ),
      QuickAction(
        title: 'Actividad Reciente',
        icon: Icons.history,
        color: Colors.purple,
        onTap: () {
          context.push('/recent-activity');
        },
      ),
      QuickAction(
        title: 'Ranking',
        icon: Icons.leaderboard,
        color: const Color(0xFFCCFF00),
        onTap: () {
          context.push('/ranking');
        },
      ),
      QuickAction(
        title: 'Torneos',
        icon: Icons.emoji_events,
        color: Colors.amber,
        onTap: () {
          context.push('/tournaments');
        },
      ),
      QuickAction(
        title: 'Mi Balance',
        icon: Icons.account_balance_wallet,
        color: Colors.orange,
        onTap: () {
          context.push('/my-balance');
        },
      ),
    ];
  }
}

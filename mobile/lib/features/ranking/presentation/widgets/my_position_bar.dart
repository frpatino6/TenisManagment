import 'package:flutter/material.dart';
import '../../../../core/widgets/frosted_surface.dart';
import '../../domain/models/user_ranking.dart';

class MyPositionBar extends StatelessWidget {
  final UserRanking? userRanking;

  const MyPositionBar({super.key, this.userRanking});

  @override
  Widget build(BuildContext context) {
    if (userRanking == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: FrostedSurface(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Tu posición: ${userRanking!.position}°',
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Puntaje actual',
                  style: TextStyle(color: scheme.onSurface, fontSize: 10),
                ),
                Text(
                  userRanking!.score.toInt().toString(),
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

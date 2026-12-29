import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../auth/domain/models/user_model.dart';

class UserProfileCard extends StatelessWidget {
  final UserModel user;
  final Widget? header;

  const UserProfileCard({super.key, required this.user, this.header});

  @override
  Widget build(BuildContext context) {
    return FrostedPanel(
      padding: header == null
          ? const EdgeInsets.all(20)
          : const EdgeInsets.fromLTRB(20, 8, 8, 20),
      child: header == null
          ? _buildProfile(context)
          : Column(
              children: [
                header!,
                Padding(
                  padding: const EdgeInsets.only(top: 12, right: 12),
                  child: _buildProfile(context),
                ),
              ],
            ),
    );
  }

  Widget _buildProfile(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: FrostedInk.of(context).accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: FrostedInk.of(context).accent,
                  width: 2,
                ),
              ),
              child: user.profileImageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.network(
                        user.profileImageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            user.isProfessor
                                ? Icons.sports_tennis
                                : Icons.person,
                            size: 30,
                            color: FrostedInk.of(context).accent,
                          );
                        },
                      ),
                    )
                  : Icon(
                      user.isProfessor ? Icons.sports_tennis : Icons.person,
                      size: 30,
                      color: FrostedInk.of(context).accent,
                    ),
            )
            .animate()
            .scale(duration: 400.ms, curve: Curves.easeOut)
            .fadeIn(duration: 300.ms),

        const Gap(16),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                    user.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: FrostedInk.of(context).ink,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 200.ms)
                  .slideX(begin: 0.2, end: 0),

              const Gap(4),

              Text(
                    user.email,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: FrostedInk.of(context).ink,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 400.ms)
                  .slideX(begin: 0.2, end: 0),

              const Gap(8),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FrostedInk.of(context).accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      user.isProfessor ? Icons.sports_tennis : Icons.school,
                      size: 16,
                      color: FrostedInk.of(context).accent,
                    ),
                    const Gap(4),
                    Text(
                      user.isProfessor ? 'Profesor' : 'Estudiante',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: FrostedInk.of(context).accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

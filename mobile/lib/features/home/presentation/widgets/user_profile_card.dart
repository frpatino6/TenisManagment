import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../auth/domain/models/user_model.dart';

/// Compact home header: avatar, greeting and account button.
class UserProfileCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onAccountTap;
  final Widget? footer;

  const UserProfileCard({
    super.key,
    required this.user,
    required this.onAccountTap,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;

    return FrostedPanel(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Builder(
        builder: (context) {
          final greeting = Text(
            'Hola, ${user.name.split(' ').first}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: FrostedInk.of(context).ink,
              fontWeight: FontWeight.w600,
            ),
          );
          final row = Row(
            children: [
              if (Navigator.of(context).canPop()) const BackButton(),
              _buildAvatar(context),
              const Gap(12),
              if (largeText) const Spacer() else Expanded(child: greeting),
              IconButton(
                onPressed: onAccountTap,
                icon: const Icon(Icons.account_circle_outlined),
                tooltip: 'Cuenta',
              ),
            ],
          );

          if (!largeText && footer == null) return row;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row,
              if (largeText) ...[const Gap(4), greeting, const Gap(4)],
              ?footer,
            ],
          );
        },
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final accent = FrostedInk.of(context).accent;
    final fallback = Icon(
      user.isProfessor ? Icons.sports_tennis : Icons.person,
      size: 24,
      color: accent,
    );

    return Container(
      width: 44,
      height: 44,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: 2),
      ),
      child: user.profileImageUrl != null
          ? Image.network(
              user.profileImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            )
          : fallback,
    );
  }
}

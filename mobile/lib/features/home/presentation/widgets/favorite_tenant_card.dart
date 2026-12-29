import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../preferences/domain/models/user_preferences_model.dart';
import '../../../../core/widgets/web_image.dart';

/// Widget to display favorite tenant (center) card in home screen
class FavoriteTenantCard extends ConsumerWidget {
  final FavoriteTenant tenant;

  const FavoriteTenantCard({super.key, required this.tenant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FrostedPanel(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          // Navigate to tenant selection screen
          context.push('/select-tenant');
        },
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (tenant.logo != null && tenant.logo!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: WebImage(
                        imageUrl: tenant.logo!,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildDefaultIcon(context);
                        },
                      ),
                    )
                  else
                    _buildDefaultIcon(context),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.favorite,
                              color: FrostedInk.of(context).danger,
                              size: 18,
                            ),
                            const Gap(4),
                            Text(
                              'Centro Favorito',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: FrostedInk.of(context).ink,
                              ),
                            ),
                          ],
                        ),
                        const Gap(4),
                        Text(
                          tenant.name,
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: FrostedInk.of(context).ink,
                          ),
                        ),
                        Text(
                          tenant.slug,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: FrostedInk.of(context).ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.arrow_forward_ios,
                      color: FrostedInk.of(context).ink,
                      size: 20,
                    ),
                    onPressed: () {
                      context.push('/select-tenant');
                    },
                  ),
                ],
              ),
              const Gap(16),
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        context.push('/book-class');
                      },
                      icon: const Icon(Icons.people, size: 18),
                      label: Text(
                        'Ver profesores',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      style: FrostedPanel.buttonStyle(context),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        context.push('/book-court');
                      },
                      icon: const Icon(Icons.sports_tennis, size: 18),
                      label: Text(
                        'Reservar cancha',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      style: FrostedPanel.buttonStyle(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().slideY(begin: 0.1, end: 0);
  }

  Widget _buildDefaultIcon(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: FrostedInk.of(context).accent.withValues(alpha: 0.1),
      ),
      child: Icon(
        Icons.business,
        color: FrostedInk.of(context).accent,
        size: 32,
      ),
    );
  }
}

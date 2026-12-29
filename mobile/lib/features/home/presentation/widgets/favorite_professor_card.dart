import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../preferences/domain/models/user_preferences_model.dart';

/// Widget to display favorite professor card in home screen
/// Shows professor info and the booking action
class FavoriteProfessorCard extends StatelessWidget {
  final FavoriteProfessor professor;

  const FavoriteProfessorCard({super.key, required this.professor});

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;

    return FrostedPanel(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          // Navigate to professor schedules
          context.push(
            '/professor/${professor.id}/schedules?name=${professor.name}',
          );
        },
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (!largeText) ...[
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: FrostedInk.of(
                          context,
                        ).accent.withValues(alpha: 0.1),
                      ),
                      child: Center(
                        child: Text(
                          professor.name.isNotEmpty
                              ? professor.name[0].toUpperCase()
                              : '?',
                          style: GoogleFonts.inter(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: FrostedInk.of(context).accent,
                          ),
                        ),
                      ),
                    ),
                    const Gap(16),
                  ],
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
                            Flexible(
                              child: Text(
                                'Profesor Favorito',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: FrostedInk.of(context).ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Gap(4),
                        Text(
                          professor.name,
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: FrostedInk.of(context).ink,
                          ),
                        ),
                        if (professor.specialties.isNotEmpty) ...[
                          const Gap(4),
                          Text(
                            professor.specialties.join(', '),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: FrostedInk.of(context).ink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const Gap(16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.push(
                      '/professor/${professor.id}/schedules?name=${professor.name}',
                    );
                  },
                  icon: const Icon(Icons.book_online, size: 18),
                  label: Text(
                    'Reservar',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                  style: FrostedPanel.buttonStyle(context, emphasized: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

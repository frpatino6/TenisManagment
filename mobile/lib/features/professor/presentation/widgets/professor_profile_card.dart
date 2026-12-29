import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../providers/professor_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';

class ProfessorProfileCard extends ConsumerWidget {
  const ProfessorProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final professorInfo = ref.watch(professorInfoProvider);

    return professorInfo.when(
      data: (professor) {
        final ink = FrostedInk.of(context);
        return FrostedPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ink.accent.withValues(alpha: 0.1),
                      border: Border.all(color: ink.accent, width: 2),
                    ),
                    child: Icon(Icons.person, color: ink.accent, size: 30),
                  ).animate().scale(duration: 400.ms, curve: Curves.easeOut),
                  const Gap(16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          professor.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: FrostedInk.of(context).ink,
                          ),
                        ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                        const Gap(4),
                        Text(
                          professor.email,
                          style: TextStyle(
                            fontSize: 14,
                            color: FrostedInk.of(context).ink,
                          ),
                        ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                        const Gap(8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ink.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Profesor',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: ink.accent,
                            ),
                          ),
                        ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                      ],
                    ),
                  ),

                  IconButton(
                    style: FrostedPanel.buttonStyle(context),
                    onPressed: () {
                      context.push('/edit-profile');
                    },
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),

              const Gap(20),

              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      context,
                      'Especialidades',
                      professor.specialties.length.toString(),
                      Icons.sports_tennis,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: ink.ink.withValues(alpha: 0.2),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      context,
                      'Experiencia',
                      '${professor.experienceYears} años',
                      Icons.calendar_today,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: ink.ink.withValues(alpha: 0.2),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms, delay: 500.ms),
            ],
          ),
        );
      },
      loading: () => FrostedPanel(
        padding: const EdgeInsets.all(20),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => FrostedPanel(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            'Error al cargar perfil: $error',
            style: TextStyle(color: FrostedInk.of(context).danger),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: FrostedInk.of(context).accent, size: 20),
        const Gap(4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: FrostedInk.of(context).ink,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: FrostedInk.of(context).ink),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../domain/models/onboarding_status_model.dart';
import '../providers/tenant_admin_provider.dart';

class OnboardingWizard extends ConsumerWidget {
  const OnboardingWizard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(onboardingStatusProvider);

    return statusAsync.when(
      data: (status) => _OnboardingContent(status: status),
      loading: () => FrostedSurface(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        child: const LoadingWidget(
          message: 'Cargando estado de configuración...',
        ),
      ),
      error: (error, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: FrostedSurface(
            padding: const EdgeInsets.all(24),
            child: AppErrorWidget.fromError(
              error,
              onRetry: () => ref.invalidate(onboardingStatusProvider),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingContent extends ConsumerWidget {
  final OnboardingStatusModel status;

  const _OnboardingContent({required this.status});

  Future<void> _openStep(
    BuildContext context,
    WidgetRef ref,
    String location,
  ) async {
    await context.push(location);
    if (!context.mounted) return;
    ref.invalidate(onboardingStatusProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps = _buildSteps();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status.isComplete)
            _buildCompletionPanel(context, ref)
          else ...[
            if (!status.hasRequiredSteps) ...[
              _buildRequiredWarning(context),
              const Gap(16),
            ],
            _buildProgressHeader(context, steps),
            const Gap(16),
            ...steps.map(
              (step) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildStepCard(context, ref, step),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<_StepDefinition> _buildSteps() {
    return [
      _StepDefinition(
        id: 'profile',
        title: 'Datos del club y logo',
        description: 'Nombre, logo y datos básicos del club.',
        icon: Icons.business_outlined,
        done: status.steps.profile,
        location: '/tenant-admin-home/config?section=profile',
      ),
      _StepDefinition(
        id: 'hours',
        title: 'Horarios',
        description: 'Días y horas de atención para reservas.',
        icon: Icons.access_time,
        done: status.steps.hours,
        location: '/tenant-admin-home/config?section=hours',
      ),
      _StepDefinition(
        id: 'courts',
        title: 'Canchas',
        description: 'Crea las canchas disponibles del club.',
        icon: Icons.sports_tennis,
        done: status.steps.courts,
        location: '/tenant-admin-home/courts',
      ),
      _StepDefinition(
        id: 'pricing',
        title: 'Precios',
        description: 'Tarifas de clases y alquiler de cancha.',
        icon: Icons.attach_money,
        done: status.steps.pricing,
        location: '/tenant-admin-home/config?section=pricing',
      ),
      _StepDefinition(
        id: 'professors',
        title: 'Profesores',
        description: 'Invita profesores al club.',
        icon: Icons.people_outline,
        done: status.steps.professors,
        location: '/tenant-admin-home/professors',
        optional: true,
      ),
    ];
  }

  Widget _buildRequiredWarning(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FrostedSurface(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: colorScheme.error),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Configuración incompleta',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Gap(4),
                Text(
                  'Faltan canchas u horarios. Los alumnos no podrán reservar '
                  'hasta que completes estos pasos.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressHeader(
    BuildContext context,
    List<_StepDefinition> steps,
  ) {
    final theme = Theme.of(context);
    final completed = steps.where((step) => step.done).length;

    return FrostedSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paso $completed de ${steps.length} completados',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Gap(8),
          LinearProgressIndicator(
            value: steps.isEmpty ? 0 : completed / steps.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard(
    BuildContext context,
    WidgetRef ref,
    _StepDefinition step,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final doneColor = colorScheme.primary;

    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final statusIcon = Icon(
      step.done ? Icons.check_circle : Icons.radio_button_unchecked,
      color: step.done ? doneColor : colorScheme.onSurfaceVariant,
      size: 28,
    );
    final title = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        Icon(step.icon, size: 18, color: colorScheme.onSurface),
        Text(
          step.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (step.optional)
          Text(
            'Opcional',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    final description = Text(
      step.done ? 'Completado' : step.description,
      style: theme.textTheme.bodySmall?.copyWith(
        color: step.done ? doneColor : colorScheme.onSurfaceVariant,
      ),
    );
    final button = OutlinedButton(
      key: ValueKey('onboarding-step-${step.id}-button'),
      onPressed: () => _openStep(context, ref, step.location),
      child: Text(step.done ? 'Revisar' : 'Configurar'),
    );

    return FrostedSurface(
      key: ValueKey('onboarding-step-${step.id}'),
      padding: const EdgeInsets.all(16),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                statusIcon,
                const Gap(8),
                Center(child: title),
                const Gap(4),
                Center(child: description),
                const Gap(12),
                button,
              ],
            )
          : Row(
              children: [
                statusIcon,
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const Gap(4), description],
                  ),
                ),
                const Gap(8),
                button,
              ],
            ),
    );
  }

  Widget _buildCompletionPanel(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FrostedSurface(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.celebration_outlined,
            size: 64,
            color: colorScheme.primary,
          ),
          const Gap(16),
          Text(
            '¡Tu club está listo!',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Gap(8),
          Text(
            'Completaste la configuración inicial del club y los alumnos ya '
            'pueden reservar.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const Gap(24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/tenant-admin-home'),
              icon: const Icon(Icons.dashboard_outlined),
              label: const Text('Ir al dashboard'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDefinition {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool done;
  final String location;
  final bool optional;

  const _StepDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.done,
    required this.location,
    this.optional = false,
  });
}

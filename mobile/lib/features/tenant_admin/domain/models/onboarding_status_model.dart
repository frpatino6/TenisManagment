import 'package:equatable/equatable.dart';

class OnboardingStepsModel extends Equatable {
  final bool profile;
  final bool hours;
  final bool courts;
  final bool pricing;
  final bool professors;

  const OnboardingStepsModel({
    required this.profile,
    required this.hours,
    required this.courts,
    required this.pricing,
    required this.professors,
  });

  factory OnboardingStepsModel.fromJson(Map<String, dynamic> json) {
    return OnboardingStepsModel(
      profile: json['profile'] as bool? ?? false,
      hours: json['hours'] as bool? ?? false,
      courts: json['courts'] as bool? ?? false,
      pricing: json['pricing'] as bool? ?? false,
      professors: json['professors'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'profile': profile,
      'hours': hours,
      'courts': courts,
      'pricing': pricing,
      'professors': professors,
    };
  }

  @override
  List<Object?> get props => [profile, hours, courts, pricing, professors];
}

class OnboardingStatusModel extends Equatable {
  final OnboardingStepsModel steps;
  final bool isComplete;
  final DateTime? completedAt;

  const OnboardingStatusModel({
    required this.steps,
    required this.isComplete,
    this.completedAt,
  });

  factory OnboardingStatusModel.fromJson(Map<String, dynamic> json) {
    final stepsJson = json['steps'] as Map<String, dynamic>? ?? const {};
    final completedAtRaw = json['completedAt']?.toString();
    return OnboardingStatusModel(
      steps: OnboardingStepsModel.fromJson(stepsJson),
      isComplete: json['isComplete'] as bool? ?? false,
      completedAt: completedAtRaw != null && completedAtRaw.isNotEmpty
          ? DateTime.tryParse(completedAtRaw)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'steps': steps.toJson(),
      'isComplete': isComplete,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  bool get hasRequiredSteps => steps.courts && steps.hours;

  @override
  List<Object?> get props => [steps, isComplete, completedAt];
}

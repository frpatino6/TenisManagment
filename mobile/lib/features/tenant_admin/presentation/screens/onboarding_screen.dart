import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../providers/tenant_admin_provider.dart';
import '../widgets/onboarding_wizard.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _hasCheckedInitialStatus = false;

  @override
  Widget build(BuildContext context) {
    ref.listen(onboardingStatusProvider, (previous, next) {
      final status = next.value;
      if (status == null) return;
      _redirectIfAlreadyComplete(status.isComplete);
    });

    final statusAsync = ref.watch(onboardingStatusProvider);
    final status = statusAsync.value;
    if (status != null) {
      _redirectIfAlreadyComplete(status.isComplete);
    }

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Configura tu club'),
      ),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      body: const OnboardingWizard(),
    );
  }

  void _redirectIfAlreadyComplete(bool isComplete) {
    if (_hasCheckedInitialStatus) return;
    _hasCheckedInitialStatus = true;
    if (!isComplete) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/tenant-admin-home');
      }
    });
  }
}

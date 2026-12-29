import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/exceptions/app_exception.dart';
import '../providers/auth_provider.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../../../../core/widgets/loading_screen.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _isSendingReset = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch authState to detect when user logs in
    final authState = ref.watch(authStateProvider);
    final isLoading = ref.watch(authLoadingProvider);
    final error = ref.watch(authErrorProvider);
    final tenantState = ref.watch(tenantNotifierProvider);

    // Check if user is authenticated
    final user = authState.when(
      data: (user) => user,
      loading: () => null,
      error: (_, _) => null,
    );
    final isAuthenticated = user != null;

    // Show loading screen if:
    // 1. Auth is loading (initial load)
    // 2. User is authenticated and tenant is loading (after login, waiting for tenant to load)
    // This prevents briefly showing the select-tenant screen during login
    if (authState.isLoading || (isAuthenticated && tenantState.isLoading)) {
      return const LoadingScreen(message: AppStrings.verifyingAuth);
    }

    return FrostedScaffold(
      palette: FrostedPalette.student,
      showAppBar: false,
      body: Center(
        child: SingleChildScrollView(
          child: SafeArea(
            minimum: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: FrostedSurface(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Builder(
                    builder: (context) => _buildEntrance(
                      context,
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(context),

                            const Gap(24),

                            _buildLoginForm(context),

                            const Gap(8),

                            if (error != null) ...[
                              _buildErrorWidget(context, error),
                              const Gap(8),
                            ],

                            _buildLoginButton(context, isLoading),

                            const Gap(12),

                            _buildDivider(context),

                            const Gap(12),

                            _buildGoogleButton(context, isLoading),

                            const Gap(8),

                            _buildLinks(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntrance(BuildContext context, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.02, end: 0, duration: 300.ms);
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.sports_tennis,
            size: 32,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),

        const Gap(16),

        Text(
          'Bienvenido',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),

        const Gap(4),

        Text(
          'Inicia sesión en tu cuenta',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(BuildContext context) {
    return AutofillGroup(
      child: Column(
        children: [
          CustomTextField(
            controller: _emailController,
            focusNode: _emailFocus,
            label: 'Email',
            hint: 'Tu email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email, AutofillHints.username],
            prefixIcon: Icons.email_outlined,
            validator: _validateEmail,
          ),

          const Gap(16),

          CustomTextField(
            controller: _passwordController,
            focusNode: _passwordFocus,
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 180),
            label: 'Contraseña',
            hint: 'Tu contraseña',
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) {
              if (!ref.read(authLoadingProvider)) _handleEmailLogin();
            },
            obscureText: _obscurePassword,
            prefixIcon: Icons.lock_outlined,
            suffixIcon: IconButton(
              tooltip: _obscurePassword
                  ? 'Mostrar contraseña'
                  : 'Ocultar contraseña',
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            validator: _validatePassword,
          ),

          const Gap(4),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _isSendingReset
                  ? null
                  : () => _handlePasswordReset(context),
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
        ],
      ),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu email';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Por favor ingresa un email válido';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu contraseña';
    }
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  Widget _buildLoginButton(BuildContext context, bool isLoading) {
    return CustomButton(
      text: 'Iniciar Sesión',
      onPressed: isLoading ? null : _handleEmailLogin,
      isLoading: isLoading,
      textColor: isLoading ? Theme.of(context).colorScheme.onSurface : null,
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'o',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton(BuildContext context, bool isLoading) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : _handleGoogleLogin,
      icon: SvgPicture.asset(
        'assets/google_g.svg',
        width: 20,
        height: 20,
        excludeFromSemantics: true,
      ),
      label: const Text('Continuar con Google'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  Widget _buildLinks(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '¿No tienes una cuenta? ',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        TextButton(
          onPressed: () => context.go('/register'),
          child: const Text('Regístrate'),
        ),
      ],
    );
  }

  Widget _buildErrorWidget(BuildContext context, String error) {
    final content = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
          const Gap(12),
          Expanded(
            child: Text(
              error,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => ref.read(authErrorProvider.notifier).clearError(),
            icon: Icon(
              Icons.close,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
    final banner = Semantics(container: true, liveRegion: true, child: content);
    if (MediaQuery.disableAnimationsOf(context)) return banner;
    return banner
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: -0.2, end: 0);
  }

  Future<void> _handleEmailLogin() async {
    if (!_formKey.currentState!.validate()) {
      final emailInvalid = _validateEmail(_emailController.text) != null;
      (emailInvalid ? _emailFocus : _passwordFocus).requestFocus();
      return;
    }

    try {
      await ref
          .read(authNotifierProvider.notifier)
          .signInWithEmail(
            _emailController.text.trim(),
            _passwordController.text,
          );

      TextInput.finishAutofillContext();
    } catch (_) {
      // Error handled by provider
    }
  }

  Future<void> _handlePasswordReset(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: const Text(
            'Escribe tu correo arriba para enviarte el enlace de recuperación',
          ),
          backgroundColor: colorScheme.error,
        ),
      );
      return;
    }

    setState(() => _isSendingReset = true);
    try {
      await ref
          .read(authNotifierProvider.notifier)
          .sendPasswordResetEmail(email);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Te enviamos un correo para restablecer tu contraseña. Revisa tu bandeja de entrada',
          ),
        ),
      );
    } on AppException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: colorScheme.error),
      );
    } finally {
      if (mounted) setState(() => _isSendingReset = false);
    }
  }

  Future<void> _handleGoogleLogin() async {
    try {
      await ref.read(authNotifierProvider.notifier).signInWithGoogle();

      if (mounted) {
        // Load tenant from backend after login
        // The router will automatically redirect based on auth state
        // No need to manually load tenant, the provider listener handles it
        // The router will automatically redirect based on auth state
        // No need for manual navigation - router redirect handles it
      }
    } catch (_) {
      // Error handled by provider
    }
  }
}

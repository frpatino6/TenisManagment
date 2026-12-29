import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/friendly_error_message.dart';
import '../../../../core/widgets/error_widget.dart';
import '../../../../core/widgets/loading_widget.dart';
import '../../domain/models/tenant_payment_settings_model.dart';
import '../providers/tenant_admin_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../booking/presentation/widgets/booking_frosted.dart';
import '../widgets/tenant_booking_card.dart';

class TenantPaymentSettingsScreen extends ConsumerStatefulWidget {
  const TenantPaymentSettingsScreen({super.key});

  @override
  ConsumerState<TenantPaymentSettingsScreen> createState() =>
      _TenantPaymentSettingsScreenState();
}

class _TenantPaymentSettingsScreenState
    extends ConsumerState<TenantPaymentSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pubKeyController = TextEditingController();
  final _integrityKeyController = TextEditingController();
  final _eventsKeyController = TextEditingController();
  bool _isTest = true;
  bool _enableOnlinePayments = false;
  bool _initialized = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _pubKeyController.dispose();
    _integrityKeyController.dispose();
    _eventsKeyController.dispose();
    super.dispose();
  }

  void _loadSettings(TenantPaymentSettingsModel settings) {
    final masked = settings.configured ? maskedPaymentKey : '';
    _pubKeyController.text = masked;
    _integrityKeyController.text = masked;
    _eventsKeyController.text = masked;
    _isTest = settings.isTest;
    _enableOnlinePayments =
        settings.enabled ||
        settings.status == TenantPaymentStatus.pendingConfiguration;
    _initialized = true;
  }

  bool get _canEnable {
    final settings = ref.read(tenantPaymentSettingsProvider).value;
    return canEnableOnlinePayments(
      configured: settings?.configured ?? false,
      pubKey: _pubKeyController.text,
      integrityKey: _integrityKeyController.text,
      eventsKey: _eventsKeyController.text,
    );
  }

  String? _validateKey(String? value, {required bool configured}) {
    final trimmed = value?.trim() ?? '';
    if (configured && isMaskedPaymentKey(trimmed)) return null;
    if (trimmed.isEmpty) return 'Ingresa la llave';
    if (trimmed.contains(' ') || trimmed.contains('\n')) {
      return 'La llave no puede tener espacios';
    }
    return null;
  }

  Future<void> _save() async {
    final settings = ref.read(tenantPaymentSettingsProvider).value;
    final configured = settings?.configured ?? false;
    if (!_formKey.currentState!.validate()) return;

    final canEnable = canEnableOnlinePayments(
      configured: configured,
      pubKey: _pubKeyController.text,
      integrityKey: _integrityKeyController.text,
      eventsKey: _eventsKeyController.text,
    );
    if (_enableOnlinePayments && !canEnable) {
      setState(() {
        _errorMessage =
            'Ingresa las tres llaves de Wompi para activar los cobros online.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final update = TenantPaymentSettingsUpdate(
        pubKey: _pubKeyController.text,
        integrityKey: _integrityKeyController.text,
        eventsKey: _eventsKeyController.text,
        isTest: _isTest,
        enableOnlinePayments: _enableOnlinePayments,
      );
      final saved = await ref
          .read(tenantPaymentSettingsActionsProvider.notifier)
          .save(update);
      if (!mounted) return;
      setState(() {
        _loadSettings(saved);
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Configuración de cobros guardada'),
          backgroundColor: tenantToneColor(context, Colors.green),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = FriendlyErrorMessage.from(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(tenantPaymentSettingsProvider);

    return FrostedScaffold(
      title: Text(
        'Cobros en Línea',
        style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600),
      ),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Builder(
        builder: (context) => settingsAsync.when(
          data: (settings) {
            if (!_initialized) {
              _loadSettings(settings);
            }
            return _buildForm(context, settings);
          },
          loading: () => const BookingStatePanel(
            child: LoadingWidget(
              message: 'Cargando configuración de cobros...',
            ),
          ),
          error: (error, stackTrace) => BookingStatePanel(
            child: AppErrorWidget.fromError(
              error,
              onRetry: () => ref.invalidate(tenantPaymentSettingsProvider),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, TenantPaymentSettingsModel settings) {
    final colorScheme = Theme.of(context).colorScheme;
    final canEnable = _canEnable;

    return Form(
      key: _formKey,
      onChanged: () => setState(() {}),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(context, settings),
            const Gap(16),
            _buildInfoCard(
              context,
              '¿Dónde encuentro las llaves?',
              'Ingresa a tu panel de Wompi, ve a Desarrolladores y copia las '
                  'llaves de la sección de pruebas o producción. '
                  'Las llaves guardadas se muestran ocultas y solo se '
                  'actualizan si escribes una nueva.',
            ),
            const Gap(20),
            _buildKeyField(
              controller: _pubKeyController,
              label: 'Llave pública (pubKey)',
              hint: 'pub_test_... o pub_prod_...',
              configured: settings.configured,
            ),
            const Gap(16),
            _buildKeyField(
              controller: _integrityKeyController,
              label: 'Llave de integridad (integrityKey)',
              hint: 'prv_test_... o prv_prod_...',
              configured: settings.configured,
            ),
            const Gap(16),
            _buildKeyField(
              controller: _eventsKeyController,
              label: 'Llave de eventos (eventsKey)',
              hint: 'prod_... o test_...',
              configured: settings.configured,
            ),
            const Gap(20),
            _buildSwitchCard(
              context,
              title: 'Modo de pruebas',
              subtitle: _isTest
                  ? 'Los pagos son simulados y no se cobra dinero real.'
                  : 'Los pagos son reales y se cobran a la tarjeta del alumno.',
              value: _isTest,
              onChanged: (value) => setState(() => _isTest = value),
            ),
            const Gap(12),
            _buildSwitchCard(
              context,
              title: 'Activar cobros online',
              subtitle: canEnable
                  ? 'Los alumnos podrán pagar con tarjeta desde la app.'
                  : 'Completa las tres llaves de Wompi para poder activarlo.',
              value: _enableOnlinePayments && canEnable,
              onChanged: canEnable
                  ? (value) => setState(() => _enableOnlinePayments = value)
                  : null,
            ),
            if (_errorMessage != null) ...[
              const Gap(16),
              FrostedSurface(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, color: colorScheme.error),
                    const Gap(10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Gap(24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_isSaving ? 'Guardando...' : 'Guardar cambios'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(
    BuildContext context,
    TenantPaymentSettingsModel settings,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final MaterialColor statusColor;
    final IconData statusIcon;
    switch (settings.status) {
      case TenantPaymentStatus.ready:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_outline;
        break;
      case TenantPaymentStatus.pendingConfiguration:
        statusColor = Colors.orange;
        statusIcon = Icons.warning_amber_rounded;
        break;
      case TenantPaymentStatus.disabled:
        statusColor = Colors.grey;
        statusIcon = Icons.payments_outlined;
        break;
    }

    return FrostedSurface(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              statusIcon,
              color: tenantToneColor(context, statusColor),
              size: 28,
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    settings.statusLabel,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const Gap(2),
                  Text(
                    settings.configured
                        ? (settings.isTest
                              ? 'Llaves guardadas en modo de pruebas'
                              : 'Llaves guardadas en modo de producción')
                        : 'Aún no hay llaves de Wompi guardadas',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return FrostedSurface(
      child: SwitchListTile(
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: onChanged == null
                ? colorScheme.onSurfaceVariant
                : colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildKeyField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool configured,
  }) {
    return TextFormField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      style: GoogleFonts.inter(fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: const Icon(Icons.key),
      ),
      validator: (value) => _validateKey(value, configured: configured),
    );
  }

  Widget _buildInfoCard(BuildContext context, String title, String message) {
    final colorScheme = Theme.of(context).colorScheme;

    return FrostedSurface(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.help_outline, color: colorScheme.primary, size: 20),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const Gap(4),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

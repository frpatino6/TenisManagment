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
        const SnackBar(
          content: Text('Configuración de cobros guardada'),
          backgroundColor: Colors.green,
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
    final colorScheme = Theme.of(context).colorScheme;
    final settingsAsync = ref.watch(tenantPaymentSettingsProvider);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Cobros en Línea',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
        ),
      ),
      body: settingsAsync.when(
        data: (settings) {
          if (!_initialized) {
            _loadSettings(settings);
          }
          return _buildForm(context, settings);
        },
        loading: () =>
            const LoadingWidget(message: 'Cargando configuración de cobros...'),
        error: (error, stackTrace) => AppErrorWidget.fromError(
          error,
          onRetry: () => ref.invalidate(tenantPaymentSettingsProvider),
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.error.withValues(alpha: 0.4),
                  ),
                ),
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
                          color: colorScheme.onErrorContainer,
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
    final Color statusColor;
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
        statusColor = colorScheme.onSurfaceVariant;
        statusIcon = Icons.payments_outlined;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 28),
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

    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      clipBehavior: Clip.antiAlias,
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
    final colorScheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      style: GoogleFonts.inter(fontSize: 15, color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(Icons.key, color: colorScheme.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
      ),
      validator: (value) => _validateKey(value, configured: configured),
    );
  }

  Widget _buildInfoCard(BuildContext context, String title, String message) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
      ),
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

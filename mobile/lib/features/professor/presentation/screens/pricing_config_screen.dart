import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../widgets/schedule_status_colors.dart';
import '../../domain/repositories/pricing_repository.dart';
import '../../infrastructure/repositories/pricing_repository_impl.dart';
import '../../domain/services/pricing_service.dart' show PricingResponse;

class PricingConfigScreen extends StatefulWidget {
  const PricingConfigScreen({super.key});

  @override
  State<PricingConfigScreen> createState() => _PricingConfigScreenState();
}

class _PricingConfigScreenState extends State<PricingConfigScreen> {
  final PricingRepository _pricingRepository = PricingRepositoryImpl();
  final _formKey = GlobalKey<FormState>();

  final _individualController = TextEditingController();
  final _groupController = TextEditingController();
  final _courtController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  PricingResponse? _pricingData;

  @override
  void initState() {
    super.initState();
    _loadPricing();
  }

  @override
  void dispose() {
    _individualController.dispose();
    _groupController.dispose();
    _courtController.dispose();
    super.dispose();
  }

  Future<void> _loadPricing() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final dataMap = await _pricingRepository.getMyPricing();
      final data = PricingResponse.fromJson(dataMap);

      setState(() {
        _pricingData = data;
        _individualController.text = data.pricing.individualClass
            .toStringAsFixed(0);
        _groupController.text = data.pricing.groupClass.toStringAsFixed(0);
        _courtController.text = data.pricing.courtRental.toStringAsFixed(0);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar precios: ${e.toString()}'),
            backgroundColor: ScheduleStatusColors.of(context).error,
          ),
        );
      }
    }
  }

  Future<void> _savePricing() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final dataMap = await _pricingRepository.updateMyPricing(
        individualClass: double.parse(_individualController.text),
        groupClass: double.parse(_groupController.text),
        courtRental: double.parse(_courtController.text),
      );
      final data = PricingResponse.fromJson(dataMap);

      setState(() {
        _pricingData = data;
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Precios actualizados exitosamente'),
            backgroundColor: ScheduleStatusColors.of(context).available,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: ScheduleStatusColors.of(context).error,
          ),
        );
      }
    }
  }

  Future<void> _resetPricing() async {
    final confirmed = await showDialog<bool>(
      context: _formKey.currentContext ?? context,
      builder: (context) => AlertDialog(
        title: Text(
          'Restablecer Precios',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        content: Text(
          '¿Deseas restablecer tus precios a los valores base del sistema?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Restablecer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final dataMap = await _pricingRepository.resetMyPricing();
      final data = PricingResponse.fromJson(dataMap);

      setState(() {
        _pricingData = data;
        _individualController.text = data.pricing.individualClass
            .toStringAsFixed(0);
        _groupController.text = data.pricing.groupClass.toStringAsFixed(0);
        _courtController.text = data.pricing.courtRental.toStringAsFixed(0);
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Precios restablecidos a valores base'),
            backgroundColor: ScheduleStatusColors.of(context).booked,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: ScheduleStatusColors.of(context).error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Configurar Precios'),
      ),
      actions: [
        if (_pricingData?.hasCustomPricing == true)
          IconButton(
            onPressed: _isSaving ? null : _resetPricing,
            icon: const Icon(Icons.restore),
            tooltip: 'Restablecer precios base',
          ),
      ],
      body: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;

          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_pricingData != null) ...[
                    GlassListPanel(
                      rows: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: colorScheme.primary,
                              ),
                              const Gap(12),
                              Expanded(
                                child: Text(
                                  _pricingData!.hasCustomPricing
                                      ? 'Estás usando precios personalizados. Puedes restablecerlos a los valores base usando el botón de arriba.'
                                      : 'Estás usando los precios base del sistema. Personalízalos según tu experiencia.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(16),
                  ],
                  _buildPriceSection(
                    context,
                    'Clase Individual',
                    _individualController,
                    _pricingData?.basePricing.individualClass.toStringAsFixed(
                          0,
                        ) ??
                        '50000',
                  ),
                  const Gap(16),
                  _buildPriceSection(
                    context,
                    'Clase Grupal',
                    _groupController,
                    _pricingData?.basePricing.groupClass.toStringAsFixed(0) ??
                        '35000',
                  ),
                  const Gap(16),
                  _buildPriceSection(
                    context,
                    'Alquiler de Cancha',
                    _courtController,
                    _pricingData?.basePricing.courtRental.toStringAsFixed(0) ??
                        '25000',
                  ),
                  const Gap(24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _savePricing,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        _isSaving ? 'Guardando...' : 'Guardar Precios',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriceSection(
    BuildContext context,
    String title,
    TextEditingController controller,
    String hint,
  ) {
    return FrostedGroupPanel(
      title: title,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final price = double.tryParse(value.text);

              return TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Precio por hora',
                  prefixText: '\$ ',
                  suffixText: 'COP',
                  hintText: hint,
                  helperText: price == null
                      ? null
                      : CurrencyUtils.format(price),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa un precio';
                  }
                  final price = double.tryParse(value);
                  if (price == null || price < 0) {
                    return 'Precio inválido';
                  }
                  return null;
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/exceptions/exceptions.dart';
import '../providers/tenant_admin_provider.dart';
import '../../../../core/widgets/frosted_scaffold.dart';

class TenantInviteProfessorScreen extends ConsumerStatefulWidget {
  const TenantInviteProfessorScreen({super.key});

  @override
  ConsumerState<TenantInviteProfessorScreen> createState() =>
      _TenantInviteProfessorScreenState();
}

class _TenantInviteProfessorScreenState
    extends ConsumerState<TenantInviteProfessorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _individualPriceController = TextEditingController();
  final _groupPriceController = TextEditingController();
  final _courtRentalController = TextEditingController();

  bool _isLoading = false;
  bool _showPricing = false;

  @override
  void dispose() {
    _emailController.dispose();
    _individualPriceController.dispose();
    _groupPriceController.dispose();
    _courtRentalController.dispose();
    super.dispose();
  }

  Future<void> _inviteProfessor() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(tenantAdminRepositoryProvider);

      Map<String, dynamic>? pricing;
      if (_showPricing) {
        pricing = {};
        if (_individualPriceController.text.isNotEmpty) {
          pricing['individualClass'] = double.parse(
            _individualPriceController.text,
          );
        }
        if (_groupPriceController.text.isNotEmpty) {
          pricing['groupClass'] = double.parse(_groupPriceController.text);
        }
        if (_courtRentalController.text.isNotEmpty) {
          pricing['courtRental'] = double.parse(_courtRentalController.text);
        }
        if (pricing.isEmpty) {
          pricing = null;
        }
      }

      await repository.inviteProfessor(
        email: _emailController.text.trim(),
        pricing: pricing,
      );

      // Refresh professors list
      ref.invalidate(tenantProfessorsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profesor invitado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } on ValidationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al invitar profesor: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FrostedScaffold(
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'Invitar Profesor',
          style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : _inviteProfessor,
          child: Text(
            'Invitar',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
          ),
        ),
      ],
      body: Builder(builder: _buildBody),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: colorScheme.primary),
                    const Gap(12),
                    Expanded(
                      child: Text(
                        'Si el profesor no está registrado, se creará automáticamente y deberá completar su registro para acceder al centro.',
                        style: GoogleFonts.inter(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Gap(24),
            _buildTextField(
              controller: _emailController,
              label: 'Email del Profesor',
              icon: Icons.email,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'El email es requerido';
                }
                if (!value.contains('@')) {
                  return 'Email inválido';
                }
                return null;
              },
            ),
            const Gap(24),
            Card(
              child: ExpansionTile(
                title: Text(
                  'Precios Personalizados (Opcional)',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  _showPricing
                      ? 'Los precios personalizados se aplicarán solo a este profesor'
                      : 'Si no se especifican, se usarán los precios base del centro',
                  style: GoogleFonts.inter(fontSize: 12),
                ),
                leading: Icon(Icons.attach_money, color: colorScheme.primary),
                onExpansionChanged: (expanded) {
                  setState(() {
                    _showPricing = expanded;
                  });
                },
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildPriceField(
                          controller: _individualPriceController,
                          label: 'Clase Individual',
                          icon: Icons.person,
                        ),
                        const Gap(16),
                        _buildPriceField(
                          controller: _groupPriceController,
                          label: 'Clase Grupal',
                          icon: Icons.people,
                        ),
                        const Gap(16),
                        _buildPriceField(
                          controller: _courtRentalController,
                          label: 'Alquiler de Cancha',
                          icon: Icons.sports_tennis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Gap(32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _inviteProfessor,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Enviar Invitación',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      style: GoogleFonts.inter(fontSize: 16),
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Widget _buildPriceField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: GoogleFonts.inter(fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        prefixText: '\$ ',
        suffixText: 'COP',
      ),
      validator: (value) {
        if (value != null && value.isNotEmpty) {
          final price = double.tryParse(value);
          if (price == null || price < 0) {
            return 'Precio inválido';
          }
        }
        return null;
      },
    );
  }
}

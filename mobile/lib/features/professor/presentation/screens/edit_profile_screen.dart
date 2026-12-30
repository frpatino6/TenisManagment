import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/tenant_suspended_banner.dart';
import '../providers/professor_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();

  List<String> _selectedSpecialties = [];
  bool _isLoading = false;

  final List<String> _availableSpecialties = [
    'Tenis Individual',
    'Tenis Grupal',
    'Tenis Infantil',
    'Tenis Juvenil',
    'Tenis Adultos',
    'Tenis Avanzado',
    'Tenis Competitivo',
    'Tenis Recreativo',
    'Preparación Física',
    'Técnica de Golpes',
    'Estrategia de Juego',
    'Mentalidad Competitiva',
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  void _loadCurrentProfile() {
    final professorInfo = ref.read(professorInfoProvider);
    professorInfo.whenData((professor) {
      _nameController.text = professor.name;
      _phoneController.text = professor.phone ?? '';
      _experienceController.text = professor.experienceYears.toString();
      _selectedSpecialties = List.from(professor.specialties);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSuspended = ref.watch(currentTenantSuspendedProvider);

    return FrostedScaffold(
      title: const Text('Editar Perfil'),
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading || isSuspended ? null : _saveProfile,
          child: const Text('Guardar'),
        ),
      ],
      body: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isSuspended) ...[
                          const TenantSuspendedBanner(),
                          const Gap(16),
                        ],
                        _buildSection('Información Personal', [
                          _buildTextField(
                            controller: _nameController,
                            label: 'Nombre completo',
                            icon: Icons.person,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'El nombre es requerido';
                              }
                              return null;
                            },
                          ),
                          const Gap(16),
                          _buildTextField(
                            controller: _phoneController,
                            label: 'Teléfono',
                            icon: Icons.phone,
                            keyboardType: TextInputType.phone,
                          ),
                          const Gap(16),
                          _buildTextField(
                            controller: _bioController,
                            label: 'Biografía (opcional)',
                            icon: Icons.description,
                            maxLines: 3,
                          ),
                        ]),

                        const Gap(24),

                        _buildSection('Información Profesional', [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                              const Gap(8),
                              Expanded(
                                child: Text(
                                  'Para configurar precios de servicios, ve a la sección "Precios" en el menú principal.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                          const Gap(16),
                          _buildTextField(
                            controller: _experienceController,
                            label: 'Años de experiencia',
                            icon: Icons.calendar_today,
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Los años de experiencia son requeridos';
                              }
                              final years = int.tryParse(value);
                              if (years == null || years < 0) {
                                return 'Ingresa un número válido';
                              }
                              return null;
                            },
                          ),
                        ]),

                        const Gap(24),

                        _buildSection('Especialidades', [
                          Text(
                            'Selecciona tus especialidades:',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const Gap(12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _availableSpecialties.map((specialty) {
                              final isSelected = _selectedSpecialties.contains(
                                specialty,
                              );
                              return FilterChip(
                                label: Text(specialty),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedSpecialties.add(specialty);
                                    } else {
                                      _selectedSpecialties.remove(specialty);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          if (_selectedSpecialties.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Selecciona al menos una especialidad',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: colorScheme.error),
                              ),
                            ),
                        ]),

                        const Gap(32),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading || isSuspended
                                ? null
                                : _saveProfile,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Guardar Cambios'),
                          ),
                        ),

                        const Gap(24),
                      ],
                    ),
                  ),
                );
        },
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return FrostedGroupPanel(
      title: title,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Future<void> _saveProfile() async {
    if (ref.read(currentTenantSuspendedProvider)) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedSpecialties.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos una especialidad'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await ref
          .read(professorNotifierProvider.notifier)
          .updateProfile(
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            specialties: _selectedSpecialties,
            hourlyRate: 0, // No se usa, se mantiene para compatibilidad
            experienceYears: int.parse(_experienceController.text.trim()),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar perfil: $e'),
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
}

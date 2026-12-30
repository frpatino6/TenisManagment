import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/tournament_model.dart';
import '../providers/group_stage_provider.dart';
import '../providers/tournaments_provider.dart';
import '../widgets/labeled_field.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/tournament_snack_bar.dart';

/// Pantalla para configurar la fase de grupos de un torneo.
///
/// Permite al organizador:
/// - Seleccionar número de grupos
/// - Seleccionar jugadores que avanzan por grupo
/// - Seleccionar método de seeding (RANKING/RANDOM)
/// - Generar grupos automáticamente
class GroupStageConfigScreen extends ConsumerStatefulWidget {
  final String tournamentId;
  final String categoryId;
  final int totalParticipants;

  const GroupStageConfigScreen({
    super.key,
    required this.tournamentId,
    required this.categoryId,
    required this.totalParticipants,
  });

  @override
  ConsumerState<GroupStageConfigScreen> createState() =>
      _GroupStageConfigScreenState();
}

class _GroupStageConfigScreenState
    extends ConsumerState<GroupStageConfigScreen> {
  int _numberOfGroups = 2;
  int _playersAdvancingPerGroup = 2;
  SeedingMethod _seedingMethod = SeedingMethod.ranking;
  bool _isGenerating = false;

  List<int> get _validGroupCounts {
    // Solo permitir divisiones que resulten en grupos balanceados
    final counts = <int>[];
    for (int i = 2; i <= 8; i++) {
      if (widget.totalParticipants % i == 0 ||
          widget.totalParticipants ~/ i >= 3) {
        counts.add(i);
      }
    }
    return counts;
  }

  int get _playersPerGroup => widget.totalParticipants ~/ _numberOfGroups;

  List<int> get _validAdvancingCounts {
    // Jugadores que avanzan no puede ser mayor que jugadores por grupo
    final maxAdvancing = _playersPerGroup - 1;
    return List.generate(maxAdvancing.clamp(1, 4), (index) => index + 1);
  }

  @override
  Widget build(BuildContext context) {
    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Configurar Fase de Grupos'),
      ),
      body: Builder(builder: _buildBody),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FrostedSurface(
            padding: const EdgeInsets.all(16),
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Información del Torneo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    'Total de participantes',
                    '${widget.totalParticipants}',
                  ),
                  _buildInfoRow('Jugadores por grupo', '$_playersPerGroup'),
                  _buildInfoRow(
                    'Total clasificados',
                    '${_numberOfGroups * _playersAdvancingPerGroup}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FrostedSurface(
            padding: const EdgeInsets.all(16),
            child: Builder(
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Configuración de Grupos',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Número de Grupos',
                    value: _numberOfGroups,
                    items: _validGroupCounts,
                    onChanged: (value) {
                      setState(() {
                        _numberOfGroups = value!;
                        if (_playersAdvancingPerGroup > _playersPerGroup - 1) {
                          _playersAdvancingPerGroup = (_playersPerGroup - 1)
                              .clamp(1, 4);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Jugadores que Avanzan por Grupo',
                    value: _playersAdvancingPerGroup,
                    items: _validAdvancingCounts,
                    onChanged: (value) {
                      setState(() {
                        _playersAdvancingPerGroup = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildSeedingMethodField(context),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const FrostedSurface(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.info_outline),
                SizedBox(height: 8),
                Text(
                  'Los grupos se generarán automáticamente. Podrás ajustar manualmente los participantes antes de bloquear.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isGenerating ? null : _generateGroups,
            icon: _isGenerating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(_isGenerating ? 'Generando...' : 'Generar Grupos'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required int value,
    required List<int> items,
    required ValueChanged<int?> onChanged,
  }) {
    return LabeledField(
      label: label,
      child: DropdownButtonFormField<int>(
        initialValue: value,
        isExpanded: true,
        itemHeight: null,
        items: items.map((item) {
          return DropdownMenuItem(value: item, child: Text('$item'));
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSeedingMethodField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Método de Seeding', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: RadioGroup<SeedingMethod>(
            groupValue: _seedingMethod,
            onChanged: (value) {
              setState(() {
                _seedingMethod = value!;
              });
            },
            child: const Column(
              children: [
                RadioListTile<SeedingMethod>(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Por Ranking (ELO)'),
                  subtitle: Text('Distribuye jugadores balanceando ELO'),
                  value: SeedingMethod.ranking,
                ),
                RadioListTile<SeedingMethod>(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Aleatorio'),
                  subtitle: Text('Distribuye jugadores aleatoriamente'),
                  value: SeedingMethod.random,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _generateGroups() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      final generator = ref.read(groupStageGeneratorProvider.notifier);
      await generator.generateGroups(
        tournamentId: widget.tournamentId,
        categoryId: widget.categoryId,
        numberOfGroups: _numberOfGroups,
        playersAdvancingPerGroup: _playersAdvancingPerGroup,
        seedingMethod: _seedingMethod,
      );

      if (!mounted) return;

      // Invalidar aquí en la UI donde sabemos que estamos montados
      ref.invalidate(tournamentDetailProvider(widget.tournamentId));

      // Navegar a pantalla de gestión
      context.pushReplacement(
        '/tournaments/${widget.tournamentId}/categories/${widget.categoryId}/groups',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        tournamentSnackBar(
          context,
          'Error al generar grupos: $e',
          isError: true,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }
}

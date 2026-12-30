import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/frosted_card_layout.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../domain/models/club_player.dart';
import '../providers/match_providers.dart';

class ReportMatchScreen extends ConsumerStatefulWidget {
  /// Rival del alumno, o primer jugador cuando registra el club.
  final ClubPlayer? opponent;
  final bool isStaff;

  const ReportMatchScreen({super.key, this.opponent, this.isStaff = false});

  @override
  ConsumerState<ReportMatchScreen> createState() => _ReportMatchScreenState();
}

class _ReportMatchScreenState extends ConsumerState<ReportMatchScreen> {
  bool _iWon = true;
  late String? _firstId = widget.opponent?.userId;
  String? _secondId;
  bool _isTournament = false;
  bool _isOffPeak = false;

  final _scoreController = TextEditingController();

  @override
  void dispose() {
    _scoreController.dispose();
    super.dispose();
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _submit() async {
    if (widget.isStaff &&
        (_firstId == null || _secondId == null || _firstId == _secondId)) {
      _showMessage('Elige dos jugadores distintos');
      return;
    }
    final score = _scoreController.text.trim();
    if (score.isEmpty) {
      _showMessage('Por favor ingresa el marcador (ej: 6-2, 6-4)');
      return;
    }

    final first = widget.isStaff ? _firstId! : 'CURRENT_USER';
    final second = widget.isStaff ? _secondId! : widget.opponent!.userId;
    final winnerId = _iWon ? first : second;
    final loserId = _iWon ? second : first;

    await ref
        .read(recordMatchActionProvider.notifier)
        .execute(
          winnerId: winnerId,
          loserId: loserId,
          score: score,
          isTournament: _isTournament,
          isOffPeak: _isOffPeak,
        );

    final state = ref.read(recordMatchActionProvider);
    if (!mounted) return;

    if (state.hasError) {
      _showMessage('Error: ${state.error}');
    } else {
      _showMessage(
        widget.isStaff
            ? 'Resultado registrado exitosamente'
            : 'Resultado enviado. Tu rival debe confirmarlo',
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordingState = ref.watch(recordMatchActionProvider);

    return FrostedScaffold(
      title: const Text('Reportar Resultado'),
      body: FrostedCardLayout(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isStaff)
              _PlayerSelectors(
                firstId: _firstId,
                secondId: _secondId,
                onFirst: (id) => setState(() => _firstId = id),
                onSecond: (id) => setState(() => _secondId = id),
              )
            else
              _OpponentCard(opponent: widget.opponent!),
            const SizedBox(height: 24),
            Text(
              '¿Quién ganó?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ChoiceCard(
                      label: widget.isStaff ? 'Jugador 1' : 'Yo gané',
                      selected: _iWon,
                      onTap: () => setState(() => _iWon = true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ChoiceCard(
                      label: widget.isStaff ? 'Jugador 2' : 'Perdí',
                      selected: !_iWon,
                      onTap: () => setState(() => _iWon = false),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Marcador (Sets/Games)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _scoreController,
              autofocus: false,
              decoration: const InputDecoration(
                hintText: 'Ej: 6-2, 6-4 o 6-7, 6-3, 10-8',
                hintMaxLines: 3,
              ),
            ),
            if (widget.isStaff) ...[
              const SizedBox(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('¿Fue en horario valle?'),
                subtitle: const Text('Otorga puntos extra en La Raza'),
                value: _isOffPeak,
                onChanged: (val) => setState(() => _isOffPeak = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('¿Es de Torneo?'),
                subtitle: const Text('Multiplica x2.5 los puntos'),
                value: _isTournament,
                onChanged: (val) => setState(() => _isTournament = val),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: recordingState.isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: recordingState.isLoading
                  ? const CircularProgressIndicator()
                  : const Text(
                      'Confirmar Resultado',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpponentCard extends StatelessWidget {
  final ClubPlayer opponent;

  const _OpponentCard({required this.opponent});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FrostedInk.of(context).well,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 24, child: Text(opponent.name[0])),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Oponente', style: textTheme.bodySmall),
                Text(
                  opponent.name,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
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

class _PlayerSelectors extends ConsumerWidget {
  final String? firstId;
  final String? secondId;
  final ValueChanged<String?> onFirst;
  final ValueChanged<String?> onSecond;

  const _PlayerSelectors({
    required this.firstId,
    required this.secondId,
    required this.onFirst,
    required this.onSecond,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(opponentsProvider)
        .when(
          data: (players) => Column(
            children: [
              _selector(context, players, 'Jugador 1', firstId, onFirst),
              const SizedBox(height: 12),
              _selector(context, players, 'Jugador 2', secondId, onSecond),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(
            'No se pudieron cargar los jugadores',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );
  }

  Widget _selector(
    BuildContext context,
    List<ClubPlayer> players,
    String label,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: players.any((p) => p.userId == value) ? value : null,
      isExpanded: true,
      itemHeight: null,
      dropdownColor: Theme.of(context).colorScheme.surface,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final player in players)
          DropdownMenuItem(value: player.userId, child: Text(player.name)),
      ],
      onChanged: onChanged,
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? colorScheme.primary : FrostedInk.of(context).well,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outline,
          ),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

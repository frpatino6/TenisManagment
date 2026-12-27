import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Reportar Resultado'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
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
            const Text(
              '¿Quién ganó?',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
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
            const SizedBox(height: 24),
            const Text(
              'Marcador (Sets/Games)',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _scoreController,
              autofocus: false,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Ej: 6-2, 6-4 o 6-7, 6-3, 10-8',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: const Color(0xFF1E1E1E),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (widget.isStaff) ...[
              const SizedBox(height: 24),
              SwitchListTile(
                title: const Text(
                  '¿Fue en horario valle?',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Otorga puntos extra en La Raza',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _isOffPeak,
                activeTrackColor: const Color(0xFFCCFF00),
                activeThumbColor: Colors.black, // thumb color
                onChanged: (val) => setState(() => _isOffPeak = val),
              ),
              SwitchListTile(
                title: const Text(
                  '¿Es de Torneo?',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Multiplica x2.5 los puntos',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                value: _isTournament,
                activeTrackColor: const Color(0xFFCCFF00),
                activeThumbColor: Colors.black, // thumb color
                onChanged: (val) => setState(() => _isTournament = val),
              ),
            ],
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: recordingState.isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFCCFF00),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: recordingState.isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text(
                      'Confirmar Resultado',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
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
                const Text(
                  'Oponente',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Text(
                  opponent.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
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
              _selector(players, 'Jugador 1', firstId, onFirst),
              const SizedBox(height: 12),
              _selector(players, 'Jugador 2', secondId, onSecond),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(
            'No se pudieron cargar los jugadores',
            style: const TextStyle(color: Colors.red),
          ),
        );
  }

  Widget _selector(
    List<ClubPlayer> players,
    String label,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: players.any((p) => p.userId == value) ? value : null,
      isExpanded: true,
      dropdownColor: const Color(0xFF1E1E1E),
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: const Color(0xFF1E1E1E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFCCFF00) : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFFCCFF00) : Colors.white10,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.black : Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import '../game/records.dart';
import 'cube_stage.dart';
import 'format.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({required this.game, required this.records, super.key});

  final GameController game;
  final RecordsStore records;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _stage = GlobalKey<CubeStageState>();
  late final AppLifecycleListener _lifecycle;
  late GamePhase _lastPhase = widget.game.phase;

  GameController get _game => widget.game;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _game.pause,
      onShow: _game.resume,
    );
    _game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    _game.removeListener(_onGameChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  void _onGameChanged() {
    final phase = _game.phase;
    if (phase == GamePhase.solved && _lastPhase != GamePhase.solved) {
      unawaited(_celebrate());
    }
    _lastPhase = phase;
  }

  Future<void> _celebrate() async {
    final time = _game.elapsed;
    final moves = _game.moveCount;
    final rank = await widget.records.add(
      SolveRecord(time: time, moves: moves, date: clock.now()),
    );
    if (!mounted) return;
    final again = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(rank == 0 ? 'Novo recorde!' : 'Cubo montado!'),
        content: Text(
          '${formatDuration(time)} em ${formatMoves(moves)}.'
          '${rank != null && rank > 0 ? '\n${rank + 1}º melhor tempo.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Fechar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Jogar de novo'),
          ),
        ],
      ),
    );
    if (again ?? false) _stage.currentState?.scramble();
  }

  Future<void> _scramble() async {
    if (_game.phase == GamePhase.running && _game.moveCount > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Embaralhar de novo?'),
          content: const Text('A partida atual será perdida.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Embaralhar'),
            ),
          ],
        ),
      );
      if (!(confirmed ?? false)) return;
    }
    _stage.currentState?.scramble();
  }

  Future<void> _showRecords() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => _RecordsSheet(records: widget.records.load()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 16),
          _Status(game: _game),
          Expanded(
            child: CubeStage(key: _stage, game: _game),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: ListenableBuilder(
              listenable: _game,
              builder: (context, _) => Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Desfazer',
                    iconSize: 28,
                    onPressed: _game.canUndo
                        ? () => _stage.currentState?.undo()
                        : null,
                    icon: const Icon(Icons.undo),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: _scramble,
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Embaralhar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    tooltip: 'Recordes',
                    iconSize: 28,
                    onPressed: _showRecords,
                    icon: const Icon(Icons.emoji_events_outlined),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Cronômetro e contagem de giros.
class _Status extends StatefulWidget {
  const _Status({required this.game});

  final GameController game;

  @override
  State<_Status> createState() => _StatusState();
}

class _StatusState extends State<_Status> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGameChanged);
    _refresh?.cancel();
    super.dispose();
  }

  void _onGameChanged() {
    if (widget.game.phase == GamePhase.running) {
      _refresh ??= Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => setState(() {}),
      );
    } else {
      _refresh?.cancel();
      _refresh = null;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          formatDuration(game.elapsed, tenths: game.phase == GamePhase.running),
          style: text.displayMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(switch (game.phase) {
          GamePhase.free => 'Embaralhe para começar',
          GamePhase.ready => 'O tempo começa no primeiro giro',
          GamePhase.running || GamePhase.solved => formatMoves(game.moveCount),
        }, style: text.bodyLarge),
      ],
    );
  }
}

class _RecordsSheet extends StatelessWidget {
  const _RecordsSheet({required this.records});

  final List<SolveRecord> records;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: records.isEmpty
        ? const Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 40),
            child: Text(
              'Nenhum recorde ainda. Embaralhe e monte o cubo para registrar '
              'o primeiro.',
              textAlign: TextAlign.center,
            ),
          )
        : ListView(
            shrinkWrap: true,
            children: [
              for (final (i, record) in records.indexed)
                ListTile(
                  leading: Text('${i + 1}º'),
                  title: Text(formatDuration(record.time)),
                  subtitle: Text(formatMoves(record.moves)),
                  trailing: Text(formatDate(record.date)),
                ),
            ],
          ),
  );
}

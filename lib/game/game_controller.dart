import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../core/cube.dart';
import '../core/scramble.dart';

enum GamePhase {
  /// Cubo livre: dá para girar, mas nada é cronometrado.
  free,

  /// Embaralhado, esperando o primeiro giro para o cronômetro começar.
  ready,
  running,
  solved,
}

/// Regras da partida. A tela 3D anima os giros e chama [commit] quando cada um
/// termina.
class GameController extends ChangeNotifier {
  GameController({Random? random}) : _random = random ?? Random();

  final Random _random;
  final Stopwatch _stopwatch = clock.stopwatch();
  final List<Move> _history = [];

  Cube _cube = Cube.solved();
  GamePhase _phase = GamePhase.free;

  Cube get cube => _cube;
  GamePhase get phase => _phase;
  int get moveCount => _history.length;
  Duration get elapsed => _stopwatch.elapsed;
  bool get canUndo => _history.isNotEmpty && _phase != GamePhase.solved;

  /// O giro que desfaz o último, para a tela animar antes de [undo].
  Move? get undoMove => canUndo ? _history.last.inverse : null;

  /// Começa uma partida nova. Devolve os giros que embaralham o cubo montado,
  /// para a tela animar.
  List<Move> scramble() {
    List<Move> moves;
    do {
      moves = generateScramble(_random);
      _cube = Cube.solved().applyAll(moves);
    } while (_cube.isSolved);
    _history.clear();
    _stopwatch
      ..stop()
      ..reset();
    _phase = GamePhase.ready;
    notifyListeners();
    return moves;
  }

  /// O cronômetro começa quando o dedo começa a girar, não quando solta.
  void beginTurn() {
    if (_phase != GamePhase.ready) return;
    _stopwatch.start();
    _phase = GamePhase.running;
    notifyListeners();
  }

  void commit(Move move) {
    beginTurn();
    _cube = _cube.apply(move);
    if (_phase == GamePhase.solved) {
      _phase = GamePhase.free;
      _history.clear();
    }
    _history.add(move);
    if (_phase == GamePhase.running && _cube.isSolved) {
      _stopwatch.stop();
      _phase = GamePhase.solved;
    }
    notifyListeners();
  }

  void undo() {
    final move = undoMove;
    if (move == null) return;
    _history.removeLast();
    _cube = _cube.apply(move);
    notifyListeners();
  }

  /// O tempo não corre com o app em segundo plano.
  void pause() => _stopwatch.stop();

  void resume() {
    if (_phase == GamePhase.running) _stopwatch.start();
  }
}

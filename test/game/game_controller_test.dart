import 'dart:math';

import 'package:cubo/core/cube.dart';
import 'package:cubo/game/game_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partida completa: o tempo vai do primeiro giro até montar', () {
    fakeAsync((async) {
      final game = GameController(random: Random(1));
      final scramble = game.scramble();
      expect(game.phase, GamePhase.ready);
      async.elapse(const Duration(seconds: 5));
      expect(game.elapsed, Duration.zero);

      for (final move in scramble.reversed) {
        expect(game.phase, isNot(GamePhase.solved));
        game.beginTurn();
        async.elapse(const Duration(seconds: 1));
        game.commit(move.inverse);
      }
      expect(game.phase, GamePhase.solved);
      expect(game.moveCount, scramble.length);
      async.elapse(const Duration(seconds: 9));
      expect(game.elapsed, Duration(seconds: scramble.length));
      expect(game.canUndo, isFalse);
    });
  });

  test('desfazer volta o giro e a contagem, mas não o embaralhamento', () {
    final game = GameController(random: Random(2))..scramble();
    expect(game.canUndo, isFalse);
    final move = Move(Axis3.y, 1, 1);
    game.commit(move);
    expect(game.moveCount, 1);
    expect(game.undoMove, move.inverse);
    game.undo();
    expect(game.moveCount, 0);
    expect(game.canUndo, isFalse);
  });

  test('o tempo para em segundo plano', () {
    fakeAsync((async) {
      final game = GameController(random: Random(3))
        ..scramble()
        ..beginTurn();
      async.elapse(const Duration(seconds: 2));
      game.pause();
      async.elapse(const Duration(minutes: 10));
      game.resume();
      async.elapse(const Duration(seconds: 1));
      expect(game.elapsed, const Duration(seconds: 3));
    });
  });

  test('sem embaralhar não há partida nem vitória', () {
    final game = GameController()
      ..commit(Move(Axis3.x, 1, 1))
      ..commit(Move(Axis3.x, 1, 3));
    expect(game.cube.isSolved, isTrue);
    expect(game.phase, GamePhase.free);
    expect(game.elapsed, Duration.zero);
  });
}

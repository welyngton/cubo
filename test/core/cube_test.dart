import 'dart:math';

import 'package:cubo/core/cube.dart';
import 'package:cubo/core/scramble.dart';
import 'package:flutter_test/flutter_test.dart';

// Notação usual em termos de Move. Horário visto de fora é negativo na regra da
// mão direita quando a face está no lado positivo do eixo.
final r = Move(Axis3.x, 1, -1);
final u = Move(Axis3.y, 1, -1);
final f = Move(Axis3.z, 1, -1);

int orderOf(List<Move> sequence) {
  var cube = Cube.solved();
  for (var n = 1; n <= 2000; n++) {
    cube = cube.applyAll(sequence);
    if (cube.isSolved) return n;
  }
  fail('não voltou ao cubo montado');
}

void main() {
  test('o cubo novo tem 26 peças e está montado', () {
    expect(Cube.solved().cubies, hasLength(26));
    expect(Cube.solved().isSolved, isTrue);
  });

  test('todo giro desmonta e o inverso remonta', () {
    for (final axis in Axis3.values) {
      for (var layer = -1; layer <= 1; layer++) {
        for (var turns = 1; turns <= 3; turns++) {
          final move = Move(axis, layer, turns);
          final turned = Cube.solved().apply(move);
          expect(turned.isSolved, isFalse, reason: '$move');
          expect(turned.apply(move.inverse).isSolved, isTrue, reason: '$move');
        }
      }
    }
  });

  test('R leva a cor da frente para cima', () {
    final cube = Cube.solved().apply(r);
    for (var z = -1; z <= 1; z++) {
      expect(cube.stickerAt(Vec3i(1, 1, z), Face.up), Face.front);
      expect(cube.stickerAt(Vec3i(0, 1, z), Face.up), Face.up);
    }
  });

  test('sequências conhecidas têm a ordem certa', () {
    expect(orderOf([r, u]), 105);
    expect(orderOf([r, u, r.inverse, u.inverse]), 6);
    expect(orderOf([f, f, r, r]), 6);
  });

  test('girar o cubo inteiro continua montado', () {
    final cube = Cube.solved().applyAll([
      for (var layer = -1; layer <= 1; layer++) Move(Axis3.x, layer, 1),
    ]);
    expect(cube.isSolved, isTrue);
    expect(cube.stickerAt(const Vec3i(0, 1, 0), Face.up), isNot(Face.up));
  });

  test('embaralhar não repete eixo e mantém nove adesivos por cor', () {
    for (var seed = 0; seed < 200; seed++) {
      final moves = generateScramble(Random(seed));
      expect(moves, hasLength(scrambleLength));
      for (var i = 1; i < moves.length; i++) {
        expect(moves[i].axis, isNot(moves[i - 1].axis));
      }
      final cube = Cube.solved().applyAll(moves);
      expect(cube.isSolved, isFalse);
      expect({for (final c in cube.cubies) c.position}, hasLength(26));
      expect(
        cube.applyAll(moves.reversed.map((m) => m.inverse)).isSolved,
        isTrue,
      );
    }
  });
}

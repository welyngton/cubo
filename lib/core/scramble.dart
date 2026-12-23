import 'dart:math';

import 'cube.dart';

/// Quantidade usual de giros para misturar bem um 3x3.
const scrambleLength = 25;

/// Sorteia giros de faces externas. O mesmo eixo nunca se repete em seguida,
/// então nenhum giro anula ou emenda o anterior.
List<Move> generateScramble(Random random, {int length = scrambleLength}) {
  final moves = <Move>[];
  while (moves.length < length) {
    final options = [
      for (final axis in Axis3.values)
        if (moves.isEmpty || moves.last.axis != axis) axis,
    ];
    moves.add(
      Move(
        options[random.nextInt(options.length)],
        random.nextBool() ? 1 : -1,
        1 + random.nextInt(3),
      ),
    );
  }
  return moves;
}

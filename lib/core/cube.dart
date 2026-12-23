/// Lógica do cubo 3x3, em Dart puro: não depende de Flutter nem do motor 3D.
///
/// Eixos: +X direita, +Y cima, +Z frente (na direção de quem olha).
library;

/// Vetor de inteiros. Posições das peças têm coordenadas em -1, 0 e 1.
class Vec3i {
  const Vec3i(this.x, this.y, this.z);

  final int x;
  final int y;
  final int z;

  int operator [](int axis) => switch (axis) {
    0 => x,
    1 => y,
    2 => z,
    _ => throw RangeError.index(axis, this, 'axis', null, 3),
  };

  Vec3i operator -() => Vec3i(-x, -y, -z);

  /// Um quarto de volta em torno de [axis], no sentido da regra da mão direita.
  Vec3i quarterTurn(Axis3 axis) => switch (axis) {
    Axis3.x => Vec3i(x, -z, y),
    Axis3.y => Vec3i(z, y, -x),
    Axis3.z => Vec3i(-y, x, z),
  };

  @override
  bool operator ==(Object other) =>
      other is Vec3i && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => '($x, $y, $z)';
}

enum Axis3 { x, y, z }

/// Faces do cubo. A cor de um adesivo é a face onde ele fica no cubo montado.
enum Face {
  right(Vec3i(1, 0, 0)),
  left(Vec3i(-1, 0, 0)),
  up(Vec3i(0, 1, 0)),
  down(Vec3i(0, -1, 0)),
  front(Vec3i(0, 0, 1)),
  back(Vec3i(0, 0, -1));

  const Face(this.normal);

  final Vec3i normal;

  static Face fromNormal(Vec3i normal) =>
      values.firstWhere((face) => face.normal == normal);
}

/// Giro de uma camada: [layer] é a coordenada dela em [axis] (-1, 0 ou 1) e
/// [quarterTurns] são quartos de volta pela regra da mão direita (1, 2 ou 3).
class Move {
  Move(this.axis, this.layer, int quarterTurns)
    : assert(layer >= -1 && layer <= 1),
      assert(quarterTurns % 4 != 0, 'um giro precisa mudar o cubo'),
      quarterTurns = quarterTurns % 4;

  final Axis3 axis;
  final int layer;
  final int quarterTurns;

  Move get inverse => Move(axis, layer, 4 - quarterTurns);

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.axis == axis &&
      other.layer == layer &&
      other.quarterTurns == quarterTurns;

  @override
  int get hashCode => Object.hash(axis, layer, quarterTurns);

  @override
  String toString() => 'Move(${axis.name}, $layer, $quarterTurns)';
}

/// Uma das 26 peças. [home] identifica a peça e nunca muda.
class Cubie {
  const Cubie.solved(this.home)
    : position = home,
      xAxis = const Vec3i(1, 0, 0),
      yAxis = const Vec3i(0, 1, 0),
      zAxis = const Vec3i(0, 0, 1);

  const Cubie._(this.home, this.position, this.xAxis, this.yAxis, this.zAxis);

  final Vec3i home;
  final Vec3i position;

  /// Para onde apontam agora os eixos da peça montada: as colunas da rotação.
  final Vec3i xAxis;
  final Vec3i yAxis;
  final Vec3i zAxis;

  Cubie _quarterTurn(Axis3 axis) => Cubie._(
    home,
    position.quarterTurn(axis),
    xAxis.quarterTurn(axis),
    yAxis.quarterTurn(axis),
    zAxis.quarterTurn(axis),
  );

  /// Direção atual de uma direção da peça montada.
  Vec3i orient(Vec3i v) => Vec3i(
    xAxis.x * v.x + yAxis.x * v.y + zAxis.x * v.z,
    xAxis.y * v.x + yAxis.y * v.y + zAxis.y * v.z,
    xAxis.z * v.x + yAxis.z * v.y + zAxis.z * v.z,
  );

  /// Faces que têm adesivo nesta peça.
  static Iterable<Face> stickersOf(Vec3i home) => Face.values.where(
    (face) => switch (face) {
      Face.right => home.x == 1,
      Face.left => home.x == -1,
      Face.up => home.y == 1,
      Face.down => home.y == -1,
      Face.front => home.z == 1,
      Face.back => home.z == -1,
    },
  );
}

/// Estado imutável do cubo.
class Cube {
  Cube.solved()
    : cubies = List.unmodifiable([
        for (var x = -1; x <= 1; x++)
          for (var y = -1; y <= 1; y++)
            for (var z = -1; z <= 1; z++)
              if (x != 0 || y != 0 || z != 0) Cubie.solved(Vec3i(x, y, z)),
      ]);

  Cube._(List<Cubie> cubies) : cubies = List.unmodifiable(cubies);

  /// Sempre na mesma ordem, a do cubo montado.
  final List<Cubie> cubies;

  Cube apply(Move move) => Cube._([
    for (final cubie in cubies)
      cubie.position[move.axis.index] == move.layer
          ? _turn(cubie, move)
          : cubie,
  ]);

  Cube applyAll(Iterable<Move> moves) =>
      moves.fold(this, (cube, move) => cube.apply(move));

  static Cubie _turn(Cubie cubie, Move move) {
    for (var i = 0; i < move.quarterTurns; i++) {
      cubie = cubie._quarterTurn(move.axis);
    }
    return cubie;
  }

  /// Cor visível na posição [position], olhando a face [side].
  Face stickerAt(Vec3i position, Face side) {
    final cubie = cubies.firstWhere((c) => c.position == position);
    return Cubie.stickersOf(cubie.home)
        .firstWhere((face) => cubie.orient(face.normal) == side.normal);
  }

  /// Montado quando cada lado tem uma cor só. Olhar as cores, e não a posição
  /// das peças, aceita o cubo montado em qualquer orientação (girar as camadas
  /// do meio muda os centros de lugar) e ignora o giro dos centros, que não se
  /// vê.
  bool get isSolved {
    final colorBySide = <Vec3i, Face>{};
    for (final cubie in cubies) {
      for (final sticker in Cubie.stickersOf(cubie.home)) {
        final side = cubie.orient(sticker.normal);
        if (colorBySide.putIfAbsent(side, () => sticker) != sticker) {
          return false;
        }
      }
    }
    return true;
  }
}

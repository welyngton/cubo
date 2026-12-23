import 'dart:math' as math;

import 'package:cubo/core/cube.dart';
import 'package:cubo/game/turn_gesture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

/// Vista de frente, 100 pixels por unidade, y da tela para baixo.
Vector2? project(Vector3 p) => Vector2(p.x * 100, -p.y * 100);

void main() {
  test('o raio acerta a face e a peça certas', () {
    final hit = hitCube(Vector3(1.2, 0.1, 10), Vector3(0, 0, -1))!;
    expect(hit.side, Face.front);
    expect(hit.layerOn(Axis3.x), 1);
    expect(hit.layerOn(Axis3.y), 0);
    expect(hitCube(Vector3(-10, 0, 0), Vector3(1, 0, 0))!.side, Face.left);
    expect(hitCube(Vector3(0, -10, 0), Vector3(0, 1, 0))!.side, Face.down);
    expect(hitCube(Vector3(2, 0, 10), Vector3(0, 0, -1)), isNull);
    expect(hitCube(Vector3(0, 0, 10), Vector3(0, 0, 1)), isNull);
  });

  test('a camada acompanha o dedo em todas as faces', () {
    for (final side in Face.values) {
      final n = side.normal;
      final normal = Vector3(n.x * 1.0, n.y * 1.0, n.z * 1.0);
      for (final along in Axis3.values.where((a) => n[a.index] == 0)) {
        // Projeção que olha esta face: a tangente vira o eixo x da tela.
        final other = Axis3.values.firstWhere(
          (a) => a != along && n[a.index] == 0,
        );
        final hit = CubeHit(normal * cubeHalfExtent, side);
        final drag = LayerDrag.resolve(
          hit,
          Vector2(20, 3),
          (p) => Vector2(p[along.index] * 100, p[other.index] * 100),
        )!;
        final angle = drag.angleFor(Vector2(20, 3));
        final axis = Vector3.zero()..[drag.axis.index] = 1;
        final moved = Quaternion.axisAngle(
          axis,
          angle,
        ).asRotationMatrix().transformed(hit.point);
        expect(moved[along.index], greaterThan(0), reason: '$side $along');
        expect(drag.layer, 0);
      }
    }
  });

  test('arrastar a coluna direita para cima é R', () {
    final hit = hitCube(Vector3(1, 0, 10), Vector3(0, 0, -1))!;
    final up = Vector2(2, -60);
    final drag = LayerDrag.resolve(hit, up, project)!;
    final turns = LayerDrag.snapQuarterTurns(drag.angleFor(up) * 3, 0);
    expect(Move(drag.axis, drag.layer, turns), Move(Axis3.x, 1, -1));
  });

  test('soltar completa o giro a partir de 30% e o gesto rápido sempre', () {
    const quarter = math.pi / 2;
    int snap(double turns, [double speed = 0]) =>
        LayerDrag.snapQuarterTurns(turns * quarter, speed);
    expect(snap(0), 0);
    expect(snap(0.2), 0);
    expect(snap(0.4), 1);
    expect(snap(-0.4), -1);
    expect(snap(-1.6), -2);
    expect(snap(0.1, 8), 1);
    expect(snap(-0.1, -8), -1);
    expect(snap(0.4, -8), 0);
  });
}

import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../core/cube.dart';

/// Metade da largura do cubo: três peças de lado 1, centradas na origem.
const cubeHalfExtent = 1.5;

/// Ponto da superfície do cubo tocado pelo dedo, nas coordenadas do cubo.
class CubeHit {
  const CubeHit(this.point, this.side);

  final Vector3 point;
  final Face side;

  int layerOn(Axis3 axis) =>
      (point[axis.index].clamp(-1.49, 1.49) + 1.5).floor() - 1;
}

/// Primeira face que o raio atravessa, ou null se ele passa fora do cubo.
CubeHit? hitCube(Vector3 origin, Vector3 direction) {
  var enter = double.negativeInfinity;
  var exit = double.infinity;
  Face? side;
  for (final axis in Axis3.values) {
    final i = axis.index;
    final o = origin[i];
    final d = direction[i];
    if (d.abs() < 1e-9) {
      if (o.abs() > cubeHalfExtent) return null;
      continue;
    }
    final near = (-cubeHalfExtent * d.sign - o) / d;
    final far = (cubeHalfExtent * d.sign - o) / d;
    if (near > enter) {
      enter = near;
      side = Face.values[i * 2 + (d > 0 ? 1 : 0)];
    }
    exit = math.min(exit, far);
  }
  if (side == null || enter > exit || enter < 0) return null;
  return CubeHit(origin + direction * enter, side);
}

/// Giro escolhido por um arrasto: qual camada e quanto cada pixel gira.
class LayerDrag {
  LayerDrag._(this.axis, this.layer, this._direction, this._radiansPerPixel);

  final Axis3 axis;
  final int layer;
  final Vector2 _direction;
  final double _radiansPerPixel;

  /// Ângulo da camada, em radianos, para o arrasto [delta] em pixels.
  double angleFor(Vector2 delta) => delta.dot(_direction) * _radiansPerPixel;

  /// Escolhe a camada pela direção em que o dedo saiu de [hit].
  ///
  /// [project] leva um ponto do cubo para a tela, em pixels.
  static LayerDrag? resolve(
    CubeHit hit,
    Vector2 delta,
    Vector2? Function(Vector3 point) project,
  ) {
    final start = project(hit.point);
    if (start == null) return null;
    final normal = _toVector(hit.side.normal);

    LayerDrag? best;
    var bestAlignment = 0.0;
    for (final tangentAxis in Axis3.values) {
      if (hit.side.normal[tangentAxis.index] != 0) continue;
      final tangent = Vector3.zero()..[tangentAxis.index] = 1;
      final end = project(hit.point + tangent * 0.5);
      if (end == null) continue;
      final pixelsPerUnit = (end - start) * 2.0;
      final length = pixelsPerUnit.length;
      if (length < 1e-3) continue;
      final direction = pixelsPerUnit / length;
      final alignment = delta.dot(direction).abs();
      if (alignment <= bestAlignment) continue;
      bestAlignment = alignment;

      // Girar em torno de normal x tangente empurra a face na direção da
      // tangente, então a camada acompanha o dedo.
      final spin = normal.cross(tangent);
      final axis = Axis3.values.firstWhere((a) => spin[a.index].abs() > 0.5);
      best = LayerDrag._(
        axis,
        hit.layerOn(axis),
        direction,
        spin[axis.index].sign / (length * cubeHalfExtent),
      );
    }
    return best;
  }

  /// Quartos de volta em que a camada para ao soltar o dedo. Um gesto rápido
  /// vai até o próximo quarto na direção dele, mesmo curto.
  static int snapQuarterTurns(double angle, double radiansPerSecond) {
    const flickSpeed = 3.0;
    // Fração do quarto de volta que já basta para completar o giro. Meio
    // caminho seria o neutro, mas exige um arrasto longo demais para o polegar.
    const threshold = 0.3;
    final turns = angle / (math.pi / 2);
    if (radiansPerSecond > flickSpeed) return turns.floor() + 1;
    if (radiansPerSecond < -flickSpeed) return turns.ceil() - 1;
    return (turns + (0.5 - threshold) * turns.sign).round();
  }
}

Vector3 _toVector(Vec3i v) =>
    Vector3(v.x.toDouble(), v.y.toDouble(), v.z.toDouble());

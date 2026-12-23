import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../core/cube.dart';

const stickerColors = {
  Face.right: Color(0xFFD5202C),
  Face.left: Color(0xFFFF7A00),
  Face.up: Color(0xFFF4F5F7),
  Face.down: Color(0xFFFFD400),
  Face.front: Color(0xFF00A651),
  Face.back: Color(0xFF1257D6),
};

const _plasticColor = Color(0xFF17181C);

/// A parte do jogo que conhece o flutter_scene: monta as peças e as posiciona
/// a partir de um [Cube]. Trocar o motor 3D é trocar este arquivo e a
/// [SceneView] em `cube_stage.dart`.
class CubeScene {
  /// Só pode ser criado depois de [Scene.initializeStaticResources].
  CubeScene() {
    // Todas as peças usam o mesmo material, com as cores nos vértices: são 26
    // chamadas de desenho em vez de 80, o que importa em aparelhos modestos.
    final material = PhysicallyBasedMaterial()
      ..metallicFactor = 0
      ..roughnessFactor = 0.35;
    for (final cubie in Cube.solved().cubies) {
      final node = Node(
        mesh: Mesh(MeshGeometry.fromMeshData(_cubieMesh(cubie.home)), material),
      );
      _nodes.add(node);
      _root.add(node);
    }
    scene
      ..add(_root)
      ..directionalLight = DirectionalLight(
        direction: vm.Vector3(-0.35, -0.6, -1),
        intensity: 1.6,
      );
  }

  final Scene scene = Scene();
  final Node _root = Node();
  final List<Node> _nodes = [];

  /// Posiciona tudo: o [cube], visto na [orientation] dada, com a camada
  /// [layer] de [axis] girada em [angle] radianos.
  void update(
    Cube cube, {
    required vm.Quaternion orientation,
    Axis3 axis = Axis3.x,
    int layer = 0,
    double angle = 0,
  }) {
    _root.rotation = orientation;
    final turn = switch (axis) {
      Axis3.x => vm.Matrix4.rotationX(angle),
      Axis3.y => vm.Matrix4.rotationY(angle),
      Axis3.z => vm.Matrix4.rotationZ(angle),
    };
    for (final (i, cubie) in cube.cubies.indexed) {
      final transform = vm.Matrix4.columns(
        _column(cubie.xAxis, 0),
        _column(cubie.yAxis, 0),
        _column(cubie.zAxis, 0),
        _column(cubie.position, 1),
      );
      _nodes[i].localTransform =
          angle != 0 && cubie.position[axis.index] == layer
          ? turn * transform as vm.Matrix4
          : transform;
    }
  }

  void dispose() => scene.dispose();

  static vm.Vector4 _column(Vec3i v, double w) =>
      vm.Vector4(v.x.toDouble(), v.y.toDouble(), v.z.toDouble(), w);

  static MeshData _cubieMesh(Vec3i home) => MeshData.merge([
    _coloredBox(vm.Vector3.all(0.99), 0.09, _plasticColor, vm.Vector3.zero()),
    for (final face in Cubie.stickersOf(home))
      _coloredBox(
        vm.Vector3(
          face.normal.x != 0 ? 0.04 : 0.84,
          face.normal.y != 0 ? 0.04 : 0.84,
          face.normal.z != 0 ? 0.04 : 0.84,
        ),
        0.019,
        stickerColors[face]!,
        vm.Vector3(
          face.normal.x.toDouble(),
          face.normal.y.toDouble(),
          face.normal.z.toDouble(),
        )..scale(0.495),
      ),
  ]);

  static MeshData _coloredBox(
    vm.Vector3 size,
    double radius,
    Color color,
    vm.Vector3 center,
  ) {
    final box = RoundedBoxGeometry(
      size,
      radius: radius,
      segments: 2,
    ).extractMeshData().transformed(vm.Matrix4.translation(center));
    final rgba = color.toLinearRgba();
    final colors = Float32List(box.vertexCount * 4);
    for (var i = 0; i < colors.length; i += 4) {
      rgba.copyIntoArray(colors, i);
    }
    return MeshData(
      positions: box.positions,
      vertexCount: box.vertexCount,
      normals: box.normals,
      colors: colors,
      indices: box.indices,
    );
  }
}

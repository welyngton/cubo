import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_scene/scene.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../core/cube.dart';
import '../game/game_controller.dart';
import '../game/turn_gesture.dart';
import 'cube_scene.dart';

/// O cubo na tela. Arrastar uma face gira a camada; arrastar fora do cubo gira
/// o ponto de vista.
class CubeStage extends StatefulWidget {
  const CubeStage({required this.game, super.key});

  final GameController game;

  @override
  State<CubeStage> createState() => CubeStageState();
}

/// Uma camada em movimento, com o dedo ou sozinha.
class _Turning {
  _Turning(this.axis, this.layer);

  final Axis3 axis;
  final int layer;
  double angle = 0;
}

class CubeStageState extends State<CubeStage>
    with SingleTickerProviderStateMixin {
  static const _cameraDistance = 9.5;
  static const _fov = 32 * vm.degrees2Radians;
  static const _turnTime = Duration(milliseconds: 180);
  static const _scrambleTurnTime = Duration(milliseconds: 60);

  /// Radianos de câmera por pixel arrastado.
  static const _orbitSpeed = 0.009;

  final SceneViewController _view = SceneViewController();
  late final Ticker _ticker = createTicker(_onTick);

  CubeScene? _cubeScene;
  Object? _error;
  Size _size = Size.zero;

  /// O que está desenhado: difere de `game.cube` só durante o embaralhamento.
  late Cube _shown = widget.game.cube;
  vm.Quaternion _orientation =
      vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), 0.5) *
      vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), -0.65);

  _Turning? _turning;
  double _from = 0;
  double _to = 0;
  Duration _duration = _turnTime;
  VoidCallback? _onTurnEnd;

  CubeHit? _hit;
  LayerDrag? _drag;
  Offset _dragStart = Offset.zero;
  List<Move> _scramble = const [];

  bool get isScrambling => _scramble.isNotEmpty;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await Scene.initializeStaticResources();
      if (!mounted) return;
      _cubeScene = CubeScene();
      _render();
      setState(() => _error = null);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'cubo'),
      );
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _cubeScene?.dispose();
    super.dispose();
  }

  /// Embaralha com uma animação curta. Toques no cubo esperam ela acabar.
  void scramble() {
    _cancelDrag();
    _finishTurn();
    _shown = Cube.solved();
    _scramble = widget.game.scramble();
    _playScramble(0);
  }

  void _playScramble(int index) {
    if (index == _scramble.length) {
      _scramble = const [];
      _shown = widget.game.cube;
      _render();
      return;
    }
    final move = _scramble[index];
    _animateMove(move, _scrambleTurnTime, () {
      _shown = _shown.apply(move);
      _playScramble(index + 1);
    });
  }

  void undo() {
    if (isScrambling) return;
    _cancelDrag();
    _finishTurn();
    final move = widget.game.undoMove;
    if (move == null) return;
    _animateMove(move, _turnTime, () {
      widget.game.undo();
      _shown = widget.game.cube;
    });
  }

  void _animateMove(Move move, Duration duration, VoidCallback onEnd) {
    _turning = _Turning(move.axis, move.layer);
    final turns = move.quarterTurns == 3 ? -1 : move.quarterTurns;
    _animateTo(turns * math.pi / 2, duration, onEnd);
  }

  void _animateTo(double angle, Duration duration, VoidCallback onEnd) {
    _from = _turning!.angle;
    _to = angle;
    _duration = duration;
    _onTurnEnd = onEnd;
    _ticker
      ..stop()
      ..start();
  }

  void _onTick(Duration elapsed) {
    final t = elapsed.inMicroseconds / _duration.inMicroseconds;
    if (t >= 1) {
      _finishTurn();
      return;
    }
    _turning!.angle = _from + (_to - _from) * Curves.easeOut.transform(t);
    _render();
  }

  /// Termina na hora o giro em andamento, para um toque novo nunca se perder.
  void _finishTurn() {
    _ticker.stop();
    final onEnd = _onTurnEnd;
    if (onEnd == null) return;
    _onTurnEnd = null;
    _turning = null;
    onEnd();
    _render();
  }

  void _render() {
    final turning = _turning;
    _cubeScene?.update(
      _shown,
      orientation: _orientation,
      axis: turning?.axis ?? Axis3.x,
      layer: turning?.layer ?? 0,
      angle: turning?.angle ?? 0,
    );
    _view.requestFrame();
  }

  // --- Câmera ---------------------------------------------------------------

  /// O campo de visão é o vertical; em tela estreita a câmera se afasta para o
  /// cubo caber na largura.
  PerspectiveCamera get _camera {
    final aspect = _size.isEmpty ? 1.0 : _size.width / _size.height;
    return PerspectiveCamera(
      fovRadiansY: _fov,
      position: vm.Vector3(0, 0, _cameraDistance / math.min(1, aspect)),
      target: vm.Vector3.zero(),
    );
  }

  vm.Vector2? _project(vm.Vector3 cubePoint) => _camera.worldToScreen(
    _orientation.asRotationMatrix().transformed(cubePoint),
    _size.toSize2D(),
  );

  CubeHit? _pick(Offset position) {
    final ray = _camera.screenPointToRay(
      position.toVector2(),
      _size.toSize2D(),
    );
    final toCube = _orientation.asRotationMatrix()..transpose();
    return hitCube(
      toCube.transformed(ray.origin),
      toCube.transformed(ray.direction),
    );
  }

  // --- Gestos ---------------------------------------------------------------

  void _onPanStart(DragStartDetails details) {
    if (isScrambling) return;
    _finishTurn();
    _dragStart = details.localPosition;
    _hit = _pick(details.localPosition);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (isScrambling) return;
    final hit = _hit;
    if (hit == null) {
      _orbit(details.delta);
      return;
    }
    final delta = (details.localPosition - _dragStart).toVector2();
    var drag = _drag;
    if (drag == null) {
      drag = _drag = LayerDrag.resolve(hit, delta, _project);
      if (drag == null) return;
      _turning = _Turning(drag.axis, drag.layer);
      widget.game.beginTurn();
    }
    _turning!.angle = drag.angleFor(delta);
    _render();
  }

  void _onPanEnd(DragEndDetails details) {
    final speed = details.velocity.pixelsPerSecond.toVector2();
    _release(_drag?.angleFor(speed) ?? 0);
  }

  void _cancelDrag() => _release(0);

  void _release(double speed) {
    final drag = _drag;
    _hit = null;
    _drag = null;
    if (drag == null) return;
    final turns = LayerDrag.snapQuarterTurns(_turning!.angle, speed);
    _animateTo(turns * math.pi / 2, _turnTime, () {
      if (turns % 4 == 0) return;
      widget.game.commit(Move(drag.axis, drag.layer, turns));
      _shown = widget.game.cube;
    });
  }

  void _orbit(Offset delta) {
    final turn =
        vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), delta.dx * _orbitSpeed) *
        vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), delta.dy * _orbitSpeed);
    _orientation = (turn * _orientation).normalized();
    _render();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return _RenderError(onRetry: _load);
    final cubeScene = _cubeScene;
    if (cubeScene == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return Semantics(
          label: 'Cubo mágico',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: _cancelDrag,
            child: SceneView(
              cubeScene.scene,
              camera: _camera,
              controller: _view,
              // Parado, o cubo não gasta CPU nem GPU.
              renderMode: SceneRenderMode.onDemand,
              warmUp: true,
              errorBuilder: (context, error, retry) =>
                  _RenderError(onRetry: retry),
            ),
          ),
        );
      },
    );
  }
}

class _RenderError extends StatelessWidget {
  const _RenderError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Não foi possível desenhar o cubo neste aparelho.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Tentar de novo')),
      ],
    ),
  );
}

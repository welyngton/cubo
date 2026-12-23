import 'dart:math';

import 'package:cubo/game/game_controller.dart';
import 'package:cubo/game/records.dart';
import 'package:cubo/ui/format.dart';
import 'package:cubo/ui/game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('formata o tempo', () {
    const time = Duration(minutes: 1, seconds: 5, milliseconds: 329);
    expect(formatDuration(time), '1:05.32');
    expect(formatDuration(time, tenths: true), '1:05.3');
    expect(formatDuration(const Duration(milliseconds: 40)), '0:00.04');
  });

  testWidgets('montar o cubo mostra o resultado e guarda o recorde', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final game = GameController(random: Random(1));
    final records = await RecordsStore.open();
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(game: game, records: records),
      ),
    );

    // Nos testes não há GPU: a tela avisa, e o resto continua funcionando.
    expect(tester.takeException(), isStateError);
    expect(find.textContaining('Não foi possível desenhar'), findsOneWidget);

    for (final move in game.scramble().reversed) {
      await tester.pump(const Duration(seconds: 1));
      game.commit(move.inverse);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Novo recorde!'), findsOneWidget);
    expect(records.load().single.moves, 25);

    await tester.tap(find.text('Fechar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Recordes'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1º'), findsOneWidget);
    expect(find.text('0:24.00'), findsWidgets);
  });
}

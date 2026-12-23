import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_controller.dart';
import 'game/records.dart';
import 'ui/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(CuboApp(records: await RecordsStore.open()));
}

class CuboApp extends StatefulWidget {
  const CuboApp({required this.records, super.key});

  final RecordsStore records;

  @override
  State<CuboApp> createState() => _CuboAppState();
}

class _CuboAppState extends State<CuboApp> {
  final _game = GameController();

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cubo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1257D6),
        brightness: Brightness.dark,
      ),
    ),
    home: GameScreen(game: _game, records: widget.records),
  );
}

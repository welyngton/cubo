import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SolveRecord {
  const SolveRecord({
    required this.time,
    required this.moves,
    required this.date,
  });

  factory SolveRecord.fromJson(Map<String, dynamic> json) => SolveRecord(
    time: Duration(milliseconds: json['ms'] as int),
    moves: json['moves'] as int,
    date: DateTime.fromMillisecondsSinceEpoch(json['date'] as int),
  );

  final Duration time;
  final int moves;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'ms': time.inMilliseconds,
    'moves': moves,
    'date': date.millisecondsSinceEpoch,
  };
}

/// Os melhores tempos, guardados só no aparelho.
class RecordsStore {
  RecordsStore(this._prefs);

  static const maxRecords = 10;
  static const _key = 'records_3x3';

  final SharedPreferencesWithCache _prefs;

  static Future<RecordsStore> open() async => RecordsStore(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {_key}),
    ),
  );

  /// Do mais rápido para o mais lento.
  List<SolveRecord> load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    try {
      return [
        for (final item in jsonDecode(raw) as List)
          SolveRecord.fromJson(item as Map<String, dynamic>),
      ];
    } on Object {
      // Dado corrompido não pode impedir o jogo de abrir.
      return [];
    }
  }

  /// Guarda [record] e devolve a posição dele (0 é o melhor), ou null se ficou
  /// fora da lista.
  Future<int?> add(SolveRecord record) async {
    final records = load();
    var rank = records.indexWhere((r) => record.time < r.time);
    if (rank == -1) rank = records.length;
    if (rank >= maxRecords) return null;
    records.insert(rank, record);
    await _prefs.setString(
      _key,
      jsonEncode([for (final r in records.take(maxRecords)) r.toJson()]),
    );
    return rank;
  }
}

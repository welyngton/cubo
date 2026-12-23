import 'package:cubo/game/records.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

SolveRecord record(int seconds) => SolveRecord(
  time: Duration(seconds: seconds),
  moves: 50,
  date: DateTime(2026),
);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('ordena por tempo, limita a lista e sobrevive a reabrir', () async {
    final store = await RecordsStore.open();
    expect(store.load(), isEmpty);
    expect(await store.add(record(30)), 0);
    expect(await store.add(record(20)), 0);
    expect(await store.add(record(25)), 1);
    for (var i = 0; i < 7; i++) {
      await store.add(record(100 + i));
    }
    expect(await store.add(record(999)), isNull);

    final reopened = (await RecordsStore.open()).load();
    expect(reopened, hasLength(RecordsStore.maxRecords));
    expect(reopened.take(3).map((r) => r.time.inSeconds), [20, 25, 30]);
  });

  test('dado corrompido vira lista vazia', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'records_3x3': '{x'});
    expect((await RecordsStore.open()).load(), isEmpty);
  });
}

/// `1:05.32`, ou `1:05.3` com [tenths].
String formatDuration(Duration d, {bool tenths = false}) {
  final minutes = d.inMinutes;
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
  final fraction = (d.inMilliseconds % 1000) ~/ (tenths ? 100 : 10);
  return '$minutes:$seconds.${fraction.toString().padLeft(tenths ? 1 : 2, '0')}';
}

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String formatMoves(int moves) => moves == 1 ? '1 giro' : '$moves giros';

import 'package:intl/intl.dart';

/// "in 20 min", "in 1 hr 15 min", "now".
String relativeStart(DateTime startsAt, DateTime now) {
  final minutes = startsAt.difference(now).inMinutes;
  if (minutes <= 0) return 'now';
  if (minutes < 60) return 'in $minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? 'in $hours hr' : 'in $hours hr $rest min';
}

/// "4:30 PM".
String clockTime(DateTime time) => DateFormat.jm().format(time);

/// "19:42" under an hour, "1:05:12" above it.
String countdownClock(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

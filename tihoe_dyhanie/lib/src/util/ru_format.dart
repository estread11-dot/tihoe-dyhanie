/// Склонение по числу: 1 минута, 2 минуты, 5 минут.
String plural(int n, String one, String few, String many) {
  final n10 = n.abs() % 10;
  final n100 = n.abs() % 100;
  if (n10 == 1 && n100 != 11) return one;
  if (n10 >= 2 && n10 <= 4 && (n100 < 12 || n100 > 14)) return few;
  return many;
}

String minutesText(int n) => '$n ${plural(n, 'минута', 'минуты', 'минут')}';

String cyclesText(int n) => '$n ${plural(n, 'цикл', 'цикла', 'циклов')}';

String secondsText(int n) => '$n ${plural(n, 'секунда', 'секунды', 'секунд')}';

/// «4:05» для обратного отсчёта.
String clockText(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r.toString().padLeft(2, '0')}';
}

/// «4 мин 5 с», «45 с».
String durationShort(Duration d) {
  final total = (d.inMilliseconds / 1000).round();
  final m = total ~/ 60;
  final s = total % 60;
  if (m == 0) return '$s с';
  if (s == 0) return '$m мин';
  return '$m мин $s с';
}

/// Для экранных дикторов: «4 минуты 5 секунд».
String durationSpoken(Duration d) {
  final total = (d.inMilliseconds / 1000).round();
  final m = total ~/ 60;
  final s = total % 60;
  if (m == 0) return secondsText(s);
  if (s == 0) return minutesText(m);
  return '${minutesText(m)} ${secondsText(s)}';
}

const _months = [
  'янв.',
  'февр.',
  'марта',
  'апр.',
  'мая',
  'июня',
  'июля',
  'авг.',
  'сент.',
  'окт.',
  'нояб.',
  'дек.',
];

/// «15 нояб., 14:05»
String dateTimeShort(DateTime t) {
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_months[t.month - 1]}, $hh:$mm';
}

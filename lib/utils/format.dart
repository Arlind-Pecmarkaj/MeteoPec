// Piccole funzioni per trasformare i numeri del meteo in testo.

/// Temperatura arrotondata con il simbolo dei gradi. I dati sono in °C,
/// con [fahrenheit] si converte: F = C × 9/5 + 32.
String formatTemp(double celsius, {required bool fahrenheit}) {
  final v = fahrenheit ? celsius * 9 / 5 + 32 : celsius;
  // round() di -0.4 darebbe "-0°"
  final r = v.round();
  return '${r == 0 ? 0 : r}°';
}

String twoDigits(int n) => n.toString().padLeft(2, '0');

/// "07:42"
String formatTime(DateTime t) => '${twoDigits(t.hour)}:${twoDigits(t.minute)}';

const _weekdays = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];

/// "Oggi" per il primo giorno della lista, poi l'abbreviazione italiana.
String formatDay(DateTime date, {bool today = false}) =>
    today ? 'Oggi' : _weekdays[date.weekday - 1];

const _months = [
  'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno', //
  'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
];

const _weekdaysLong = [
  'Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato', //
  'Domenica',
];

/// "9 dic"
String formatShortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1].substring(0, 3)}';

/// "Martedì 9 dicembre"
String formatLongDate(DateTime date) =>
    '${_weekdaysLong[date.weekday - 1]} ${date.day} '
    '${_months[date.month - 1]}';

/// "adesso", "5 min fa", "2 ore fa", "ieri"...
String formatAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'adesso';
  if (d.inMinutes < 60) return '${d.inMinutes} min fa';
  if (d.inHours < 24) {
    return d.inHours == 1 ? '1 ora fa' : '${d.inHours} ore fa';
  }
  return d.inDays == 1 ? 'ieri' : '${d.inDays} giorni fa';
}

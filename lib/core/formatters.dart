import 'package:intl/intl.dart';

final _dateTime = DateFormat('d MMM yyyy, h:mm a');
final _date = DateFormat('d MMM yyyy');
final _short = DateFormat('d MMM');

String fmtDateTime(DateTime? d) => d == null ? '' : _dateTime.format(d.toLocal());
String fmtDate(DateTime? d) => d == null ? '' : _date.format(d.toLocal());
String fmtShort(DateTime? d) => d == null ? '' : _short.format(d.toLocal());
String fmtPercent(double? v, {int digits = 0}) => v == null ? '-' : '${(v * 100).toStringAsFixed(digits)}%';

/// 'fungal_infection' -> 'Fungal infection'
String prettyCode(String code) {
  final s = code.replaceAll('_', ' ');
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// '2021-04-10' -> '5 years' / '8 months'
String ageFrom(DateTime? dob) {
  if (dob == null) return '';
  final now = DateTime.now();
  var months = (now.year - dob.year) * 12 + now.month - dob.month;
  if (now.day < dob.day) months--;
  if (months < 1) return 'under 1 month';
  if (months < 24) return '$months month${months == 1 ? '' : 's'}';
  return '${months ~/ 12} years';
}

// JSON helpers (MySQL sends booleans as 0/1 and numbers sometimes as strings)
bool asBool(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';
double? asDouble(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse(v.toString()));
int? asInt(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));
DateTime? asDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

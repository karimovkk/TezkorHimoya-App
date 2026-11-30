/// O'zbekiston telefon raqamlari.
///
/// Maydonda faqat 9 ta raqam kiritiladi (`+998` prefiksi alohida turadi),
/// backendga E.164 (`+998901234567`) yuboriladi, ekranda
/// `+998 90 123 45 67` ko'rinadi, boshqalarga `+998 90 *** ** 67`.
///
/// Web manbasi: `law/lib/phone.ts`.
library;

/// Abonent raqamlari (998 kodi olib tashlanadi, ko'pi bilan 9 ta).
String uzSubscriber(String input) {
  var s = input.replaceAll(RegExp(r'\s+'), '');
  while (s.startsWith('+998')) {
    s = s.substring(4);
  }
  var d = s.replaceAll(RegExp(r'\D'), '');
  while (d.length > 9 && d.startsWith('998')) {
    d = d.substring(3);
  }
  return d.length > 9 ? d.substring(0, 9) : d;
}

String _group(String d) {
  final b = StringBuffer();
  if (d.isNotEmpty) b.write(d.substring(0, d.length < 2 ? d.length : 2));
  if (d.length > 2) b.write(' ${d.substring(2, d.length < 5 ? d.length : 5)}');
  if (d.length > 5) b.write(' ${d.substring(5, d.length < 7 ? d.length : 7)}');
  if (d.length > 7) b.write(' ${d.substring(7, d.length < 9 ? d.length : 9)}');
  return b.toString();
}

/// `+998 90 123 45 67`.
String formatUzPhone(String input) {
  final d = uzSubscriber(input);
  return d.isEmpty ? '+998' : '+998 ${_group(d)}';
}

/// `90 123 45 67` (prefikssiz).
String formatUzSubscriber(String input) => _group(uzSubscriber(input));

/// Backend uchun E.164: `+998901234567`.
String normUzPhone(String input) => '+998${uzSubscriber(input)}';

/// 9 ta raqam kiritilganmi?
bool isValidUzPhone(String input) => uzSubscriber(input).length == 9;

/// Yashirilgan ko'rinish: `+998 90 *** ** 67`. O'zbek raqami bo'lmasa — `•••67`.
String maskUzPhone(String input) {
  final d = uzSubscriber(input);
  if (d.length == 9) return '+998 ${d.substring(0, 2)} *** ** ${d.substring(7)}';
  final all = input.replaceAll(RegExp(r'\D'), '');
  return all.length > 2 ? '•••${all.substring(all.length - 2)}' : '';
}

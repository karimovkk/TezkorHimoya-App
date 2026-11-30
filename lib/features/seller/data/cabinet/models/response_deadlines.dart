import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Javob muddatlari, daqiqada (1..1440). Standart: 30 / 15 / 5.
class ResponseDeadlines {
  const ResponseDeadlines({required this.manual, required this.auto, required this.sos});

  final int manual;
  final int auto;
  final int sos;

  static const min = 1;
  static const max = 1440;

  /// Ilovada tanlanadigan eng ko'p javob muddati — 30 daqiqa (2026-11-27, egasi: "limit vaqti 30 minut").
  static const contactMax = 30;

  factory ResponseDeadlines.fromJson(Object? raw) {
    final d = dict(raw);
    int read(String key, int fallback) {
      final v = intOf(d[key]);
      return v == 0 ? fallback : v;
    }

    return ResponseDeadlines(manual: read('manual', 30), auto: read('auto', 15), sos: read('sos', 5));
  }

  ResponseDeadlines copyWith({int? manual, int? auto, int? sos}) =>
      ResponseDeadlines(manual: manual ?? this.manual, auto: auto ?? this.auto, sos: sos ?? this.sos);

  Map<String, dynamic> toJson() => {'manual': manual, 'auto': auto, 'sos': sos};
}

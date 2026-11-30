import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kabinet statistikasi: `stats{workload, performance}`.
/// Yo'q kalit — 0 (web `SellerDashboard.tsx`, `SellerMetrics.tsx`).
class CabinetStats {
  const CabinetStats({required this.workload, required this.performance});

  const CabinetStats.empty() : workload = const {}, performance = const {};

  final Map<String, dynamic> workload;
  final Map<String, dynamic> performance;

  factory CabinetStats.fromJson(Object? raw) {
    final d = dict(raw);
    return CabinetStats(workload: dict(d['workload']), performance: dict(d['performance']));
  }

  /// Ish yuki hisoblagichi: `active_cases`, `courts_today`, `deadlines_today`,
  /// `unread_messages`, `documents_to_review`.
  int count(String key) => intOf(workload[key]);

  /// Ish yuki hisoblagichlari hammasi 0 (`performance` da backendning
  /// boshlang'ich qiymatlari bor — qaralmaydi).
  bool get countersZero => workload.values.every((v) => numOf(v) == 0);

  /// Javob foizi 0..100 (backend 0..1 yoki foiz beradi).
  int get responseRatePercent => _percent(numOf(performance['response_rate']));

  /// Qabul foizi; backend bermasa null.
  int? get acceptanceRatePercent =>
      performance['acceptance_rate'] == null ? null : _percent(numOf(performance['acceptance_rate']));

  num get avgResponseMinutes => numOf(performance['avg_response_minutes']);

  num get rating => numOf(performance['rating']);

  static int _percent(num v) => (v <= 1 ? v * 100 : v).round();
}

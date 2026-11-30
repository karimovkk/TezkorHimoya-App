import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kabinetdagi faol ish (`active_cases[]`, web `dash.ts` `normCabinetCase`) —
/// bosh sahifadagi "Mening ishlarim — yaqin muddatlar" uchun (yangi so'rovsiz,
/// 2026-11-20). Faqat `lawyer_works` ochiq rollarda ko'rsatiladi.
class CabinetCase {
  const CabinetCase({
    required this.id,
    required this.caseNumber,
    required this.title,
    required this.stage,
    required this.status,
    required this.nextAction,
    required this.deadlineAt,
    required this.deadlineDateOnly,
    required this.clientName,
  });

  final String id;

  /// `CASE-…` raqami ('' — yo'q).
  final String caseNumber;

  /// Sarlavha yoki ish turi (`title ?? case_type`).
  final String title;

  /// Bosqich — advokat yozgan erkin matn.
  final String stage;

  /// `new`, `active`, `investigation`, `court`, `appeal`, `completed`, `archived`.
  final String status;

  /// Keyingi qadam — erkin matn.
  final String nextAction;

  /// Muddat (UTC). Faqat sana kelsa ([deadlineDateOnly]) — o'sha kunning
  /// boshi (mahalliy vaqt).
  final DateTime? deadlineAt;

  /// Muddat soatsiz (`YYYY-MM-DD`): vaqt ko'rsatilmaydi, kun tugaguncha o'tmagan.
  final bool deadlineDateOnly;

  /// Mijoz ismi (backend bersa; '' — yo'q).
  final String clientName;

  /// Yopilgan ish holatlari (ro'yxatdagi "Yopilgan" bilan bir xil).
  static const closedStatuses = {'completed', 'archived'};

  static final _dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  factory CabinetCase.fromJson(Map<String, dynamic> d) {
    final client = dict(d['client']);
    final rawDeadline = str(d['deadline_at']).trim();
    return CabinetCase(
      id: str(d['id']),
      caseNumber: str(d['case_number']).trim(),
      title: str(d['title'] ?? d['case_type']).trim(),
      stage: str(d['stage']).trim(),
      status: str(d['status']).trim().toLowerCase(),
      nextAction: str(d['next_action']).trim(),
      deadlineAt: dateOf(d['deadline_at']),
      deadlineDateOnly: _dateOnly.hasMatch(rawDeadline),
      clientName: str(pick(d, const ['client_name']) ?? pick(client, const ['name', 'full_name'])).trim(),
    );
  }

  bool get closed => closedStatuses.contains(status);

  /// Muddat [now] da o'tganmi (yopilgan ish — hech qachon). Soatsiz muddat
  /// o'sha kun tugagach o'tgan hisoblanadi.
  bool overdueAt(DateTime now) {
    final d = deadlineAt;
    if (d == null || closed) return false;
    final end = deadlineDateOnly ? d.add(const Duration(days: 1)) : d;
    return !now.isBefore(end);
  }
}

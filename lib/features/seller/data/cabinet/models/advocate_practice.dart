import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_suspension.dart';

/// `GET /marketplace/me/advocate-practice` — guvohnoma holati va staj
/// (web `practiceOf`). Stajni faqat backend hisoblaydi.
class AdvocatePractice {
  const AdvocatePractice({
    required this.statusStartedAt,
    required this.verification,
    required this.verifiedAt,
    required this.activeDays,
    required this.activeYears,
    required this.suspendedDays,
    required this.suspensions,
    required this.certificateNumber,
    required this.issuingAuthority,
    required this.latestId,
    required this.latestStatus,
    required this.latestReason,
    required this.legalBasis,
    required this.suspensionExcluded,
  });

  /// `YYYY-MM-DD`.
  final String statusStartedAt;

  /// [PracticeStatus] qiymati.
  final String verification;
  final DateTime? verifiedAt;
  final num? activeDays;
  final num? activeYears;
  final num? suspendedDays;
  final List<PracticeSuspension> suspensions;
  final String certificateNumber;
  final String issuingAuthority;

  /// Oxirgi tekshiruv (qayta yuborishda `source_id`); '' — yo'q.
  final String latestId;
  final String latestStatus;
  final String latestReason;
  final String legalBasis;
  final bool suspensionExcluded;

  factory AdvocatePractice.fromJson(Map<String, dynamic> j) {
    final last = dict(j['latest_verification']);
    final basis = dict(j['legal_basis']);
    final latestId = str(last['id']).trim();
    return AdvocatePractice(
      statusStartedAt: dayOf(j['status_started_at']),
      verification: PracticeStatus.of(j['verification_status']),
      verifiedAt: dateOf(j['verified_at']),
      activeDays: numOrNull(j['active_experience_days']),
      activeYears: numOrNull(j['active_experience_years']),
      suspendedDays: numOrNull(j['suspended_days']),
      suspensions: listOf(j['suspensions'])
          .whereType<Map>()
          .map((m) => PracticeSuspension.fromJson(dict(m)))
          .whereType<PracticeSuspension>()
          .toList(),
      certificateNumber: str(j['certificate_number']).trim(),
      issuingAuthority: str(j['issuing_authority']).trim(),
      latestId: latestId,
      latestStatus: latestId.isEmpty ? '' : PracticeStatus.of(last['status']),
      latestReason: latestId.isEmpty ? '' : str(last['reason']).trim(),
      legalBasis: str(basis['text']).trim(),
      suspensionExcluded: basis['suspension_excluded'] == true,
    );
  }

  bool get pending => verification == PracticeStatus.pendingReview;
  bool get approved => verification == PracticeStatus.approved;

  /// Rad etilgan yoki tuzatish so'ralgan — qayta yuborish oxirgi tekshiruvni nomlaydi.
  String? get resubmitSourceId =>
      latestId.isNotEmpty &&
              (latestStatus == PracticeStatus.rejected || latestStatus == PracticeStatus.changesRequested)
          ? latestId
          : null;

  /// Kabinetdagi eslatma: guvohnoma yuborilmagan yoki qaytarilgan.
  bool get needsAction =>
      verification == PracticeStatus.notSubmitted ||
      verification == PracticeStatus.rejected ||
      verification == PracticeStatus.changesRequested;
}

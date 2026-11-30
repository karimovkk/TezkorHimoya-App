import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Hujjat so'rovlari ro'yxati filtri (web 4 ta tab).
enum DocTab {
  /// Navbatchi navbat (`GET /call-center/document-requests/open`).
  pool,

  /// Menga biriktirilgan (filtrsiz ro'yxat, `open_pool` lardan tashqari).
  assigned,

  /// Jarayonda (`?status=claimed`).
  progress,

  /// Yakunlangan (`?status=completed`).
  done,
}

/// Hujjat so'rovi qoidalari.
///
/// Web: `DocumentRequestsInbox.tsx`, `DocumentEditorWorkspace.tsx`.
abstract final class DocRules {
  /// [tab] uchun `status` parametri (null — filtrsiz).
  static String? statusOf(DocTab tab) => switch (tab) {
        DocTab.progress => 'claimed',
        DocTab.done => 'completed',
        _ => null,
      };

  /// Yozuv bosilganda ochiladimi: navbatdan oldingi yozuv — DOCX yuklash,
  /// navbat oqimida — muharrir (ruxsat bo'lsa yoki yakunlangan bo'lsa).
  static bool opens(LawyerDocRequest r) => !r.poolFlow || r.canOpenEditor || r.status == 'completed';

  /// Muharrir yopiq: ochib ham, olib ham bo'lmaydi (yakunlangan emas).
  static bool blocked(LawyerDocRequest r) => !r.canOpenEditor && !r.canClaim && r.status != 'completed';

  /// Holat belgisi: yangi, olingan, jarayonda, tayyor, yuborilgan.
  static String badge(LawyerDocRequest r, {bool delivered = false, bool touched = false}) {
    if (delivered || r.status == 'completed') return 'sent';
    if (r.requestStatus == 'file_ready') return 'ready';
    if (r.status == 'claimed') return touched ? 'progress' : 'taken';
    return 'new';
  }

  /// Faqat DOCX qabul qilinadi.
  static bool isDocx(String fileName) => RegExp(r'\.docx$', caseSensitive: false).hasMatch(fileName);

  /// Ish turlari (web `FLOWS`) — filtr variantlari.
  static const flows = ['template_lawyer_assisted', 'custom_from_scratch', 'review_existing_document'];

  /// "24 soatdan beri kutmoqda" (web `LATE_MS`): navbatdagi (olinmagan) so'rov
  /// 24 soatdan ko'p kutgan.
  static bool late(String status, DateTime? createdAt, {DateTime? now}) =>
      status == 'open_pool' &&
      createdAt != null &&
      (now ?? DateTime.now()).toUtc().difference(createdAt.toUtc()) > const Duration(hours: 24);

  /// Filtr va qidiruv (web `DocumentRequestsInbox` — `pass`): ish turi, hujjat
  /// turi (aynan), davr; qidiruv — nom, mijoz, xizmat, ehtiyoj, hujjat turi.
  static bool passes(
    DocFilterRow r, {
    String flow = '',
    String docType = '',
    WorkPeriod period = WorkPeriod.all,
    String query = '',
    DateTime? now,
  }) =>
      (flow.isEmpty || r.flow == flow) &&
      (docType.isEmpty || r.docType.trim() == docType) &&
      workInPeriod(r.createdAt, period, now: now) &&
      workMatches([r.title, r.clientName, r.serviceName, r.need, r.docType].join(' '), query);
}

/// Hujjat so'rovining filtrlanadigan maydonlari — navbatdagi ([DocPoolItem])
/// va o'z yozuvi ([LawyerDocRequest]) uchun bitta.
class DocFilterRow {
  const DocFilterRow({
    required this.title,
    required this.clientName,
    required this.serviceName,
    required this.need,
    required this.docType,
    required this.flow,
    required this.createdAt,
  });

  factory DocFilterRow.pool(DocPoolItem p) => DocFilterRow(
    title: p.title,
    clientName: p.clientName,
    serviceName: p.serviceName,
    need: p.need,
    docType: p.requestedDocumentType,
    flow: p.flow,
    createdAt: p.createdAt,
  );

  factory DocFilterRow.mine(LawyerDocRequest r) => DocFilterRow(
    title: r.title.isNotEmpty ? r.title : r.templateName,
    clientName: r.clientName,
    serviceName: r.serviceName,
    need: r.need,
    docType: r.requestedDocumentType,
    flow: r.flow,
    createdAt: r.createdAt,
  );

  final String title;
  final String clientName;
  final String serviceName;
  final String need;
  final String docType;
  final String flow;
  final DateTime? createdAt;
}

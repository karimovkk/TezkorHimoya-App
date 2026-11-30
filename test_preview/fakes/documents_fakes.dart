// Huquqiy hujjatlar uchun soxta ma'lumot (ko'rinish va simulyator sayohati).
// Faqat `documentsRepositoryProvider` almashtiriladi — tarmoqqa hech narsa
// ketmaydi. Sessiya va socket umumiy fakelarda.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_chat_info.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';

/// Shablon sahifasi: `Routes.documentTemplate(documentsPreviewTemplateId)`.
const documentsPreviewTemplateId = 'tpl-ijara';

/// Tayyor hujjat (fayl, "Ochish"/"Ulashish"): `Routes.documentRequest(...)`.
const documentsPreviewRequestId = 'req-ready';

/// Advokat ishni olgan so'rov (kutish kartasi va chat).
const documentsPreviewLawyerRequestId = 'req-lawyer';

/// Navbatchi advokat kutilayotgan so'rov.
const documentsPreviewWaitRequestId = 'req-wait';

/// Hujjat tayyorlanmoqda.
const documentsPreviewGeneratingRequestId = 'req-generating';

/// Yopilgan so'rov.
const documentsPreviewClosedRequestId = 'req-closed';

/// Hujjatlar bo'limining hamma ekranlari uchun soxta repozitoriy.
List<Override> documentsPreviewOverrides() => [
  documentsRepositoryProvider.overrideWithValue(PreviewDocumentsRepository()),
];

/// Soxta repozitoriy: JSON namunalar haqiqiy `fromJson` orqali o'qiladi.
///
/// [catalogPending] — katalog hech qachon yuklanmaydi (skelet ko'rinishi).
class PreviewDocumentsRepository implements DocumentsRepository {
  PreviewDocumentsRepository({this.catalogPending = false});

  final bool catalogPending;

  @override
  Future<List<DocTemplateCategory>> categories() async => DocTemplateCategory.listFromJson(_categories);

  @override
  Future<DocPage<DocTemplateCard>> catalog({
    required int offset,
    String? category,
    String? language,
    String? query,
  }) async {
    if (catalogPending) return Completer<DocPage<DocTemplateCard>>().future;
    final q = (query ?? '').trim().toLowerCase();
    final rows = _catalog.where((j) {
      if ((category ?? '').isNotEmpty && j['category'] != category) return false;
      if ((language ?? '').isNotEmpty && j['language'] != language) return false;
      return q.isEmpty || '${j['title']}'.toLowerCase().contains(q);
    }).toList();
    final items = rows.map(DocTemplateCard.fromJson).toList();
    final filtered = (category ?? '').isNotEmpty || (language ?? '').isNotEmpty || q.isNotEmpty;
    // Filtrsiz katalog — haqiqiy umumiy son (989), filtrlangani — topilganlar.
    return (items: items, total: filtered ? items.length : 989, hasMore: false);
  }

  @override
  Future<DocTemplate> template(String id) async => DocTemplate.fromJson(_template);

  @override
  Future<String> renderTemplate(String id) async => _renderText;

  @override
  Future<DownloadedFile> cleanTemplateFile(String id) async => const DownloadedFile(
    bytes: [80, 75, 3, 4],
    fileName: "Ishga tiklash — da'vo ariza.docx",
    contentType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  );

  @override
  Future<DocRequest> request(String id) async =>
      DocRequest.fromJson(_requests[id] ?? _requests[documentsPreviewRequestId]!);

  @override
  Future<DownloadedFile> file(String id) async => const DownloadedFile(
    bytes: [37, 80, 68, 70],
    fileName: "Ishga tiklash — da'vo ariza.pdf",
    contentType: 'application/pdf',
  );

  @override
  Future<DocChatInfo> chat(String id) async => DocChatInfo.fromJson({
    'available': true,
    'room': {'id': 'room-doc-2'},
  });

  @override
  Future<DocPage<DocFlowItem>> serviceFlow({String? mode, String? status, required int offset}) async {
    final rows = _flow.where((j) {
      final m = j['mode'] == 'self' ? 'manual' : j['mode'];
      return (mode ?? '').isEmpty || m == mode;
    }).toList();
    return (items: rows.map(DocFlowItem.fromJson).toList(), total: rows.length, hasMore: false);
  }
}

// ── Ma'lumot ─────────────────────────────────────────────────────────

const _categories = [
  {
    'key': 'legal-doc-civil',
    'title': 'Legal Doc Civil',
    'templates_count': 625,
    'languages': ['uz-cyrl', 'uz-latn'],
  },
  {
    'key': 'legal-doc-economic',
    'title': 'Legal Doc Economic',
    'templates_count': 335,
    'languages': ['uz-cyrl'],
  },
  {
    'key': 'legal-doc-administrative',
    'title': 'Legal Doc Administrative',
    'templates_count': 23,
    'languages': ['uz-cyrl'],
  },
  {
    'key': 'legal-doc-criminal',
    'title': 'Legal Doc Criminal',
    'templates_count': 6,
    'languages': ['uz-cyrl'],
  },
];

Map<String, dynamic> _card(
  String id,
  String title,
  String category, {
  String? description,
  String language = 'uz-cyrl',
}) => {
  'id': id,
  'title': title,
  'description': description ?? title,
  'category': category,
  'language': language,
  'has_source_file': true,
  'source_file_name': '$title.docx',
  'is_active': true,
};

final _catalog = [
  _card(
    documentsPreviewTemplateId,
    "Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza",
    'legal-doc-economic',
    description: "Xodim asossiz ishdan bo'shatilganda sudga beriladigan da'vo: xodim avvalgi lavozimiga tiklanadi.",
    language: 'uz-latn',
  ),
  _card('tpl-2', 'Ишга тиклаш тўғрисида даъво ариза', 'legal-doc-economic'),
  _card(
    'tpl-3',
    "Jinoyat bo'yicha ariza berish",
    'legal-doc-criminal',
    description: "Jinoiy yo'nalish bo'yicha advokat bilan ariza tayyorlash uchun shablon",
    language: 'uz-latn',
  ),
  _card(
    'tpl-4',
    'Меҳнат шартномасини бекор қилиш тўғрисидаги буйруқни ҳақиқий эмас деб топиш тўғрисида даъво ариза',
    'legal-doc-civil',
  ),
  _card(
    'tpl-5',
    "Maʼmuriy huquqbuzarlik natijasida yetkazilgan zararni undirish to‘g‘risida daʼvo ariza",
    'legal-doc-administrative',
    language: 'uz-latn',
  ),
  _card('tpl-6', "Reklamani tayyorlash to'g'risida shartnoma", 'legal-doc-civil', language: 'uz-latn'),
  _card('tpl-7', 'Суд мажлисини бошқа кунга қолдириш тўғрисида илтимоснома', 'legal-doc-civil'),
  _card('tpl-8', 'Шартномани бекор қилиш тўғрисида келишув', 'legal-doc-economic'),
];

const _fields = [
  {
    'name': 'court_name',
    'label': 'Sud nomi',
    'required': true,
    'type': 'text',
    'placeholder': "Toshkent shahar fuqarolik ishlari bo'yicha sudi",
    'step': 1,
    'order': 1,
  },
  {
    'name': 'plaintiff_name',
    'label': "Da'vogar F.I.Sh.",
    'required': true,
    'type': 'text',
    'placeholder': 'Karimov Aziz',
    'step': 1,
    'order': 2,
  },
  {'name': 'plaintiff_pin', 'label': "Da'vogar JShShIR", 'required': true, 'type': 'text', 'step': 1, 'order': 3},
  {
    'name': 'defendant_name',
    'label': 'Javobgar (ish beruvchi)',
    'required': true,
    'type': 'text',
    'step': 1,
    'order': 4,
  },
  {
    'name': 'order_date',
    'label': "Bo'shatish buyrug'i sanasi",
    'required': true,
    'type': 'date',
    'step': 2,
    'order': 5,
  },
  {
    'name': 'position',
    'label': 'Lavozimi',
    'required': true,
    'type': 'text',
    'placeholder': 'Bosh hisobchi',
    'step': 2,
    'order': 6,
  },
  {
    'name': 'facts',
    'label': 'Ish holatlari',
    'type': 'textarea',
    'hint': "Bo'shatish qachon va qanday bo'lganini qisqacha yozing.",
    'step': 2,
    'order': 7,
  },
];

const _templateTitle = "Noqonuniy ishdan bo'shatilgan xodimni ishga tiklash to'g'risida da'vo ariza";

final _template = {..._catalog.first, 'slug': 'ishga-tiklash-davo-ariza', 'visibility': 'client', 'fields': _fields};

const _renderText = '''{Sud nomi}ga

Da'vogar: {Da'vogar F.I.Sh.}, JShShIR: {Da'vogar JShShIR}
Javobgar: {Javobgar (ish beruvchi)}

DA'VO ARIZA
(ishga tiklash to'g'risida)

Da'vogar javobgar tashkilotda {Lavozimi} lavozimida ishlagan. {Bo'shatish buyrug'i sanasi}dagi buyruq bilan u ishdan bo'shatilgan.

Bo'shatish Mehnat kodeksi talablariga zid ravishda, kasaba uyushmasi bilan kelishilmasdan amalga oshirilgan. Da'vogar yuborgan ariza javobsiz qoldirilgan.

Yuqoridagilarga asosan,

SO'RAYMAN:
1. {Bo'shatish buyrug'i sanasi}dagi buyruq haqiqiy emas deb topilsin.
2. Da'vogar avvalgi lavozimiga tiklansin.

Ilova: mehnat daftarchasi nusxasi, buyruq nusxasi, ariza.

Da'vogar: _____________          Sana: _____________''';

final _requests = <String, Map<String, dynamic>>{
  documentsPreviewGeneratingRequestId: {
    'id': documentsPreviewGeneratingRequestId,
    'template_id': documentsPreviewTemplateId,
    'title': _templateTitle,
    'status': 'ready_to_generate',
    'work_id': 'LGD-20261113-7C2E41',
    'created_at': '2026-11-13T09:40:00Z',
  },
  documentsPreviewLawyerRequestId: {
    'id': documentsPreviewLawyerRequestId,
    'title': "Mehnat shartnomasini bekor qilish to'g'risida kelishuv",
    'status': 'claimed',
    'assigned_lawyer': {'name': 'Dilnoza Rahimova'},
    'lawyer_request_active': true,
    'work_id': 'LGD-20261110-B07F12',
    'created_at': '2026-11-10T14:05:00Z',
  },
  documentsPreviewWaitRequestId: {
    'id': documentsPreviewWaitRequestId,
    'title': "Ishga tiklash to'g'risida da'vo ariza",
    'status': 'open_pool',
    'lawyer_request_active': true,
    'work_id': 'LGD-20261111-D93A05',
    'created_at': '2026-11-11T08:30:00Z',
  },
  documentsPreviewClosedRequestId: {
    'id': documentsPreviewClosedRequestId,
    'title': "Aliment undirish to'g'risida da'vo ariza",
    'status': 'cancelled',
    'created_at': '2026-11-09T08:30:00Z',
  },
  documentsPreviewRequestId: {
    'id': documentsPreviewRequestId,
    'template_id': documentsPreviewTemplateId,
    'title': _templateTitle,
    'status': 'file_ready',
    'contract_file': {'file_name': "Ishga tiklash — da'vo ariza.pdf", 'mime_type': 'application/pdf'},
    'work_id': 'LGD-20261112-A41C09',
    'created_at': '2026-11-12T10:15:00Z',
  },
};

final _flow = <Map<String, dynamic>>[
  {
    'id': documentsPreviewRequestId,
    'mode': 'self',
    'title': '$_templateTitle.docx',
    'status': 'file_ready',
    'work_id': 'LGD-20261112-A41C09',
    'file': {'ready': true, 'format': 'pdf'},
    'created_at': '2026-11-12T10:15:00Z',
  },
  {
    'id': documentsPreviewLawyerRequestId,
    'mode': 'lawyer',
    'title': "Mehnat shartnomasini bekor qilish to'g'risida kelishuv",
    'status': 'claimed',
    'assigned_lawyer': {'id': 'u-l1', 'name': 'Dilnoza Rahimova'},
    'secure_chat_room_id': 'room-doc-2',
    'lawyer_request_active': true,
    'work_id': 'LGD-20261110-B07F12',
    'created_at': '2026-11-10T14:05:00Z',
  },
  {
    'id': documentsPreviewWaitRequestId,
    'mode': 'lawyer',
    'title': "Ishga tiklash to'g'risida da'vo ariza",
    'status': 'open_pool',
    'lawyer_request_active': true,
    'work_id': 'LGD-20261111-D93A05',
    'created_at': '2026-11-11T08:30:00Z',
  },
  {
    'id': documentsPreviewGeneratingRequestId,
    'mode': 'ai',
    'title': 'Турар жой ижара шартномаси',
    'status': 'ready_to_generate',
    'work_id': 'LGD-20261113-7C2E41',
    'created_at': '2026-11-13T09:40:00Z',
  },
  {
    'id': documentsPreviewClosedRequestId,
    'mode': 'lawyer',
    'title': "Aliment undirish to'g'risida da'vo ariza",
    'status': 'cancelled',
    'created_at': '2026-11-09T08:30:00Z',
  },
];

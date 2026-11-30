// Advokat ishlari (so'rovlar, takliflar, buyurtmalar, hujjat so'rovlari,
// Tezkor ishlar, ishlar) uchun soxta ma'lumot — ko'rinish va simulyator
// sayohati. Faqat shu tomonning repository provayderlari almashtiriladi:
// sessiya, socket, prefs, router va hisoblagichlar — chaqiruvchida
// (`base_fakes.dart`, `sellerBasePreviewOverrides()`). Tarmoqqa hech narsa
// ketmaydi; amallar xotirada bajariladi.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/paged.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/assigned_urgent_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/cases_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/case_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_claim_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_delivery_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_completion.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_start_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_status_entry.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_cancellation_review.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/service_runtime.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';

/// Yangi taklif: 18 daqiqa qolgan (marketplace).
const sellerWorkPreviewOfferId = 'off-lease';

/// Ish jarayonidagi buyurtma: nazorat ro'yxati, chat, natijani topshirish.
const sellerWorkPreviewOrderId = 'ord-progress';

/// Javob kutayotgan biriktirish (22 daqiqa qolgan).
const sellerWorkPreviewAwaitingOrderId = 'ord-awaiting';

/// Ishga tayyor, ishni boshlash kutilmoqda.
const sellerWorkPreviewPaidOrderId = 'ord-paid';

/// Yakunlangan va baholangan buyurtma (natija fayli bilan).
const sellerWorkPreviewDoneOrderId = 'ord-done';

/// Bekor qilish so'rovi ko'rib chiqilmoqda (operator bilan muhokama chati).
const sellerWorkPreviewReviewOrderId = 'ord-review';

/// Shikoyatdan keyin qayta ochilgan ish (2-marta, call-markaz izohi bilan).
const sellerWorkPreviewReworkOrderId = 'ord-rework';

/// Natija topshirilgan, mijozning baholash oynasi ochiq (12 daqiqa qolgan).
const sellerWorkPreviewDeliveredOrderId = 'ord-delivered';

/// Boshqa mutaxassisdan o'tkazilgan, javob kutayotgan biriktirish.
const sellerWorkPreviewReassignedOrderId = 'ord-reassigned';

/// Olingan hujjat so'rovi: muharrir, qoralama, uchrashuv.
const sellerWorkPreviewDocumentId = 'doc-claimed';

/// Uchrashuv ketayotgan Tezkor ish (kirish mumkin).
const sellerWorkPreviewUrgentId = 'urg-live';

/// Rejalashtirilgan Tezkor ish (uchrashuv hali boshlanmagan).
const sellerWorkPreviewScheduledUrgentId = 'urg-scheduled';

/// Sudda turgan ish (bog'langan buyurtma tarixi bilan).
const sellerWorkPreviewCaseId = 'case-court';

/// [loading] — ro'yxatlar va tafsilotlar hech qachon kelmaydi (skelet);
/// [empty] — hech qanday ish yo'q.
List<Override> sellerWorkPreviewOverrides({bool loading = false, bool empty = false}) {
  final now = DateTime.now().toUtc();
  return [
    offersRepositoryProvider.overrideWithValue(PreviewOffersRepository(now, loading: loading, empty: empty)),
    sellerOrdersRepositoryProvider.overrideWithValue(
      PreviewSellerOrdersRepository(now, loading: loading, empty: empty),
    ),
    assignedUrgentRepositoryProvider.overrideWithValue(
      PreviewAssignedUrgentRepository(now, loading: loading, empty: empty),
    ),
    sellerDocsRepositoryProvider.overrideWithValue(PreviewSellerDocsRepository(now, loading: loading, empty: empty)),
    casesRepositoryProvider.overrideWithValue(PreviewCasesRepository(now, loading: loading, empty: empty)),
  ];
}

String _iso(DateTime d) => d.toIso8601String();

/// Hech qachon tugamaydigan so'rov (skelet uchun).
Future<T> _never<T>() => Completer<T>().future;

// ── Takliflar ─────────────────────────────────────────────────────────

class PreviewOffersRepository implements OffersRepository {
  PreviewOffersRepository(this.now, {this.loading = false, this.empty = false});

  final DateTime now;
  final bool loading;
  final bool empty;

  List<Map<String, dynamic>> get _rows => [
    {
      'id': sellerWorkPreviewOfferId,
      'work_id': 'MP-20261114-0142',
      'status': 'sent_to_seller',
      'source': 'marketplace',
      'details': {
        'question': "Ijara shartnomasini tekshirib bering, muddatini 2 yilga uzaytirmoqchimiz",
        'region': 'Toshkent shahri',
      },
      'service': {'name': 'Shartnoma ekspertizasi', 'category': 'civil'},
      'acceptance_deadline_at': _iso(now.add(const Duration(minutes: 18, seconds: 40))),
      'created_at': _iso(now.subtract(const Duration(minutes: 11))),
    },
    {
      'id': 'off-labor',
      'work_id': 'MP-20261114-0139',
      'status': 'sent_to_seller',
      'source': 'marketplace',
      'details': {'question': "Ishdan bo'shatishdi, kompensatsiya undirish mumkinmi?", 'region': 'Samarqand viloyati'},
      'service': {'name': "Mehnat nizolari bo'yicha maslahat", 'category': 'labor'},
      'acceptance_deadline_at': _iso(now.add(const Duration(minutes: 4, seconds: 12))),
      'created_at': _iso(now.subtract(const Duration(minutes: 26))),
    },
    {
      'id': 'off-family',
      'work_id': 'MP-20261114-0127',
      'status': 'new',
      'details': {'question': "Ajrashishda umumiy mulkni taqsimlash bo'yicha maslahat", 'region': "Farg'ona viloyati"},
      'service': {'name': 'Oila huquqi bo\'yicha konsultatsiya', 'category': 'family'},
      'created_at': _iso(now.subtract(const Duration(hours: 2))),
    },
  ];

  @override
  Future<List<OpenOffer>> all() async => loading ? _never() : (empty ? [] : _rows.map(OpenOffer.fromJson).toList());

  @override
  Future<List<OpenOffer>> open() async => OffersRepository.byDeadline((await all()).where(OffersRepository.isOpen));

  @override
  Future<void> accept(String orderId) async {}

  @override
  Future<void> decline(String orderId, {required String reasonCode, String note = ''}) async {}
}

// ── Buyurtmalar ───────────────────────────────────────────────────────

class PreviewSellerOrdersRepository implements SellerOrdersRepository {
  PreviewSellerOrdersRepository(this.now, {this.loading = false, this.empty = false});

  final DateTime now;
  final bool loading;
  final bool empty;

  late final List<Map<String, dynamic>> _rows = empty ? [] : _orders(now);

  Map<String, dynamic>? _row(String id) {
    for (final r in _rows) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  @override
  Future<Page<SellerOrder>> page({int offset = 0, int limit = SellerOrdersRepository.pageSize}) async {
    if (loading) return _never();
    final items = offset > 0 ? <SellerOrder>[] : _rows.map(SellerOrder.fromJson).toList();
    return Page(items: items, total: items.length, offset: offset);
  }

  @override
  Future<Page<SellerOrder>> head(int count) => page();

  @override
  Future<List<SellerOrder>> assignments(Set<String> known) async => const [];

  @override
  Future<SellerOrder?> detail(String orderId) async {
    if (loading) return _never();
    final r = _row(orderId);
    return r == null ? null : SellerOrder.fromJson(r);
  }

  @override
  Future<OrderStartResult> start(SellerOrder o) async => OrderStartResult.fromJson(const {}, orderId: o.id);

  @override
  Future<OrderCompletion> complete(SellerOrder o, {required String text, required List<WorkFileRef> files}) async =>
      OrderCompletion.fromJson(const {'status': 'completed'});

  @override
  Future<void> cancel(SellerOrder o, String reason) async {}

  @override
  Future<OrderChecklist> checklist(SellerOrder o) async {
    if (loading) return _never();
    final items = switch (o.id) {
      sellerWorkPreviewOrderId => _checklistInProgress,
      sellerWorkPreviewDoneOrderId ||
      sellerWorkPreviewDeliveredOrderId ||
      sellerWorkPreviewReworkOrderId => _checklistDone,
      _ => const <Map<String, dynamic>>[],
    };
    return OrderChecklist.fromJson({'items': items}, orderId: o.id);
  }

  @override
  Future<OrderChecklist?> updateChecklistItem(
    String orderId,
    ChecklistItem item, {
    required ChecklistStatus status,
    required String comment,
    required List<WorkFileRef> files,
    List<WorkFileRef>? images,
  }) async => null;

  @override
  Future<WorkFileRef> uploadEvidence(SellerOrder o, ChecklistUpload? upload, WorkUpload file, String caption) async =>
      WorkFileRef(id: 'f-${file.name}', name: file.name, url: '');

  @override
  Future<WorkFileRef> uploadToChat(String roomId, WorkUpload file, String caption) async =>
      WorkFileRef(id: 'f-${file.name}', name: file.name, url: '');

  @override
  Future<SellerCancellationReview> requestCancellationReview(SellerOrder o, String reason) async =>
      SellerCancellationReview.fromJson({'status': 'pending', 'reason': reason});

  @override
  Future<DownloadedFile?> download(String url) async => null;

  @override
  Future<ServiceRuntime> runtime(String serviceId, String placement) async {
    if (loading) return _never();
    return ServiceRuntime.fromJson(_runtimes[serviceId] ?? const {}, placement: placement);
  }

  @override
  Future<String> roomDocumentRecordId(String roomId) async => roomId == 'room-901' ? sellerWorkPreviewDocumentId : '';

  @override
  Future<CallSession> startCall(SellerOrder o, {required bool video, required String title, String me = ''}) async =>
      CallSession.fromJson(
        {'id': 'call-${o.id}', 'room_id': o.roomId, 'call_type': video ? 'video' : 'audio'},
        title: title,
        isCaller: true,
      );

  @override
  Future<List<({String text, String why})>> clientQuestions(String orderId, String locale) async => const [
    (text: 'Qaror qachon qo\'lingizga tegdi?', why: 'Sana shikoyat muddatini aniqlash uchun kerak.'),
    (text: 'Qaysi hujjatlar bor?', why: 'Advokatga dalillar kerak.'),
  ];
}

/// Xizmat sozlamalari (`runtime-configuration`): muddat, hujjat shabloni va
/// qoidalar.
const _runtimes = <String, Map<String, dynamic>>{
  'srv-1': {
    'service_id': 'srv-1',
    'duration': {'value': 3, 'unit': 'day', 'calendar': 'business_days'},
    'template': {'mode': 'required', 'source': 'upload', 'file_type': 'docx'},
    'rules': [
      {
        'id': 'r-1',
        'title': 'Mijoz bilan faqat buyurtma chatida yozishing',
        'body':
            '<p>Telefon raqami, messenjer va boshqa aloqa vositalari almashilmaydi.</p>'
            '<ul><li>Hamma fayl chatga yuklanadi.</li><li>Uchrashuv — buyurtma qo\'ng\'irog\'ida.</li></ul>',
        'audience': 'executor',
        'accepted_at': '2026-11-02T09:15:00Z',
      },
      {
        'id': 'r-2',
        'title': 'Natija yozma xulosa bilan topshiriladi',
        'body': 'Xulosada topilgan xavflar va tavsiyalar alohida bandlarda yoziladi.',
        'audience': 'executor',
      },
      {'id': 'r-c', 'title': 'Mijoz uchun qoida', 'body': 'Mijoz qoidasi', 'audience': 'client'},
    ],
  },
  'srv-2': {
    'service_id': 'srv-2',
    'duration': {'value': 1, 'unit': 'day', 'calendar': 'calendar'},
    'template': {'mode': 'optional', 'source': 'catalog', 'document_template_id': 'tpl-7'},
    'rules': [
      {'id': 'r-3', 'title': 'Ishonchnoma notarial tasdiqqa tayyor holda topshiriladi', 'body': '', 'audience': ''},
    ],
  },
};

List<Map<String, dynamic>> _orders(DateTime now) => [
  {
    'id': sellerWorkPreviewAwaitingOrderId,
    'work_id': 'MP-20261114-0151',
    'status': 'assigned',
    'payment_status': 'paid',
    'service_title': "Mehnat nizosi bo'yicha da'vo arizasi",
    'client': {'id': 'c-11', 'name': 'Jasur Toshmatov'},
    'preferred_channel': 'video',
    'contact_speed_label': '1 soat ichida',
    'created_at': _iso(now.subtract(const Duration(minutes: 8))),
    'details': {
      'assignment_status': 'waiting_seller_response',
      'acceptance_deadline_at': _iso(now.add(const Duration(minutes: 22, seconds: 30))),
      'client_note':
          "Ishdan noqonuniy bo'shatildim, oxirgi ikki oylik ish haqim to'lanmagan. Sudga da'vo arizasi kerak.",
    },
  },
  {
    'id': 'ord-pending',
    'work_id': 'MP-20261114-0148',
    'status': 'pending_payment',
    'payment_status': 'pending',
    'service_title': 'Yuridik maslahat (30 daqiqa)',
    'client': {'id': 'c-12', 'name': 'Malika Yusupova'},
    'preferred_channel': 'audio',
    'created_at': _iso(now.subtract(const Duration(hours: 1))),
  },
  {
    'id': sellerWorkPreviewOrderId,
    'work_id': 'MP-20261111-0098',
    'status': 'in_progress',
    'payment_status': 'paid',
    'service_title': 'Shartnoma ekspertizasi va xavflarni baholash',
    'client': {'id': 'c-1', 'name': 'Karimova Dilnoza', 'phone': '+998901234567', 'phone_visible': true},
    'preferred_channel': 'chat',
    'contact_speed_label': '1 soat ichida',
    'secure_chat_room_id': 'room-901',
    'can_start_chat': true,
    'complete_url': '/marketplace/orders/$sellerWorkPreviewOrderId/complete-v2',
    'checklist_url': '/marketplace/orders/$sellerWorkPreviewOrderId/checklist',
    'service_id': 'srv-1',
    'package_title': 'Standart',
    'duration': {'value': 3, 'unit': 'day', 'calendar': 'business_days'},
    'created_at': _iso(now.subtract(const Duration(days: 3))),
    'started_at': _iso(now.subtract(const Duration(days: 2))),
    'expected_completed_at': _iso(now.add(const Duration(hours: 20))),
    'can_create_call': true,
    'allowed_call_types': ['audio', 'video'],
    'contact_deadline_at': _iso(now.subtract(const Duration(days: 1, hours: 23))),
    'contact_started_at': _iso(now.subtract(const Duration(days: 2, hours: 1))),
    'contact_started_channel': 'chat',
    'reassignment_history': [
      {
        'id': 'ra-0',
        'status': 'accepted',
        'previous_seller': {'name': 'Aliyev Sardor'},
        'new_seller': {'name': 'Dilnoza Rahimova'},
        'client_visible_reason': "Avvalgi mutaxassis kasal bo'lib qoldi",
        'reassigned_at': _iso(now.subtract(const Duration(days: 3, hours: 2))),
        'accepted_at': _iso(now.subtract(const Duration(days: 3, hours: 1))),
      },
    ],
    'details': {'client_note': "Shartnomada jarima bandlari bor, ularni alohida tekshiring."},
  },
  {
    'id': sellerWorkPreviewPaidOrderId,
    'work_id': 'MP-20261114-0131',
    'status': 'paid',
    'payment_status': 'paid',
    'service_title': 'Ishonchnoma tayyorlash',
    'client': {'id': 'c-13', 'name': 'Aziz Karimov', 'phone': '+998935551199', 'phone_visible': true},
    'preferred_channel': 'chat',
    'start_url': '/marketplace/orders/$sellerWorkPreviewPaidOrderId/start',
    'can_start': true,
    'service_id': 'srv-2',
    'secure_chat_room_id': 'room-905',
    'can_start_chat': true,
    'can_create_call': true,
    'allowed_call_types': ['audio'],
    'contact_speed_label': '1 soat ichida',
    'contact_deadline_at': _iso(now.add(const Duration(minutes: 42, seconds: 10))),
    'created_at': _iso(now.subtract(const Duration(hours: 5))),
  },
  {
    'id': 'ord-paused',
    'work_id': 'MP-20261110-0077',
    'status': 'waiting_payment',
    'payment_status': 'paid',
    'service_title': "Da'vo arizasi tayyorlash",
    'client': {'id': 'c-14', 'name': 'Otabek Jurayev'},
    'started_at': _iso(now.subtract(const Duration(days: 1))),
    'expected_completed_at': _iso(now.add(const Duration(days: 2))),
    'additional_payment_request': {'id': 'sup-1', 'status': 'pending'},
    'created_at': _iso(now.subtract(const Duration(days: 4))),
  },
  {
    'id': sellerWorkPreviewReviewOrderId,
    'work_id': 'MP-20261108-0061',
    'status': 'cancellation_review',
    'payment_status': 'paid',
    'service_title': "Mehnat nizosi bo'yicha sudda vakillik",
    'client': {'id': 'c-32', 'name': 'Feruza Nazarova'},
    'secure_chat_room_id': 'room-902',
    'can_start_chat': true,
    'started_at': _iso(now.subtract(const Duration(days: 4))),
    'expected_completed_at': _iso(now.add(const Duration(days: 3))),
    'deadline_remaining_seconds': 2 * 86400 + 3 * 3600,
    'cancellation_review': {
      'id': 'rev-1',
      'status': 'pending',
      'reason': "Mijoz kerakli hujjatlarni bermayapti, 3 marta so'radim.",
      'created_at': _iso(now.subtract(const Duration(hours: 20))),
      'cancellation_chat': {'room_id': 'room-c1', 'status': 'open'},
    },
    'created_at': _iso(now.subtract(const Duration(days: 6))),
  },
  {
    'id': sellerWorkPreviewDoneOrderId,
    'work_id': 'MP-20261102-0021',
    'status': 'completed',
    'payment_status': 'paid',
    'service_title': 'Nikoh shartnomasi ekspertizasi',
    'rating': 5,
    'client': {'id': 'c-15', 'name': 'Sardor Aliyev'},
    'secure_chat_room_id': 'room-377',
    'chat_read_only': true,
    'checklist_url': '/marketplace/orders/$sellerWorkPreviewDoneOrderId/checklist',
    'result_text':
        "Shartnoma to'liq tekshirildi. Mulkni taqsimlash bo'limidagi 2 ta noaniq band qayta yozildi, "
        "yozma xulosa va tavsiyalar ilova qilindi.",
    'result_files': [
      {'file_id': 'rf-1', 'file_name': 'xulosa_nikoh_shartnomasi.pdf', 'download_url': '/files/rf-1'},
      {'file_id': 'rf-2', 'file_name': 'tahrirlangan_shartnoma.docx', 'download_url': '/files/rf-2'},
    ],
    'created_at': _iso(now.subtract(const Duration(days: 12))),
    'started_at': _iso(now.subtract(const Duration(days: 11))),
    'completed_at': _iso(now.subtract(const Duration(days: 9))),
  },
  {
    'id': sellerWorkPreviewReworkOrderId,
    'work_id': 'MP-20261109-0072',
    'status': 'in_progress',
    'payment_status': 'paid',
    'service_title': "Ijara shartnomasi bo'yicha da'vo arizasi",
    'client': {'id': 'c-33', 'name': 'Bekzod Usmonov'},
    'secure_chat_room_id': 'room-903',
    'can_start_chat': true,
    'can_create_call': true,
    'complete_url': '/marketplace/orders/$sellerWorkPreviewReworkOrderId/complete-v2',
    'checklist_url': '/marketplace/orders/$sellerWorkPreviewReworkOrderId/checklist',
    'created_at': _iso(now.subtract(const Duration(days: 7))),
    'started_at': _iso(now.subtract(const Duration(days: 6))),
    'expected_completed_at': _iso(now.add(const Duration(days: 1))),
    'contact_started_at': _iso(now.subtract(const Duration(days: 6))),
    'contact_started_channel': 'audio',
    'complaint': {
      'status': 'resolved',
      'resolution': 'valid_rework',
      'rework_required': true,
      'rework_iteration': 2,
      'rework_deadline_at': _iso(now.add(const Duration(hours: 5, minutes: 20))),
      'resolution_note': "Arizada javobgarning manzili noto'g'ri ko'rsatilgan, ilova hujjatlar ro'yxati to'liq emas. Tuzatib, qayta topshiring.",
      'resolved_at': _iso(now.subtract(const Duration(hours: 2))),
    },
  },
  {
    'id': sellerWorkPreviewDeliveredOrderId,
    'work_id': 'MP-20261113-0115',
    'status': 'completed',
    'payment_status': 'paid',
    'service_title': 'Mehnat shartnomasini tekshirish',
    'client': {'id': 'c-34', 'name': 'Shahnoza Qodirova'},
    'secure_chat_room_id': 'room-904',
    'chat_read_only': true,
    'checklist_url': '/marketplace/orders/$sellerWorkPreviewDeliveredOrderId/checklist',
    'result_text': "Shartnoma tekshirildi: 3 ta band mehnat kodeksiga zid, tuzatilgan matn va xulosa ilova qilindi.",
    'rating_window': {'available': true, 'remaining_seconds': 760},
    'created_at': _iso(now.subtract(const Duration(days: 3))),
    'started_at': _iso(now.subtract(const Duration(days: 2))),
    'completed_at': _iso(now.subtract(const Duration(minutes: 2))),
  },
  {
    'id': sellerWorkPreviewReassignedOrderId,
    'work_id': 'MP-20261114-0158',
    'status': 'assigned',
    'payment_status': 'paid',
    'service_title': "Ajrashish bo'yicha maslahat",
    'client': {'id': 'c-35', 'name': 'Nodira Yusupova'},
    'waiting_replacement_acceptance': true,
    'reassignment_history': [
      {
        'id': 'ra-1',
        'status': 'waiting_seller_response',
        'previous_seller': {'name': 'Aliyev Sardor'},
        'operator': {'name': 'Komil Ergashev'},
        'client_visible_reason': "Avvalgi mutaxassis belgilangan vaqtda javob bermadi",
        'reassigned_at': _iso(now.subtract(const Duration(minutes: 6))),
        'acceptance_deadline_at': _iso(now.add(const Duration(minutes: 24))),
      },
    ],
    'created_at': _iso(now.subtract(const Duration(hours: 2))),
    'details': {
      'assignment_status': 'waiting_seller_response',
      'acceptance_deadline_at': _iso(now.add(const Duration(minutes: 24))),
      'client_note': "Ajrashish jarayoni va mol-mulkni bo'lish tartibi bo'yicha maslahat kerak.",
    },
  },
  {
    'id': 'ord-cancelled',
    'work_id': 'MP-20261028-0007',
    'status': 'cancelled',
    'payment_status': 'refunded',
    'service_title': "Meros bo'yicha maslahat",
    'client': {'id': 'c-16', 'name': 'Nilufar Rahimova'},
    'created_at': _iso(now.subtract(const Duration(days: 17))),
  },
];

const _checklistInProgress = <Map<String, dynamic>>[
  {'id': 'i1', 'title': "Shartnomani to'liq o'qib chiqish", 'required': true, 'status': 'done', 'sort_order': 1},
  {
    'id': 'i2',
    'title': 'Xavfli bandlarni belgilash',
    'client_title': 'Shartnoma xavflari tahlili',
    'description': "Jarima, muddat va bekor qilish shartlari",
    'required': true,
    'status': 'done',
    'comment': '5 ta xavfli band topildi',
    'show_comment_to_client': true,
    'show_files_to_client': false,
    'files': [
      {'id': 'ev-1', 'name': 'xavfli_bandlar.pdf', 'url': '/files/ev-1'},
    ],
    'sort_order': 2,
  },
  {'id': 'i3', 'title': 'Yozma xulosa tayyorlash', 'required': true, 'file_required': true, 'sort_order': 3},
  {
    'id': 'i4',
    'title': "Mijoz bilan qo'ng'iroq",
    'skip_allowed': true,
    'status': 'skipped_with_reason',
    'comment': "Mijoz yozma javobni afzal ko'rdi",
    'sort_order': 4,
  },
  {'id': 'i5', 'title': "Tavsiyalar ro'yxati", 'sort_order': 5},
];

const _checklistDone = <Map<String, dynamic>>[
  {'id': 'd1', 'title': "Shartnomani o'qib chiqish", 'required': true, 'status': 'done'},
  {'id': 'd2', 'title': 'Xulosa yozish', 'required': true, 'status': 'done'},
];

// ── Tezkor ishlar ─────────────────────────────────────────────────────

class PreviewAssignedUrgentRepository implements AssignedUrgentRepository {
  PreviewAssignedUrgentRepository(this.now, {this.loading = false, this.empty = false});

  final DateTime now;
  final bool loading;
  final bool empty;

  late final List<Map<String, dynamic>> _rows = empty ? [] : _urgent(now);

  @override
  Future<List<AssignedUrgent>> list() async => loading ? _never() : _rows.map(AssignedUrgent.fromJson).toList();

  @override
  Future<AssignedUrgent> detail(String id) async {
    if (loading) return _never();
    return AssignedUrgent.fromJson(_rows.firstWhere((r) => r['id'] == id, orElse: () => _rows.first));
  }

  @override
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
  }) async => CallSession.fromJson({'id': callId, 'room_id': roomId, 'call_type': callType}, title: title);

  @override
  Future<void> completeChat(String id, String summary) async {}

  @override
  Future<DownloadedFile?> download(String url) async => null;
}

List<Map<String, dynamic>> _urgent(DateTime now) => [
  {
    'id': sellerWorkPreviewUrgentId,
    'service_kind': 'express_video_consultation',
    'status': 'meeting_active',
    'client': {'id': 'c-21', 'name': 'Bobur Rasulov', 'phone': '+998935550011', 'phone_visible': true},
    'can_manage': false,
    'sla_breached': false,
    'payload': {
      'work_id': 'LGT-20261114-A41C',
      'channel': 'video',
      'call_channel': 'audio',
      'need': "Avtohalokatdan keyin sug'urta kompaniyasi to'lovni rad etdi. Nima qilishim kerak?",
      'directions': ['fuqarolik', 'mamuriy'],
      'region': 'Toshkent shahri',
      'secure_chat_room_id': 'room-u1',
      'meeting_call_id': 'call-u1',
      'scheduled_at': _iso(now.subtract(const Duration(minutes: 4))),
      'meeting_minutes': 30,
      'created_at': _iso(now.subtract(const Duration(minutes: 25))),
      'files': [
        {'name': 'yth_bayonnomasi.pdf', 'url': '/files/u-1'},
      ],
      'voice_messages': [
        {'name': 'Ovozli xabar', 'url': '/files/u-2', 'duration_seconds': 48},
      ],
      'status_history': [
        {'from': 'open_pool', 'to': 'claimed', 'changed_at': _iso(now.subtract(const Duration(minutes: 22)))},
        {'from': 'claimed', 'to': 'scheduled', 'changed_at': _iso(now.subtract(const Duration(minutes: 15)))},
        {'from': 'scheduled', 'to': 'meeting_active', 'changed_at': _iso(now.subtract(const Duration(minutes: 4)))},
      ],
    },
    'operator': {'id': 'op-1', 'name': 'Komil Ergashev'},
  },
  {
    'id': sellerWorkPreviewScheduledUrgentId,
    'service_kind': 'video_consultation',
    'status': 'scheduled',
    'client': {'id': 'c-22', 'name': 'Nodira Saidova'},
    'can_manage': false,
    'payload': {
      'work_id': 'LGT-20261114-7F20',
      'channel': 'video',
      'need': "Bolaning aliment miqdorini qayta ko'rib chiqish mumkinmi?",
      'directions': ['oila'],
      'region': 'Buxoro viloyati',
      'secure_chat_room_id': 'room-u2',
      'scheduled_at': _iso(now.add(const Duration(hours: 2))),
      'meeting_minutes': 30,
      'created_at': _iso(now.subtract(const Duration(hours: 1))),
      'status_history': [
        {'from': 'open_pool', 'to': 'claimed', 'changed_at': _iso(now.subtract(const Duration(minutes: 50)))},
        {'from': 'claimed', 'to': 'scheduled', 'changed_at': _iso(now.subtract(const Duration(minutes: 40)))},
      ],
    },
  },
  {
    'id': 'urg-chat',
    'service_kind': 'chat_consultation',
    'status': 'in_progress',
    'client': {'id': 'c-23', 'name': 'Akmal Yo\'ldoshev'},
    'can_manage': false,
    'payload': {
      'work_id': 'LGT-20261113-9C02',
      'channel': 'chat',
      'need': "Ijara to'lovini kechiktirgan ijarachini qanday chiqarish mumkin?",
      'directions': ['fuqarolik'],
      'secure_chat_room_id': 'room-u3',
      'created_at': _iso(now.subtract(const Duration(hours: 3))),
    },
  },
  {
    'id': 'urg-done',
    'service_kind': 'second_opinion_single',
    'status': 'completed',
    'client': {'id': 'c-24', 'name': 'Shoira Mirzayeva'},
    'payload': {
      'work_id': 'LGT-20261110-11AA',
      'channel': 'video',
      'need': "Sud qarori bo'yicha ikkinchi fikr kerak",
      'result_summary': "Apellyatsiya uchun asos bor: dalillar to'liq baholanmagan.",
      'next_action': "10 kun ichida apellyatsiya shikoyati topshirilsin",
      'created_at': _iso(now.subtract(const Duration(days: 4))),
    },
  },
  {
    'id': 'urg-cancelled',
    'service_kind': 'traffic_accident_consultation',
    'status': 'cancelled',
    'client': {'id': 'c-25', 'name': 'Ulug\'bek Hamidov'},
    'payload': {
      'work_id': 'LGT-20261109-0B11',
      'channel': 'video',
      'cancel_reason': "Mijoz so'rovni bekor qildi",
      'created_at': _iso(now.subtract(const Duration(days: 5))),
    },
  },
];

// ── Hujjat so'rovlari ─────────────────────────────────────────────────

class PreviewSellerDocsRepository implements SellerDocsRepository {
  PreviewSellerDocsRepository(this.now, {this.loading = false, this.empty = false});

  final DateTime now;
  final bool loading;
  final bool empty;

  @override
  Future<List<DocPoolItem>> pool() async {
    if (loading) return _never();
    if (empty) return const [];
    return [
      DocPoolItem.fromJson({
        'id': 'pool-lease',
        'status': 'open_pool',
        'title': 'Ijara shartnomasi',
        'requested_document_type': "Turar joyni ijaraga berish shartnomasi",
        'flow': 'template_lawyer_assisted',
        'client': {'name': 'Shahzoda Ergasheva'},
        'service': {'title': 'Advokat bilan hujjat tayyorlash'},
        'need':
            "Kvartirani 1 yilga ijaraga beraman. Depozit, kommunal to'lovlar va muddatidan oldin bekor qilish "
            "bandlari bo'lsin. Ijarachi chet el fuqarosi.",
        'created_at': _iso(now.subtract(const Duration(minutes: 35))),
      }),
      DocPoolItem.fromJson({
        'id': 'pool-alimony',
        'status': 'open_pool',
        'title': "Da'vo arizasi",
        'requested_document_type': "Aliment undirish to'g'risida da'vo arizasi",
        'flow': 'custom_from_scratch',
        'client': {'name': 'Gulnora Xasanova'},
        'service': {'title': 'Advokat bilan hujjat tayyorlash'},
        'need': "Sobiq turmush o'rtog'im 6 oydan beri aliment to'lamayapti.",
        'created_at': _iso(now.subtract(const Duration(hours: 2))),
      }),
    ];
  }

  @override
  Future<DocClaimResult> claim(String claimUrl, {required String recordId}) async =>
      DocClaimResult.fromJson({'record_id': recordId}, claimUrl: claimUrl);

  Map<String, dynamic> get _claimed => {
    'id': sellerWorkPreviewDocumentId,
    'status': 'claimed',
    'flow': 'template_lawyer_assisted',
    'title': 'Bosh ishonchnoma',
    'requested_document_type': 'Avtomobilni boshqarish uchun ishonchnoma',
    'need': "Otamning nomidagi avtomobilni boshqarishim uchun notarial ishonchnoma kerak. Chet elga chiqish huquqi ham bo'lsin.",
    'client': {'name': 'Olimova Sevara', 'phone': '+998977771234', 'phone_visible': true},
    'service': {'title': 'Advokat bilan hujjat tayyorlash'},
    'answers': {
      'full_name': 'Olimova Sevara Akmalovna',
      'passport': 'AB 1234567',
      'car_model': 'Chevrolet Cobalt, 2022',
      'valid_until': '31.12.2027',
    },
    'template_file': {'has_file': true, 'file_name': 'ishonchnoma_shablon.docx', 'download_url': '/files/tpl-1'},
    'meeting_url': '/lawyers/me/document-requests/$sellerWorkPreviewDocumentId/meeting',
    'secure_chat_room': {'id': 'room-d1'},
    'can_open_editor': true,
    'request': {'id': 'req-31', 'status': 'in_review', 'work_id': 'DOC-20261114-0031'},
    'created_at': _iso(now.subtract(const Duration(hours: 20))),
  };

  Map<String, dynamic> get _done => {
    'id': 'doc-done',
    'status': 'completed',
    'flow': 'review_existing_document',
    'title': 'Mehnat shartnomasi',
    'requested_document_type': 'Mehnat shartnomasini tekshirish',
    'need': "Yangi ish joyidagi shartnomani tekshirib bering.",
    'client': {'name': 'Doniyor Abdullayev'},
    'request': {
      'id': 'req-19',
      'status': 'file_ready',
      'work_id': 'DOC-20261109-0019',
      'contract_file': {
        'file_name': 'mehnat_shartnomasi_xulosa.docx',
        'download_url': '/files/doc-19',
        'format': 'docx',
      },
    },
    'created_at': _iso(now.subtract(const Duration(days: 5))),
  };

  Map<String, dynamic> get _legacy => {
    'id': 'doc-legacy',
    'status': 'lawyer_review_requested',
    'title': "Oldi-sotdi shartnomasi",
    'need': "Avtomobil oldi-sotdi shartnomasini tekshirish",
    'client': {'name': 'Kamola Ismoilova'},
    'created_at': _iso(now.subtract(const Duration(days: 2))),
  };

  @override
  Future<List<LawyerDocRequest>> mine({String? status}) async {
    if (loading) return _never();
    if (empty) return const [];
    final rows = switch (status) {
      'claimed' => [_claimed],
      'completed' => [_done],
      _ => [_claimed, _legacy, _done],
    };
    return rows.map(LawyerDocRequest.fromJson).toList();
  }

  @override
  Future<LawyerDocRequest> detail(String recordId) async {
    if (loading) return _never();
    final row = switch (recordId) {
      'doc-done' => _done,
      'doc-legacy' => _legacy,
      _ => _claimed,
    };
    return LawyerDocRequest.fromJson(row);
  }

  @override
  Future<DocEditorSession> editor(String recordId) async {
    if (loading) return _never();
    return DocEditorSession.fromJson({
      'file': {'download_url': '/lawyers/me/document-requests/$recordId/editor/file'},
    }, fallbackRecordId: recordId);
  }

  @override
  Future<void> saveDraft(DocEditorSession s, String text) async {}

  @override
  Future<DocDeliveryResult> finalize(DocEditorSession s, String notes) async => DocDeliveryResult.fromJson(const {});

  @override
  Future<CallSession?> startMeeting(String meetingUrl, {required String title}) async => null;

  @override
  Future<CallSession> joinMeeting(CallSession meeting) async => meeting;

  @override
  Future<DocDeliveryResult> fulfill(LawyerDocRequest r, WorkUpload file, {String notes = ''}) async =>
      DocDeliveryResult.fromJson(const {});

  @override
  Future<DownloadedFile?> download(String url) async => null;
}

// ── Ishlar ────────────────────────────────────────────────────────────

class PreviewCasesRepository implements CasesRepository {
  PreviewCasesRepository(this.now, {this.loading = false, this.empty = false});

  final DateTime now;
  final bool loading;
  final bool empty;

  @override
  Future<List<SellerCase>> list() async {
    if (loading) return _never();
    if (empty) return const [];
    return [
      {
        'id': sellerWorkPreviewCaseId,
        'case_type': "Mehnat nizosi — ishga tiklash",
        'description':
            "Mijoz ish beruvchi tomonidan asossiz bo'shatilgan. Ishga tiklash va majburiy progul uchun "
            "haq undirish talab qilinadi.",
        'status': 'court',
        'stage': 'Birinchi instansiya sudi',
        'next_action': "Sud majlisi uchun guvohlar ko'rsatmalarini tayyorlash",
        'deadline_at': _iso(now.add(const Duration(hours: 20))),
        'case_number': 'CASE-2026-0412',
        'client_user_id': 'c-1',
        'order_id': sellerWorkPreviewOrderId,
      },
      {
        'id': 'case-fraud',
        'case_type': 'Firibgarlik ayblovi bo\'yicha himoya',
        'status': 'investigation',
        'stage': 'Dastlabki tergov',
        'next_action': 'Tergovchi bilan uchrashuv',
        'deadline_at': _iso(now.add(const Duration(days: 6))),
        'case_number': 'CASE-2026-0398',
        'client_user_id': 'c-2',
      },
      {
        'id': 'case-divorce',
        'case_type': 'Ajrim va aliment',
        'status': 'active',
        'stage': "Hujjatlar yig'ilmoqda",
        'deadline_at': _iso(now.subtract(const Duration(days: 1))),
        'case_number': 'CASE-2026-0377',
        'client_user_id': 'c-3',
      },
      {
        'id': 'case-flat',
        'case_type': 'Kvartira oldi-sotdi nizosi',
        'status': 'completed',
        'stage': 'Hal qilindi',
        'case_number': 'CASE-2026-0201',
        'client_user_id': 'c-4',
      },
      {'id': 'case-tax', 'case_type': 'Soliq nizosi', 'status': 'archived', 'case_number': 'CASE-2025-1190'},
    ].map(SellerCase.fromJson).toList();
  }

  @override
  Future<SellerCase?> update(
    String caseId, {
    required String status,
    String stage = '',
    String nextAction = '',
  }) async => null;

  @override
  Future<List<CaseClient>> clients() async => const [
    CaseClient(id: 'c-1', name: 'Aziz Karimov'),
    CaseClient(id: 'c-2', name: 'Rustam Nazarov'),
    CaseClient(id: 'c-3', name: 'Madina Qodirova'),
    CaseClient(id: 'c-4', name: 'Sherzod Tursunov'),
  ];

  @override
  Future<List<OrderStatusEntry>> orderHistory(String orderId) async {
    if (loading) return _never();
    return [
      {'status': 'in_progress', 'created_at': _iso(now.subtract(const Duration(days: 2, hours: -1)))},
      {'status': 'started', 'note': 'Ish boshlandi', 'created_at': _iso(now.subtract(const Duration(days: 2)))},
      {'status': 'paid', 'created_at': _iso(now.subtract(const Duration(days: 3)))},
    ].map(OrderStatusEntry.fromJson).toList();
  }

  @override
  Future<void> moveOrder(String orderId, String status, {String note = ''}) async {}
}

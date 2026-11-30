// Mijoz kartasi (faol buyurtmalar, nazorat ro'yxati, tarix) va
// "Fayllarim"dagi mijoz papkalari uchun soxtalar: web shaklidagi JSON
// namunalari va tarmoqsiz API ([ClientsFakeApi] — `seller_clients_fakes.dart`).
// Production'ga hech narsa ketmaydi.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_memory.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';

import 'seller_clients_fakes.dart';

/// Sotuvchi buyurtmasi (web `normMarketOrder` shakli).
Map<String, dynamic> cardOrderJson(
  String id, {
  String workId = 'MP-20261118-0042',
  String title = "Oilaviy nizolar bo'yicha maslahat",
  String status = 'in_progress',
  String payment = 'paid',
  String clientUserId = 'c1',
  String room = 'room1',
  bool chat = true,
  String? startedAt = '2026-11-19T09:00:00Z',
  String created = '2026-11-18T08:00:00Z',
  String assignment = '',
  Map<String, dynamic>? extra,
}) => {
  'id': id,
  'work_id': workId,
  'status': status,
  'payment_status': payment,
  'service_title': title,
  'client_user_id': clientUserId,
  'client': {'id': clientUserId, 'name': 'Karimova Dilfuza'},
  'secure_chat_room_id': room,
  'can_start_chat': chat,
  'contact_unlocked': true,
  'created_at': created,
  'started_at': ?startedAt,
  'checklist_url': '/marketplace/orders/$id/checklist',
  'details': {if (assignment.isNotEmpty) 'assignment_status': assignment},
  ...?extra,
};

/// Nazorat ro'yxati bandi (web `normChecklistItem` shakli).
Map<String, dynamic> cardCheckJson(
  String id,
  String title, {
  String status = 'pending',
  bool required = true,
  bool comment = false,
  bool file = false,
  int order = 0,
  String note = '',
  List<Map<String, dynamic>> files = const [],
}) => {
  'id': id,
  'key': 'k-$id',
  'title': title,
  'status': status,
  'required': required,
  'comment_required': comment,
  'file_required': file,
  'image_required': false,
  'verification_methods': ['checkbox', if (comment) 'comment', if (file) 'file'],
  'skip_allowed': !required,
  'comment': note,
  'files': files,
  'images': <Object>[],
  'sort_order': order,
};

/// Ish jarayonidagi buyurtmaning nazorat ro'yxati: birinchi bosqichda 2 band
/// (biri bajarilgan), yakuniy bosqichda fayl va izoh talab qiladigan bandlar.
List<Map<String, dynamic>> cardChecklistItems() => [
  cardCheckJson('i1', "Mijoz hujjatlarini o'rganish", status: 'done', order: 1),
  cardCheckJson('i2', "Mijoz bilan dastlabki suhbat o'tkazish", order: 2),
  cardCheckJson('i3', "Da'vo arizasi loyihasini tayyorlash", file: true, order: 3),
  cardCheckJson('i4', 'Yakuniy xulosani yozish', comment: true, order: 4),
];

/// Mijoz kartasining to'liq namunasi: [clientDetailJson] va LexGo ID.
Map<String, dynamic> cardDetailJson({bool conflict = false, String notes = '', int chats = 1}) {
  final d = clientDetailJson(conflict: conflict, notes: notes, chats: chats);
  return {
    ...d,
    'client': {...d['client'] as Map<String, dynamic>, 'lexgo_id': 'TH-418205'},
  };
}

/// Mijoz kartasi uchun API: karta, buyurtmalar ro'yxati (o1 — ish jarayonida,
/// o3 — javobingizni kutyapti, o2 kartadan), nazorat ro'yxati va bandni saqlash.
/// [checklist] — o'zgarib boradigan bandlar (saqlash ularni yangilaydi).
ClientsFakeApi clientCardApi({
  Map<String, dynamic>? detail,
  List<Map<String, dynamic>>? checklist,
  bool checklistFails = false,
}) {
  final items = checklist ?? cardChecklistItems();
  final api = previewClientsApi(detail: detail ?? cardDetailJson());
  api.routes.addAll({
    'GET /marketplace/me/orders': (_) => {
      'items': [
        cardOrderJson('o1'),
        cardOrderJson(
          'o3',
          workId: 'MP-20261122-0107',
          title: "Shartnomani huquqiy ekspertizadan o'tkazish",
          status: 'sent_to_seller',
          payment: 'pending',
          room: '',
          chat: false,
          startedAt: null,
          created: '2026-11-22T15:30:00Z',
          assignment: 'waiting_seller_response',
        ),
        cardOrderJson('x9', clientUserId: 'someone-else', title: 'Boshqa mijoz buyurtmasi'),
      ],
      'count': 3,
    },
    'GET /marketplace/orders/o1/checklist': (_) {
      if (checklistFails) throw Exception('offline');
      return {'order_id': 'o1', 'items': items};
    },
  });
  for (final id in ['i1', 'i2', 'i3', 'i4']) {
    api.routes['PATCH /marketplace/orders/o1/checklist/$id'] = (body) {
      final b = body! as Map;
      final at = items.indexWhere((x) => x['id'] == id);
      items[at] = {...items[at], 'status': b['status'], 'comment': b['comment']};
      return {'order_id': 'o1', 'items': items};
    };
  }
  return api;
}

/// Mijoz papkalari yoqilgan holat (soxta xotira, kutishsiz).
List<Override> clientFolderOverrides({MemoryClientFolderMemory? memory}) => [
  clientFolderSyncEnabledProvider.overrideWithValue(true),
  clientFolderDebounceProvider.overrideWithValue(Duration.zero),
  clientFolderMemoryProvider.overrideWithValue(memory ?? MemoryClientFolderMemory()),
];

/// Mijoz kartasi override'lari: API, sessiya va (ixtiyoriy) mijoz papkalari.
List<Override> clientCardOverrides(
  ClientsFakeApi api, {
  SessionController Function()? session,
  bool folders = false,
  MemoryClientFolderMemory? memory,
}) => [
  apiClientProvider.overrideWithValue(api),
  sessionProvider.overrideWith(session ?? ClientsSellerSession.new),
  if (folders) ...clientFolderOverrides(memory: memory),
];

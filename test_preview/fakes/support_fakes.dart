// Yordam (operator bilan suhbat) bo'limi uchun soxta ma'lumot (ko'rinish).
// Tarmoqqa hech narsa ketmaydi: API xotiradagi murojaat va xabarlardan javob
// beradi — yuborish va qayta ochish ham ishlaydi. Sessiya (kirgan mijoz
// `u-client`), socket va hisoblagichlar — umumiy holatdan (`base_fakes.dart`).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/support/data/support_api.dart';
import 'package:tezkor_himoya_app/features/support/data/support_repository.dart';

/// Xotiradagi yordam backendi.
class PreviewSupportApi extends SupportApi {
  PreviewSupportApi({bool empty = false, bool feedback = false}) : super(ApiClient(tokens: SecureStore())) {
    if (!empty) _seed();
    if (feedback) _seedFeedback();
  }

  /// «Xato va takliflar» orqali yuborilgan ikki murojaat (2026-11-23).
  void _seedFeedback() {
    final now = DateTime.now().toUtc();
    tickets.insertAll(0, [
      {
        'id': 't-fb-2',
        'work_id': 'FB-0042',
        'subject': 'Kalendarda sud majlisi saqlanmayapti',
        'status': 'claimed',
        'category': 'technical',
        'priority': 'high',
        'source': 'feedback_bug',
        'client_user_id': me,
        'created_at': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        'id': 't-fb-1',
        'work_id': 'FB-0031',
        'subject': "Qorong'i tema uchun alohida belgi",
        'status': 'resolved',
        'category': 'general',
        'priority': 'normal',
        'source': 'feedback_suggestion',
        'client_user_id': me,
        'created_at': now.subtract(const Duration(days: 4)).toIso8601String(),
      },
    ]);
  }

  final List<Map<String, dynamic>> tickets = [];
  final Map<String, List<Map<String, dynamic>>> threads = {};
  int _seq = 0;

  static const me = 'u-client';

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String at(DateTime d) => d.toUtc().toIso8601String();
    final y1840 = today.subtract(const Duration(hours: 5, minutes: 20));
    tickets.addAll([
      {
        'id': 't-101',
        'work_id': 'SUP-0101',
        'subject': "Hujjat yuklanmayapti",
        'status': 'claimed',
        'category': 'technical',
        'priority': 'high',
        'last_message': "Ilovani yangilab, faylni qayta yuklab ko'ring.",
        'last_message_at': at(today.add(const Duration(hours: 9, minutes: 21))),
        'client_user_id': me,
        'assigned_operator_name': 'Dilshod Rahimov',
        'unread_count': 2,
        'created_at': at(y1840),
      },
      {
        'id': 't-102',
        'work_id': 'SUP-0102',
        'subject': 'Advokat bilan chat ochilmayapti',
        'description': "Buyurtmani to'ladim, lekin advokat bilan chat hali ham yopiq turibdi.",
        'status': 'waiting_operator',
        'category': 'marketplace',
        'client_user_id': me,
        'created_at': at(now.subtract(const Duration(hours: 2))),
      },
      {
        'id': 't-098',
        'work_id': 'SUP-0098',
        'subject': 'Hujjat shablonini qanday yuklab olaman?',
        'status': 'resolved',
        'category': 'documents',
        'last_message': "Rahmat, endi tushundim!",
        'client_user_id': me,
        'resolution': "Shablon «Hujjatlar» bo'limida «Yuklab olish» tugmasi orqali olinadi. Mijozga yo'l ko'rsatildi.",
        'created_at': at(today.subtract(const Duration(days: 1, hours: 2))),
        'updated_at': at(today.subtract(const Duration(hours: 20))),
        'closed_at': at(today.subtract(const Duration(hours: 20))),
      },
      {
        'id': 't-090',
        'work_id': 'SUP-0090',
        'subject': 'Hisobga kirishda kod kelmayapti',
        'status': 'closed',
        'category': 'account',
        'last_message': 'SMS orqali kod olish yoqildi.',
        'client_user_id': me,
        'created_at': at(today.subtract(const Duration(days: 5))),
        'closed_at': at(today.subtract(const Duration(days: 5))),
      },
    ]);
    threads['t-101'] = [
      _msg(
        'a1',
        me,
        'Aziz Karimov',
        "Assalomu alaykum! Chatga shartnoma faylini yuklamoqchi edim, lekin yuklanmayapti.",
        y1840,
      ),
      _msg(
        'a2',
        '',
        '',
        'Operator Dilshod Rahimov suhbatga ulandi',
        y1840.add(const Duration(minutes: 1)),
        type: 'system',
      ),
      _msg(
        'a3',
        'op-7',
        'Dilshod Rahimov',
        'Assalomu alaykum, Aziz! Xato matni qanday chiqyapti?',
        y1840.add(const Duration(minutes: 3)),
        role: 'operator',
      ),
      _msg(
        'a4',
        me,
        'Aziz Karimov',
        "“Faylni yuklab bo'lmadi” deb chiqyapti.",
        today.add(const Duration(hours: 9, minutes: 10)),
      ),
      _msg('a5', me, 'Aziz Karimov', 'Fayl PDF, 3 MB.', today.add(const Duration(hours: 9, minutes: 11))),
      _msg(
        'a6',
        'op-7',
        'Dilshod Rahimov',
        "Rahmat. Ilovani so'nggi versiyaga yangilang va faylni qayta yuklab ko'ring.",
        today.add(const Duration(hours: 9, minutes: 20)),
        role: 'operator',
      ),
      _msg(
        'a7',
        'op-7',
        'Dilshod Rahimov',
        "Muammo qolsa, shu yerga yozing.",
        today.add(const Duration(hours: 9, minutes: 21)),
        role: 'operator',
      ),
    ];
    threads['t-098'] = [
      _msg(
        'b1',
        me,
        'Aziz Karimov',
        'Ijara shartnomasi shablonini qanday yuklab olaman?',
        today.subtract(const Duration(days: 1, hours: 2)),
      ),
      _msg(
        'b2',
        'op-3',
        'Malika Yusupova',
        "«Hujjatlar» bo'limida shablonni oching va pastdagi «Yuklab olish» tugmasini bosing.",
        today.subtract(const Duration(days: 1, hours: 1, minutes: 50)),
        role: 'operator',
      ),
      _msg(
        'b3',
        me,
        'Aziz Karimov',
        'Rahmat, endi tushundim!',
        today.subtract(const Duration(days: 1, hours: 1, minutes: 45)),
      ),
    ];
  }

  static Map<String, dynamic> _msg(
    String id,
    String sender,
    String name,
    String text,
    DateTime at, {
    String role = '',
    String type = 'text',
  }) => {
    'id': id,
    'sender_user_id': sender,
    'sender_name': name,
    if (role.isNotEmpty) 'sender_role': role,
    'message_type': type,
    'content': text,
    'created_at': at.toUtc().toIso8601String(),
  };

  /// `status=active|closed` — guruh bo'yicha (ilova ikkalasini alohida so'raydi).
  @override
  Future<dynamic> myTickets({int limit = 20, int offset = 0, String? status}) async {
    const closed = {'closed', 'resolved', 'cancelled'};
    final rows = tickets.where((t) {
      final isClosed = closed.contains(t['status']);
      return switch (status) {
        'active' => !isClosed,
        'closed' => isClosed,
        _ => true,
      };
    }).toList();
    return {'items': rows.skip(offset).take(limit).toList(), 'total': rows.length};
  }

  @override
  Future<dynamic> ticket(String id) async => tickets.firstWhere((t) => t['id'] == id);

  @override
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) async {
    final all = threads[id] ?? const <Map<String, dynamic>>[];
    final rows = order == 'desc' ? all.reversed.toList() : all;
    return {'items': rows.skip(offset).take(limit).toList(), 'total': all.length};
  }

  @override
  Future<dynamic> meta() async => {
    'categories': [
      'general',
      'marketplace',
      'documents',
      'urgent_advokat',
      'account',
      'technical',
    ],
  };

  @override
  Future<dynamic> send(String id, String text) async {
    final m = _msg('s${++_seq}', me, 'Aziz Karimov', text, DateTime.now());
    threads[id] = [...?threads[id], m];
    return m;
  }

  @override
  Future<dynamic> reopen(String id, String reason) async {
    final i = tickets.indexWhere((t) => t['id'] == id);
    tickets[i] = {...tickets[i], 'status': 'reopened'};
    return tickets[i];
  }

  @override
  Future<dynamic> create(Map<String, dynamic> body) async {
    final t = {
      'id': 't-${200 + ++_seq}',
      'work_id': 'SUP-0${200 + _seq}',
      'subject': body['subject'],
      'status': 'waiting_operator',
      'category': body['category'],
      'priority': body['priority'],
      'source': ?body['source'],
      'client_user_id': me,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    tickets.insert(0, t);
    threads[t['id'] as String] = [_msg('n$_seq', me, 'Aziz Karimov', body['message'] as String, DateTime.now())];
    return t;
  }

  /// Ish vaqti: Du–Sha 09:00–19:00 (holatni ilova o'zi hisoblaydi).
  @override
  Future<dynamic> businessHours() async => {
    'timezone': 'Asia/Tashkent',
    'working_days': ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'],
    'start': '09:00',
    'end': '19:00',
  };

  /// Operator qo'ng'irog'i — hali javob berilmagan (men taklif qilinganman).
  @override
  Future<dynamic> call(String roomId, String callId) async => {
    'id': callId,
    'status': 'ringing',
    'participants': [
      {'user_id': me, 'status': 'invited'},
    ],
  };

  /// Ko'rinishda qo'ng'iroqqa ulanilmaydi.
  @override
  Future<dynamic> joinToken(String roomId, String callId) async => throw UnimplementedError();
}

/// Yordam repozitoriysi xotiradagi ma'lumot bilan.
List<Override> supportPreviewOverrides({bool empty = false, bool feedback = false}) => [
  supportRepositoryProvider.overrideWithValue(SupportRepository(PreviewSupportApi(empty: empty, feedback: feedback))),
];

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/utils/case_step.dart';
import 'package:tezkor_himoya_app/core/utils/order_handover.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_text.dart';

/// Bosh sahifadagi "Jarayondagi ishlar" kartasi uchun marketplace buyurtmasi
/// (`GET /marketplace/me/orders?role_view=client`).
///
/// Web: `law/lib/services/marketplace.ts` → `normMarketOrder` (kerakli maydonlar).
class HomeOrder {
  const HomeOrder({
    required this.id,
    required this.workId,
    required this.status,
    required this.serviceTitle,
    required this.packageTitle,
    required this.createdAt,
    required this.lawyerName,
    required this.clientMessage,
    required this.roomId,
    required this.canStartChat,
    this.settlement = '',
    this.assignmentStatus = '',
    this.stageStatus = '',
  });

  final String id;
  final String workId;

  /// Kichik harfda.
  final String status;

  /// Rasmiylashtirish holati (backend maydoni), kichik harfda — faqat buyurtma
  /// ko'rinadimi va qaysi qadamda ekanini aniqlash uchun.
  final String settlement;

  /// Mutaxassisga biriktirish holati (`assignment_status`).
  final String assignmentStatus;

  /// Birinchi bosqich holati (bo'lsa) — mutaxassis javobini aniqlash uchun.
  final String stageStatus;
  final String serviceTitle;
  final String packageTitle;
  final DateTime? createdAt;

  /// Almashtirilgan mutaxassis qabul qilmaguncha bo'sh (`waiting_replacement_acceptance` va
  /// almashtirish tarixi — Buyurtmalar bilan bitta qoida, [OrderHandover]).
  final String lawyerName;

  /// Backendning mijozga matni ('' — standart bosqich matni).
  final String clientMessage;
  final String roomId;

  /// `can_start_chat == true`, `contact_unlocked != false`, xona bor va
  /// (`chat_url` yuborilgan bo'lsa) u bo'sh emas.
  final bool canStartChat;

  /// Yakunlangan holatlar — "jarayondagi" emas.
  static const finalStatuses = {'completed', 'rated', 'lost', 'cancelled', 'canceled', 'declined', 'refunded'};

  bool get isActive => !finalStatuses.contains(status);

  /// Bosh sahifada ko'rsatiladi: mijoz tomonidagi rasmiylashtirish (saytda)
  /// hali tugamagan buyurtma chiqmaydi. Mutaxassis javobi, operator qarori va
  /// boshlangan ish — ko'rsatiladi (Buyurtmalar bilan bir qoida).
  bool get shown =>
      status == 'in_progress' ||
      status == 'resolution_required' ||
      awaitingSeller ||
      !casePending(status: status, settlement: settlement);

  /// Kartadagi nom: xizmat, paket yoki ish raqami.
  String get title => serviceTitle.isNotEmpty ? serviceTitle : (packageTitle.isNotEmpty ? packageTitle : workId);

  /// Mutaxassis javobi kutilmoqda (Buyurtmalar bilan bitta qoida — `core`).
  bool get awaitingSeller => caseAwaitingSeller(
    status: status,
    settlement: settlement,
    assignmentStatus: assignmentStatus,
    advanceStatus: stageStatus,
  );

  /// 4 qadamli kuzatuvdagi qadam (0..4; Buyurtmalar bilan bitta jadval).
  int get step => caseStepOf(status: status, settlement: settlement, awaitingSeller: awaitingSeller);

  static final _roomRe = RegExp(r'/secure-chats/([^/?#]+)');

  factory HomeOrder.fromJson(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final lawyer = dict(d['lawyer']);
    final hideSeller = OrderHandover.of(d, details).hideSeller;
    final pkg = dict(d['package'] ?? d['package_snapshot'] ?? details['package_snapshot'] ?? details['package']);
    final chatUrl = str(d['chat_url']);
    final ownRoom = str(d['secure_chat_room_id'] ?? details['secure_chat_room_id']);
    final roomId = ownRoom.isNotEmpty ? ownRoom : (_roomRe.firstMatch(chatUrl)?.group(1) ?? '');
    // `chat_url` kaliti bo'lsa, u bo'sh bo'lmasligi kerak.
    final chatGate = !d.containsKey('chat_url') || chatUrl.trim().isNotEmpty;
    final first = dict(d['payment']);
    final firstStage = str(dict(first['provider_payload'])['stage'] ?? first['stage']);
    final staged = str(first['target_type']) == 'marketplace_advance' || firstStage == 'advance';
    return HomeOrder(
      id: str(d['id'] ?? d['order_id']),
      workId: str(d['work_id']),
      status: str(d['status']).toLowerCase(),
      serviceTitle: cleanDocTitle(str(d['service_title'] ?? details['service_title'])),
      packageTitle: str(pkg['title'] ?? d['package_title'] ?? details['package_title']),
      createdAt: dateOf(d['created_at']),
      lawyerName: hideSeller ? '' : str(d['lawyer_name'] ?? lawyer['name']).trim(),
      clientMessage: str(details['client_status_message'] ?? d['client_status_message']),
      roomId: roomId,
      canStartChat: d['can_start_chat'] == true && d['contact_unlocked'] != false && roomId.isNotEmpty && chatGate,
      settlement: str(d['payment_status'] ?? first['status']).toLowerCase(),
      assignmentStatus: str(details['assignment_status'] ?? d['assignment_status']),
      stageStatus: staged ? str(first['status']) : '',
    );
  }

  /// Ro'yxat (massiv yoki `{items}`) → `id` si borlari.
  static List<HomeOrder> listFromJson(Object? body) {
    final rows = body is List ? body : listOf(dict(body)['items']);
    return mapList(rows, HomeOrder.fromJson).where((o) => o.id.isNotEmpty).toList();
  }
}

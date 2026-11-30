import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Yordam murojaati (operator bilan suhbat).
///
/// Web: `law/lib/services/support.ts` → `normSupportTicket`. Maydonlar
/// top-level'da yoki `payload` ichida, mijoz va operator esa alohida
/// obyekt (`client`, `assigned_operator`/`operator`) bo'lib kelishi mumkin.
class SupportTicket {
  const SupportTicket({
    required this.id,
    this.workId = '',
    this.title = '',
    this.description = '',
    this.status = defaultStatus,
    this.category = 'general',
    this.priority = 'normal',
    this.source = '',
    this.lastMessage = '',
    this.lastMessageAt,
    this.clientUserId = '',
    this.clientName = '',
    this.operatorUserId = '',
    this.operatorName = '',
    this.resolution = '',
    this.reopenReason = '',
    this.unreadCount = 0,
    this.createdAt,
    this.updatedAt,
    this.closedAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    final client = dict(j['client']);
    final op = dict(pickDefined(j, const ['assigned_operator', 'operator']));
    // JS `a ?? b`: avval top-level, keyin `payload`.
    Object? either(String key, [String? payloadKey]) => pickDefined(j, [key]) ?? p[payloadKey ?? key];
    String person(Map<String, dynamic> d) => str(pickDefined(d, const ['name', 'full_name', 'lawyer_name'])).trim();
    final description = str(either('description')).trim();
    final unread = intOf(either('unread_count'));
    final createdAt = dateOf(j['created_at']);
    final clientName = str(either('client_name')).trim();
    final operatorName = str(
      pickDefined(j, const ['assigned_operator_name']) ?? p['assigned_operator_name'] ?? j['operator_name'],
    ).trim();
    return SupportTicket(
      id: str(pickDefined(j, const ['id', 'ticket_id'])),
      workId: str(either('work_id')),
      title: str(pickDefined(j, const ['subject', 'title'])).trim(),
      description: description,
      status: str(j['status'], defaultStatus),
      category: str(either('category'), 'general'),
      priority: str(either('priority'), 'normal'),
      source: str(either('source')),
      lastMessage: [
        str(j['last_message']),
        str(p['last_message']),
        description,
      ].firstWhere((s) => s.isNotEmpty, orElse: () => '').trim(),
      lastMessageAt: dateOf(either('last_message_at')),
      clientUserId: str(pickDefined(j, const ['client_user_id']) ?? client['id'] ?? j['owner_user_id']),
      clientName: clientName.isNotEmpty ? clientName : person(client),
      operatorUserId: str(either('assigned_operator_user_id') ?? op['id']),
      operatorName: operatorName.isNotEmpty ? operatorName : person(op),
      resolution: str(pickDefined(j, const ['resolution']) ?? p['resolution'] ?? p['resolution_note']).trim(),
      reopenReason: str(either('reopen_reason')).trim(),
      unreadCount: unread < 0 ? 0 : unread,
      createdAt: createdAt,
      updatedAt: dateOf(j['updated_at']) ?? createdAt,
      closedAt: dateOf(either('closed_at')),
    );
  }

  /// Holati hali noma'lum murojaat (masalan, bildirishnomadan faqat id bilan
  /// ochilganda): holat bo'sh — yozish mumkin, yopiq deb hisoblanmaydi.
  const SupportTicket.placeholder(this.id)
    : workId = '',
      title = '',
      description = '',
      status = '',
      category = '',
      priority = 'normal',
      source = '',
      lastMessage = '',
      lastMessageAt = null,
      clientUserId = '',
      clientName = '',
      operatorUserId = '',
      operatorName = '',
      resolution = '',
      reopenReason = '',
      unreadCount = 0,
      createdAt = null,
      updatedAt = null,
      closedAt = null;

  static const defaultStatus = 'waiting_operator';

  /// Yakunlangan holatlar (web `SUPPORT_CLOSED_STATUSES`).
  static const closedStatuses = {'closed', 'resolved', 'cancelled'};

  /// Faol holatlar (web `SUPPORT_ACTIVE_STATUSES`).
  static const activeStatuses = {
    'ai_handling',
    'waiting_operator',
    'claimed',
    'transferred',
    'waiting_client_confirm',
    'reopened',
  };

  final String id;

  /// Inson o'qiydigan raqam (masalan `SUP-0012`).
  final String workId;

  /// Mavzu (`subject`/`title`). Umumiy sarlavhalar uchun `supportTicketTitle()`.
  final String title;
  final String description;
  final String status;
  final String category;

  /// `low` | `normal` | `high` | `urgent`.
  final String priority;

  /// Murojaat qayerdan: `support_page`, `client`, «Xato va takliflar» —
  /// `feedback_bug` | `feedback_suggestion` | `feedback_other` ('' — aytilmagan).
  final String source;
  final String lastMessage;
  final DateTime? lastMessageAt;

  /// Murojaat egasi (mijoz yoki advokat/yurist o'zi).
  final String clientUserId;
  final String clientName;
  final String operatorUserId;
  final String operatorName;

  /// Operatorning yakuniy xulosasi.
  final String resolution;
  final String reopenReason;
  final int unreadCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? closedAt;

  bool get isClosed => closedStatuses.contains(status);
  bool get isActive => !isClosed;

  /// Operator kutilmoqda (yangi yoki qayta ochilgan).
  bool get isWaiting => status == 'waiting_operator' || status == 'reopened';

  /// AI instruktor javob bermoqda.
  bool get isAiHandling => status == 'ai_handling';

  bool get isUrgent => priority == 'high' || priority == 'urgent';

  /// «Xato va takliflar» orqali yuborilgan (web: `source` `feedback*` yoki ish raqami `FB…`).
  bool get isFeedback => source.startsWith('feedback') || workId.startsWith('FB');

  /// Oxirgi faollik (web `ticketActivity`): saralash uchun.
  DateTime? get activityAt {
    DateTime? best;
    for (final d in [lastMessageAt, updatedAt, createdAt]) {
      if (d != null && (best == null || d.isAfter(best))) best = d;
    }
    return best;
  }

  SupportTicket copyWith({
    String? status,
    String? lastMessage,
    DateTime? lastMessageAt,
    DateTime? updatedAt,
    int? unreadCount,
  }) => SupportTicket(
    id: id,
    workId: workId,
    title: title,
    description: description,
    status: status ?? this.status,
    category: category,
    priority: priority,
    source: source,
    lastMessage: lastMessage ?? this.lastMessage,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    clientUserId: clientUserId,
    clientName: clientName,
    operatorUserId: operatorUserId,
    operatorName: operatorName,
    resolution: resolution,
    reopenReason: reopenReason,
    unreadCount: unreadCount ?? this.unreadCount,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    closedAt: closedAt,
  );
}

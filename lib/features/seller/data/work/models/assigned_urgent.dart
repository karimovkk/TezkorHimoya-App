import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_history_step.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_party.dart';

/// Advokatga biriktirilgan Tezkor advokat so'rovi (faqat ko'rish uchun
/// qatnashchi ko'rinishi): `GET /urgent-advokat/requests/assigned` qatori
/// va `GET /urgent-advokat/requests/{id}`.
///
/// Maydonlar avval yuqori darajadan, bo'lmasa `payload` dan o'qiladi.
/// Web: `normUrgentRequest` (`law/lib/services/backend.ts`).
class AssignedUrgent {
  const AssignedUrgent({
    required this.id,
    required this.workId,
    required this.serviceKind,
    required this.serviceTitle,
    required this.channel,
    required this.status,
    required this.region,
    required this.need,
    required this.directions,
    required this.lawyerCount,
    required this.meetingMinutes,
    required this.client,
    required this.clientName,
    required this.clientPhone,
    required this.clientPhoneGate,
    required this.operator,
    required this.assignedLawyer,
    required this.claimedByUserId,
    required this.assignedLawyerUserId,
    required this.groupLawyers,
    required this.finalStatuses,
    required this.history,
    required this.files,
    required this.voiceMessages,
    required this.scheduledAt,
    required this.meetingNote,
    required this.secureChatRoomId,
    required this.callId,
    required this.resultSummary,
    required this.nextAction,
    required this.completedAt,
    required this.cancelReason,
    required this.slaBreached,
    required this.callChannel,
    required this.canManage,
    required this.canView,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// `LGT-…` ko'rinishidagi raqam (UUID emas).
  final String workId;
  final String serviceKind;
  final String serviceTitle;

  /// `chat` yoki `video`.
  final String channel;

  /// `open_pool`, `claimed`, `scheduled`, `in_progress`, `meeting_active`,
  /// `completed`, `cancelled`, `expired` (yopiq enum emas).
  final String status;
  final String region;
  final String need;

  /// Mijoz tanlagan yo'nalishlar (o'zbekcha slug: `jinoiy`, `iqtisodiy`...).
  final List<String> directions;
  final num lawyerCount;

  final num meetingMinutes;
  final UrgentParty? client;
  final String clientName;

  /// Tashqi advokatdan yashirilishi mumkin (ekranda yashirilgan ko'rinishda).
  final String clientPhone;
  final PhoneGate clientPhoneGate;
  final UrgentParty? operator;
  final UrgentParty? assignedLawyer;
  final String claimedByUserId;
  final String assignedLawyerUserId;
  final List<UrgentParty> groupLawyers;

  /// `lifecycle.final_statuses` (ro'yxat endpointlarida bo'lmasligi mumkin).
  final List<String> finalStatuses;
  final List<UrgentHistoryStep> history;
  final List<UrgentFile> files;
  final List<UrgentFile> voiceMessages;
  final DateTime? scheduledAt;
  final String meetingNote;
  final String secureChatRoomId;

  /// Uchrashuv qo'ng'irog'i (`payload.meeting_call_id` avval).
  final String callId;
  final String resultSummary;
  final String nextAction;
  final DateTime? completedAt;
  final String cancelReason;
  final bool slaBreached;

  /// `audio` (ekspress/YTH) yoki `video`.
  final String callChannel;

  /// Operator (call-markaz) ko'rinishi; tashqi advokat uchun false.
  final bool canManage;
  final bool canView;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AssignedUrgent.fromJson(Map<String, dynamic> d) {
    final p = dict(d['payload']);
    Object? pick(String k) => d[k] ?? p[k];
    final lc = dict(d['lifecycle']);
    final client = UrgentParty.tryParse(d['client']);
    final assigned = UrgentParty.tryParse(d['assigned_lawyer']);
    final claimed = UrgentParty.tryParse(d['claimed_by']);
    final gate = PhoneGate.of([d['client'], p['client'], d, p], [d, p]);
    List<UrgentFile> files(Object? v) => listOf(v).map(UrgentFile.tryParse).whereType<UrgentFile>().toList();
    return AssignedUrgent(
      id: str(pick('id') ?? pick('record_id')),
      workId: str(pick('work_id')),
      serviceKind: str(pick('service_kind')),
      serviceTitle: str(pick('title') ?? pick('service_title')),
      channel: str(pick('channel')),
      status: str(pick('status')),
      region: str(pick('region')),
      need: str(pick('need') ?? pick('description')),
      directions: strList(pick('directions')),
      lawyerCount: numOf(pick('requested_lawyer_count') ?? pick('lawyer_count')),
      meetingMinutes: numOf(pick('meeting_minutes')),
      client: client,
      clientName: client?.name.isNotEmpty == true ? client!.name : str(pick('client_name')),
      clientPhone: gate.phoneOf([client?.phone, pick('client_phone')]),
      clientPhoneGate: gate,
      operator: UrgentParty.tryParse(d['operator']),
      assignedLawyer: assigned,
      claimedByUserId: claimed?.id ?? str(pick('claimed_by_user_id')),
      assignedLawyerUserId: assigned?.id ?? str(pick('assigned_lawyer_user_id')),
      groupLawyers: listOf(d['group_lawyers']).map(UrgentParty.tryParse).whereType<UrgentParty>().toList(),
      finalStatuses: strList(lc['final_statuses']),
      history: mapList(p['status_history'], UrgentHistoryStep.fromJson),
      files: files(p['files']),
      voiceMessages: files(p['voice_messages']),
      scheduledAt: dateOf(pick('scheduled_at')),
      meetingNote: str(p['meeting_note'] ?? p['note']),
      secureChatRoomId: str(pick('secure_chat_room_id') ?? pick('room_id')),
      callId: str(p['meeting_call_id'] ?? pick('call_id')),
      resultSummary: str(p['result_summary'] ?? p['summary']),
      nextAction: str(p['next_action']),
      completedAt: dateOf(p['completed_at']),
      cancelReason: str(p['cancel_reason']),
      slaBreached: boolOf(pick('sla_breached')),
      callChannel: str(p['call_channel']),
      canManage: d['can_manage'] == true,
      canView: d['can_view'] == null ? true : d['can_view'] == true,
      createdAt: dateOf(pick('created_at')),
      updatedAt: dateOf(pick('updated_at')),
    );
  }
}

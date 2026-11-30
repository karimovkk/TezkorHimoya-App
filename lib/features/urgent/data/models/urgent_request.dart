import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/phone_gate.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_eligible_source.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_lifecycle.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_person.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_rating.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_status_change.dart';

/// Mijoz ro'yxatidagi bosqich (web `lib/urgentStage.ts`).
enum UrgentStage { active, completed, cancelled }

/// Tezkor advokat so'rovi. Yaratish, `GET /urgent-advokat/requests/me`,
/// `GET /urgent-advokat/requests/{id}` va bekor qilish BITTA shaklni qaytaradi.
///
/// Web: `normUrgentRequest` (`lib/services/backend.ts`). Maydonlar avval
/// top-level'dan, bo'lmasa `payload` dan o'qiladi; ba'zilari faqat
/// `payload` da (tarix, fayllar, natija, qo'ng'iroq holati).
class UrgentRequest {
  const UrgentRequest({
    required this.id,
    required this.workId,
    required this.serviceKind,
    required this.serviceTitle,
    required this.channel,
    required this.status,
    required this.source,
    required this.region,
    required this.need,
    required this.directions,
    required this.lawyerCount,
    required this.meetingMinutes,
    required this.client,
    required this.assignedLawyer,
    required this.claimedBy,
    required this.operator,
    required this.groupLawyers,
    required this.clientUserId,
    required this.clientName,
    required this.clientPhone,
    required this.clientPhoneVisible,
    required this.clientPhoneHiddenReason,
    required this.assignedLawyerUserId,
    required this.assignedLawyerName,
    required this.claimedByUserId,
    required this.operatorUserId,
    required this.groupLawyerUserIds,
    required this.lifecycle,
    required this.statusHistory,
    required this.files,
    required this.voiceMessages,
    required this.eligibleSources,
    required this.scheduledAt,
    required this.meetingNote,
    required this.secureChatRoomId,
    required this.callId,
    required this.directCallId,
    required this.note,
    required this.resultSummary,
    required this.resultFiles,
    required this.nextAction,
    required this.completedAt,
    required this.cancelReason,
    required this.cancelledAt,
    required this.slaBreached,
    required this.callStatus,
    required this.callChannel,
    required this.rating,
    required this.assignmentMode,
    required this.immediateCall,
    required this.canManage,
    required this.canView,
    required this.viaOperator,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Odam o'qiydigan raqam (`LGT-20260928-C3A5DD71`).
  final String workId;
  final String serviceKind;

  /// Backend nomi (o'zbekcha) — tarjima bo'lmasa ko'rsatiladi.
  final String serviceTitle;
  final String channel;

  /// `open_pool`, `claimed`, `scheduled`, `in_progress`, `meeting_active`,
  /// `completed`, `cancelled`, `expired`.
  final String status;
  final String source;
  final String region;

  /// Mijoz yozgan matn (maxfiy).
  final String need;

  /// Yo'nalish sluglari (`jinoiy`, `fuqarolik`, ...).
  final List<String> directions;

  /// Guruh uchun so'ralgan advokatlar soni (`requested_lawyer_count`).
  final int lawyerCount;

  final int meetingMinutes;

  final UrgentPerson? client;
  final UrgentPerson? assignedLawyer;
  final UrgentPerson? claimedBy;
  final UrgentPerson? operator;
  final List<UrgentPerson> groupLawyers;

  final String clientUserId;
  final String clientName;

  /// Faqat ruxsat bo'lsa (ilova ko'rsatmaydi).
  final String clientPhone;
  final bool? clientPhoneVisible;
  final String clientPhoneHiddenReason;
  final String assignedLawyerUserId;
  final String assignedLawyerName;
  final String claimedByUserId;
  final String operatorUserId;
  final List<String> groupLawyerUserIds;

  final UrgentLifecycle lifecycle;
  final List<UrgentStatusChange> statusHistory;
  final List<UrgentAttachment> files;
  final List<UrgentAttachment> voiceMessages;
  final List<UrgentEligibleSource> eligibleSources;
  final DateTime? scheduledAt;
  final String meetingNote;

  /// Xavfsiz chat xonasi (operator so'rovni olgandan keyin).
  final String secureChatRoomId;

  /// Uchrashuv qo'ng'irog'i (`payload.meeting_call_id`, bo'lmasa `call_id`).
  final String callId;

  /// `call_id` — express/YTH yaratilganda ochilgan qo'ng'iroq (uni mijoz
  /// boshlagan). Operator uchrashuvi `meeting_call_id` da keladi.
  final String directCallId;
  final String note;
  final String resultSummary;
  final List<UrgentAttachment> resultFiles;
  final String nextAction;
  final DateTime? completedAt;
  final String cancelReason;
  final DateTime? cancelledAt;
  final bool slaBreached;

  /// `calling` | `active` | `ended` (qo'ng'iroq holati, so'rovniki emas).
  final String callStatus;

  /// `audio` | `video` (express/YTH nomida video bo'lsa ham audio).
  final String callChannel;
  final UrgentRating rating;

  /// `callcenter_pool` | `direct_on_duty_call`.
  final String assignmentMode;
  final bool immediateCall;
  final bool canManage;
  final bool canView;

  /// Operator mijoz nomidan yaratgan.
  final bool viaOperator;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  List<String> get nextStatuses => lifecycle.nextStatuses;
  List<String> get finalStatuses => lifecycle.finalStatuses;

  UrgentStage get stage {
    if (status == 'completed') return UrgentStage.completed;
    if (status == 'cancelled' || status == 'expired') return UrgentStage.cancelled;
    return UrgentStage.active;
  }

  /// Yakuniy holatda (lifecycle, bo'lmasa completed/cancelled/expired).
  bool get isFinal => finalStatuses.isNotEmpty
      ? finalStatuses.contains(status)
      : const {'completed', 'cancelled', 'expired'}.contains(status);

  /// Mijoz bekor qila oladimi (`lifecycle.next_statuses` da `cancelled` bor).
  bool get canCancel => nextStatuses.contains('cancelled');

  /// Advokat olgan holatlar (navbatdan chiqqan).
  static const takenStatuses = {'claimed', 'scheduled', 'in_progress', 'meeting_active'};

  /// So'rov navbatga qaytgan o'tish (2026-11-23): express qo'ng'iroqqa advokat
  /// javob bermadi, rad etdi yoki band edi, yoki mijoz advokat qo'shilmasidan
  /// qo'ng'iroqni yopdi — biriktirish tozalanadi, so'rov yana `open_pool` da.
  /// null — so'rov navbatda emas yoki u yerga birinchi marta tushgan.
  UrgentStatusChange? get poolReturn {
    if (status != 'open_pool') return null;
    var taken = false;
    UrgentStatusChange? back;
    for (final c in statusHistory) {
      if (c.to == 'open_pool' && (taken || takenStatuses.contains(c.from))) back = c;
      if (takenStatuses.contains(c.to)) taken = true;
    }
    return back;
  }

  /// Express (darhol) qo'ng'iroq ulanmay, so'rov navbatga qaytdi
  /// (`urgent_advokat.express_call_unanswered`).
  bool get expressUnanswered => poolReturn != null && (immediateCall || assignmentMode == directOnDutyCall);

  /// Qaytishni mijozning o'zi qilgan (advokat qo'shilmasidan qo'ng'iroqni
  /// yopgan): "Qo'ng'iroq bekor qilindi", aks holda "Advokat javob bermadi".
  bool get poolReturnByClient {
    final by = poolReturn?.byUserId ?? '';
    return by.isNotEmpty && by == clientUserId;
  }

  /// Uchrashuvga qo'shilish mumkin: qo'ng'iroq va xona bor, so'rov
  /// yakunlanmagan va qo'ng'iroq tugamagan (`payload.call_status`).
  bool get canJoinMeeting => callId.isNotEmpty && secureChatRoomId.isNotEmpty && !isFinal && callStatus != callEnded;

  /// Mijoz bu qo'ng'iroqda chaqiruvchi: express/YTH — navbatchi advokatga
  /// o'zi qilgan qo'ng'iroq (web `UrgentAdvocatePanel`: `CallRoom isCaller`),
  /// tugatish uni hamma uchun yopadi. Keyin ochilgan alohida operator
  /// uchrashuvida (`meeting_call_id`) mijoz qatnashchi.
  bool get joinsAsCaller => assignmentMode == directOnDutyCall && directCallId.isNotEmpty && directCallId == callId;

  /// Uchrashuv audio bo'ladimi (`payload.call_channel == audio`).
  bool get joinsAsAudio => callChannel == UrgentChannels.audio;

  /// Ro'yxat qatorida lifecycle bo'lmasa, uni to'liq yozuvdan oladi.
  UrgentRequest withDetailsFrom(UrgentRequest other) {
    if (other.id != id) return this;
    final needLifecycle = lifecycle.isEmpty && !other.lifecycle.isEmpty;
    final needRating = !rating.hasData && other.rating.hasData;
    if (!needLifecycle && !needRating) return this;
    return _copy(lifecycle: needLifecycle ? other.lifecycle : lifecycle, rating: needRating ? other.rating : rating);
  }

  UrgentRequest _copy({required UrgentLifecycle lifecycle, required UrgentRating rating}) => UrgentRequest(
    id: id,
    workId: workId,
    serviceKind: serviceKind,
    serviceTitle: serviceTitle,
    channel: channel,
    status: status,
    source: source,
    region: region,
    need: need,
    directions: directions,
    lawyerCount: lawyerCount,
    meetingMinutes: meetingMinutes,
    client: client,
    assignedLawyer: assignedLawyer,
    claimedBy: claimedBy,
    operator: operator,
    groupLawyers: groupLawyers,
    clientUserId: clientUserId,
    clientName: clientName,
    clientPhone: clientPhone,
    clientPhoneVisible: clientPhoneVisible,
    clientPhoneHiddenReason: clientPhoneHiddenReason,
    assignedLawyerUserId: assignedLawyerUserId,
    assignedLawyerName: assignedLawyerName,
    claimedByUserId: claimedByUserId,
    operatorUserId: operatorUserId,
    groupLawyerUserIds: groupLawyerUserIds,
    lifecycle: lifecycle,
    statusHistory: statusHistory,
    files: files,
    voiceMessages: voiceMessages,
    eligibleSources: eligibleSources,
    scheduledAt: scheduledAt,
    meetingNote: meetingNote,
    secureChatRoomId: secureChatRoomId,
    callId: callId,
    directCallId: directCallId,
    note: note,
    resultSummary: resultSummary,
    resultFiles: resultFiles,
    nextAction: nextAction,
    completedAt: completedAt,
    cancelReason: cancelReason,
    cancelledAt: cancelledAt,
    slaBreached: slaBreached,
    callStatus: callStatus,
    callChannel: callChannel,
    rating: rating,
    assignmentMode: assignmentMode,
    immediateCall: immediateCall,
    canManage: canManage,
    canView: canView,
    viaOperator: viaOperator,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// `assignment_mode`: express/YTH — navbatchi advokatga to'g'ridan-to'g'ri
  /// qo'ng'iroq (navbatdagilar `callcenter_pool`).
  static const directOnDutyCall = 'direct_on_duty_call';

  /// `payload.call_status`: qo'ng'iroq tugagan.
  static const callEnded = 'ended';

  /// Operator yaratgan so'rov manbalari.
  static const operatorSources = {
    'callcenter_assist',
    'support_assist',
    'support',
    'support_ticket',
    'operator',
    'callcenter',
    'call_center',
  };

  /// Web: `urgentViaOperator`.
  static bool isViaOperator(Map<String, dynamic> d) {
    for (final s in [d['source'], d['created_via']]) {
      if (operatorSources.contains(str(s).trim().toLowerCase())) return true;
    }
    return str(d['support_ticket_id']).trim().isNotEmpty || str(d['created_by_operator_user_id']).trim().isNotEmpty;
  }

  factory UrgentRequest.fromJson(Map<String, dynamic> d) {
    final p = dict(d['payload']);
    // Top-level afzal; bo'sh bo'lsa payload.
    Object? pk(String k) {
      final v = d[k];
      if (v == null || (v is String && v.trim().isEmpty)) return p[k];
      return v;
    }

    String s(Object? v) => str(v).trim();
    Object? first(List<String> keys) {
      for (final k in keys) {
        final v = pk(k);
        if (v != null && !(v is String && v.trim().isEmpty)) return v;
      }
      return null;
    }

    final client = UrgentPerson.fromJson(d['client']);
    final assigned = UrgentPerson.fromJson(d['assigned_lawyer']);
    final claimed = UrgentPerson.fromJson(d['claimed_by']);
    final operator = UrgentPerson.fromJson(d['operator']);
    final group = UrgentPerson.listFromJson(d['group_lawyers']);
    final groupIds = strList(p['group_lawyer_user_ids'] ?? p['lawyer_user_ids']);
    final gate = PhoneGate.of([d['client'], p['client'], d, p], [d, p]);

    return UrgentRequest(
      id: s(first(const ['id', 'record_id'])),
      workId: s(pk('work_id')),
      serviceKind: s(pk('service_kind')),
      serviceTitle: s(first(const ['title', 'service_title'])),
      channel: s(pk('channel')),
      status: s(pk('status')),
      source: s(pk('source')),
      region: s(pk('region')),
      need: s(first(const ['need', 'description'])),
      directions: strList(pk('directions')),
      // So'ralgan guruh hajmi `requested_lawyer_count` da qaytadi;
      // `lawyer_count` faqat so'rov tanasining kaliti.
      lawyerCount: intOf(first(const ['requested_lawyer_count', 'lawyer_count'])),
      meetingMinutes: intOf(pk('meeting_minutes')),
      client: client,
      assignedLawyer: assigned,
      claimedBy: claimed,
      operator: operator,
      groupLawyers: group,
      clientUserId: client?.id ?? s(pk('client_user_id')),
      clientName: (client?.name.isNotEmpty ?? false) ? client!.name : s(pk('client_name')),
      clientPhone: gate.phoneFrom([client?.phone, pk('client_phone')]),
      clientPhoneVisible: gate.visible,
      clientPhoneHiddenReason: gate.reason,
      assignedLawyerUserId: assigned?.id ?? s(pk('assigned_lawyer_user_id')),
      assignedLawyerName: (assigned?.name.isNotEmpty ?? false) ? assigned!.name : s(pk('assigned_lawyer_name')),
      claimedByUserId: claimed?.id ?? s(pk('claimed_by_user_id')),
      operatorUserId: operator?.id ?? s(pk('operator_user_id')),
      groupLawyerUserIds: groupIds.isNotEmpty ? groupIds : group.map((g) => g.id).toList(),
      lifecycle: UrgentLifecycle.fromJson(d['lifecycle']),
      statusHistory: mapList(p['status_history'], UrgentStatusChange.fromJson),
      files: UrgentAttachment.listFromJson(p['files']),
      voiceMessages: UrgentAttachment.listFromJson(p['voice_messages']),
      eligibleSources: mapList(p['second_opinion_eligible_sources'], UrgentEligibleSource.fromJson),
      scheduledAt: dateOf(pk('scheduled_at')),
      meetingNote: s(pick(p, const ['meeting_note', 'note'])),
      secureChatRoomId: s(first(const ['secure_chat_room_id', 'room_id'])),
      callId: s(pick(p, const ['meeting_call_id']) ?? pk('call_id')),
      directCallId: s(pk('call_id')),
      note: s(pick(p, const ['status_note', 'note'])),
      resultSummary: s(pick(p, const ['result_summary', 'summary'])),
      resultFiles: UrgentAttachment.listFromJson(p['result_files']),
      nextAction: s(p['next_action']),
      completedAt: dateOf(p['completed_at']),
      cancelReason: s(p['cancel_reason']),
      cancelledAt: dateOf(p['cancelled_at']),
      slaBreached: boolOf(pk('sla_breached')),
      callStatus: s(p['call_status']),
      callChannel: s(p['call_channel']),
      rating: UrgentRating.fromJson(d['rating'], d),
      assignmentMode: s(p['assignment_mode']),
      immediateCall: boolOf(p['immediate_call']),
      canManage: d['can_manage'] == true,
      // Kelgan yozuvni ko'rish mumkin; bayroq faqat yuborilganda hal qiladi.
      canView: d.containsKey('can_view') ? d['can_view'] == true : true,
      viaOperator: isViaOperator(d) || isViaOperator(p),
      createdAt: dateOf(pk('created_at')),
      updatedAt: dateOf(pk('updated_at')),
    );
  }
}

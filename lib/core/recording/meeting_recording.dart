import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';

/// Yozuv holati (yon fayldagi `status`).
enum RecordingStatus {
  /// Hali yozilmoqda (ilova yopilib qolsa — keyingi ochilishda tiklanadi).
  recording,

  /// To'xtatildi va saqlandi.
  ready,

  /// Ilova yozuv paytida yopilib qolgan — fayl tiklangan (oxirgi ~2 s
  /// bo'lmasligi mumkin).
  recovered;

  static RecordingStatus parse(Object? v) => switch (str(v).trim().toLowerCase()) {
    'recording' => recording,
    'recovered' => recovered,
    _ => ready,
  };
}

/// Kim yozgan: advokat/yurist (mijoz roziligi bilan) yoki mijoz (advokat ruxsati bilan).
enum RecorderRole {
  seller,
  client;

  static RecorderRole parse(Object? v) => str(v).trim().toLowerCase() == 'client' ? client : seller;
}

/// Telefonda saqlangan uchrashuv yozuvi (yon `.json` fayl — `<id>.json`).
/// Hech qachon internetga yuklanmaydi.
class MeetingRecording {
  const MeetingRecording({
    required this.id,
    required this.fileName,
    required this.createdAt,
    this.durationMs = 0,
    this.sizeBytes = 0,
    this.title = '',
    this.status = RecordingStatus.ready,
    this.sampleRate = RecordingFormat.sampleRate,
    this.mime = RecordingFormat.mime,
    this.roomId,
    this.callId,
    this.consentBy = const [],
    this.notified = const [],
    this.consentIds = const [],
    this.notifiedIds = const [],
    this.role = RecorderRole.seller,
  });

  /// `yyyyMMdd-HHmmss-<4 hex>` (UTC).
  final String id;

  /// Ovoz fayli nomi (`<id>.wav`).
  final String fileName;

  /// UTC.
  final DateTime createdAt;
  final int durationMs;
  final int sizeBytes;

  /// Qo'ng'iroq nomi ('' — "Uchrashuv").
  final String title;
  final RecordingStatus status;
  final int sampleRate;
  final String mime;
  final String? roomId;
  final String? callId;

  /// Advokat yozuvida — rozilik bergan mijozlar; mijoz yozuvida — ruxsat
  /// bergan advokat (ismlar).
  final List<String> consentBy;

  /// Veb-saytdan qatnashgan va faqat "yozib olinmoqda" belgisini ko'rgan
  /// mijozlar (2026-11-21, egasi qarori: "Web kabi yozilsin").
  final List<String> notified;

  /// [consentBy] va [notified] dagilarning hisob id'lari (LiveKit identity =
  /// backend `user_id`) — ism bo'sh bo'lsa ham kim rozi bo'lgani ma'lum
  /// (rozilik serverda saqlanmaydi; eski yon fayllarda yo'q — bo'sh).
  final List<String> consentIds;
  final List<String> notifiedIds;
  final RecorderRole role;

  bool get recovered => status == RecordingStatus.recovered;

  factory MeetingRecording.fromJson(Map<String, dynamic> j) {
    final id = str(pick(j, const ['id', 'recording_id', 'recordingId'])).trim();
    return MeetingRecording(
      id: id,
      fileName: str(pick(j, const ['file_name', 'fileName']), id.isEmpty ? '' : '$id.${RecordingFormat.extension}'),
      createdAt:
          dateOf(pick(j, const ['created_at', 'createdAt'])) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      durationMs: intOf(pick(j, const ['duration_ms', 'durationMs'])),
      sizeBytes: intOf(pick(j, const ['size_bytes', 'sizeBytes'])),
      title: str(j['title']).trim(),
      status: RecordingStatus.parse(j['status']),
      sampleRate: intOf(pick(j, const ['sample_rate', 'sampleRate']), RecordingFormat.sampleRate),
      mime: str(j['mime'], RecordingFormat.mime),
      roomId: strOrNull(pick(j, const ['room_id', 'roomId'])),
      callId: strOrNull(pick(j, const ['call_id', 'callId'])),
      consentBy: strList(pick(j, const ['consent_by', 'consentBy'])),
      notified: strList(pick(j, const ['notified', 'notified_only', 'notifiedOnly'])),
      consentIds: strList(pick(j, const ['consent_by_ids', 'consentByIds'])),
      notifiedIds: strList(pick(j, const ['notified_ids', 'notifiedIds'])),
      role: RecorderRole.parse(pick(j, const ['recorder_role', 'recorderRole', 'role'])),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'file_name': fileName,
    'created_at': createdAt.toUtc().toIso8601String(),
    'duration_ms': durationMs,
    'size_bytes': sizeBytes,
    'title': title,
    'status': status.name,
    'sample_rate': sampleRate,
    'mime': mime,
    'room_id': ?roomId,
    'call_id': ?callId,
    'consent_by': consentBy,
    'notified': notified,
    if (consentIds.isNotEmpty) 'consent_by_ids': consentIds,
    if (notifiedIds.isNotEmpty) 'notified_ids': notifiedIds,
    'recorder_role': role.name,
  };

  MeetingRecording copyWith({
    int? durationMs,
    int? sizeBytes,
    RecordingStatus? status,
    String? title,
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  }) => MeetingRecording(
    id: id,
    fileName: fileName,
    createdAt: createdAt,
    durationMs: durationMs ?? this.durationMs,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    title: title ?? this.title,
    status: status ?? this.status,
    sampleRate: sampleRate,
    mime: mime,
    roomId: roomId,
    callId: callId,
    consentBy: consentBy ?? this.consentBy,
    notified: notified ?? this.notified,
    consentIds: consentIds ?? this.consentIds,
    notifiedIds: notifiedIds ?? this.notifiedIds,
    role: role,
  );
}

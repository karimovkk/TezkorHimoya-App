// "Fayllar" — matnga o'girish (MOBILE STT 2026-11-23) ko'rinishlari va
// testlari uchun soxtalar: kirgan advokat, boshqariladigan user socket,
// xotiradagi ishlar ombori, audio fayllar daraxti va javoblar. Tarmoq yo'q —
// so'rovlar [WsFakeApi] ga yoziladi (production'ga hech narsa ketmaydi).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/features/workspace/data/ws_stt_jobs.dart';

import 'workspace_fakes.dart';

/// Kirgan advokat: [limited] — tasdiqlanmagan; [role] — `advokat` | `yurist` | `client`.
class WsSttSession extends SessionController {
  WsSttSession({this.limited = false, this.role = 'advokat'});

  final bool limited;
  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-ws-1',
      'role': role,
      'name': 'Dilnoza Rahimova',
      'phone': '+998935551122',
      'account_status': limited ? 'pending' : 'active',
    }),
    seller: role == 'client' ? null : SellerAccess.fromJson({'limited_access': limited}),
  );
}

/// User socket: hodisalar va qayta ulanish qo'lda beriladi (ulanmaydi).
class WsSttSocket extends UserSocket {
  WsSttSocket(super.api);

  final frames = StreamController<Map<String, dynamic>>.broadcast();
  final reconnects = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) => frames.stream.where((m) => str(m['event']).startsWith(prefix));

  @override
  Stream<void> get reconnected => reconnects.stream;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  Future<void> reconnectNow() async {}
}

/// Xotiradagi ishlar ombori.
class MemoryWsSttJobStore implements WsSttJobStore {
  MemoryWsSttJobStore([Map<String, List<WsSttJob>>? initial]) : jobs = {...?initial};

  final Map<String, List<WsSttJob>> jobs;
  int saves = 0;

  @override
  Future<List<WsSttJob>> load(String userId) async => [...?jobs[userId]];

  @override
  Future<void> save(String userId, List<WsSttJob> list) async {
    saves++;
    jobs[userId] = [...list];
  }
}

/// Pleer: tarmoqsiz, chaqiruvlar yoziladi.
class WsFakeVoicePlatform implements VoiceNotePlatform {
  final calls = <String>[];
  Duration position = Duration.zero;
  Duration length = const Duration(minutes: 3, seconds: 12);
  bool playing = false;

  @override
  Future<VoiceMicPermission> micPermission() async => VoiceMicPermission.granted;

  @override
  Future<VoiceMicPermission> requestMicPermission() async => VoiceMicPermission.granted;

  @override
  Future<void> startRecording(String path) async {}

  @override
  Future<void> pauseRecording() async {}

  @override
  Future<void> resumeRecording() async {}

  @override
  Future<VoiceRecStatus> recordingStatus() async => const VoiceRecStatus(elapsed: Duration.zero, level: 0);

  @override
  Future<VoiceRecResult?> stopRecording() async => null;

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<Duration?> probe(Uint8List bytes, {String hint = ''}) async => length;

  @override
  Future<Duration> load(Uint8List bytes, {String hint = ''}) async {
    calls.add('load $hint');
    return length;
  }

  @override
  Future<void> play({double rate = 1, bool keepSession = false}) async {
    calls.add('play');
    playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
  }

  @override
  Future<void> seek(Duration to) async {
    calls.add('seek ${to.inSeconds}');
    position = to;
  }

  @override
  Future<void> setRate(double rate) async {}

  @override
  Future<VoicePlayStatus?> playStatus() async =>
      VoicePlayStatus(position: position, duration: length, playing: playing);

  @override
  Future<void> release() async => calls.add('release');

  @override
  Future<bool> openSettings() async => true;
}

/// Audio fayl JSON'i: [transcript] — `WorkspaceFileOut.transcript` (null — so'ralmagan).
Map<String, dynamic> wsAudioJson(
  String id,
  String name, {
  String folder = '',
  int size = 4 * 1024 * 1024,
  String created = '2026-11-22T14:20:00Z',
  Map<String, dynamic>? transcript,
  bool? transcribable,
}) {
  final ext = name.substring(name.lastIndexOf('.') + 1).toLowerCase();
  return {
    ...wsFileJson(id, name, folder: folder, size: size, created: created),
    'mime_type': switch (ext) {
      'm4a' => 'audio/mp4',
      'mp3' => 'audio/mpeg',
      'amr' => 'audio/amr',
      'ogg' || 'opus' => 'audio/ogg',
      'mp4' => 'video/mp4',
      'mov' => 'video/quicktime',
      _ => 'application/octet-stream',
    },
    'transcribable': transcribable ?? true,
    'transcript': transcript,
  };
}

/// Matn obyekti (§4.1). [segments] — `(start, end, matn)`.
Map<String, dynamic> wsTranscriptJson({
  String fileId = '',
  String fileName = '',
  String status = 'ready',
  String text = '',
  String lang = 'uz_latn',
  double? duration,
  List<(double, double, String)> segments = const [],
  String jobId = 'j-1',
  String errorCode = '',
  String language = 'auto',
  String requestedAt = '2026-11-23T09:00:00Z',
  String? completedAt,
}) => {
  if (fileId.isNotEmpty) 'file_id': fileId,
  if (fileName.isNotEmpty) 'file_name': fileName,
  'status': status,
  'text': text,
  'lang': status == 'ready' ? lang : '',
  'confidence': status == 'ready' ? 0.97 : null,
  'duration_seconds': duration,
  'segments': [
    for (final s in segments) {'start': s.$1, 'end': s.$2, 'text': s.$3},
  ],
  'job_id': jobId,
  'error_code': errorCode,
  'language': language,
  'requested_at': requestedAt,
  'completed_at': completedAt ?? (status == 'ready' || status == 'failed' ? '2026-11-23T09:12:40Z' : null),
  'retry_after': status == 'queued' || status == 'processing' ? 5 : null,
};

/// Uzun suhbat matni (namuna).
const wsSampleText =
    "Assalomu alaykum, Dilnoza opa. Shartnoma loyihasini ko'rib chiqdim. Ikkinchi bandda ijara muddati "
    "bir yil deb yozilgan, lekin og'zaki kelishuvda uch yil degan edik. Buni tuzatish kerak. Uchinchi bandda "
    "to'lov har oyning beshinchi sanasigacha qilinadi. Kechiksa, har bir kun uchun nol butun bir foiz penya "
    'hisoblanadi. Bu mijoz uchun og\'ir emasmi?\n\n'
    "Yo'q, mijoz bunga rozi. Faqat penyaning umumiy miqdori qarz summasining o'n foizidan oshmasin deb "
    "yozib qo'yaylik. Yana bir narsa: ijara obyektini topshirish dalolatnomasi alohida ilova bo'lsin.";

/// Namuna bo'laklar (§4.1 `segments`).
const wsSampleSegments = <(double, double, String)>[
  (0, 4.2, 'Assalomu alaykum, Dilnoza opa.'),
  (4.2, 9.8, "Shartnoma loyihasini ko'rib chiqdim."),
  (9.8, 21.5, "Ikkinchi bandda ijara muddati bir yil deb yozilgan, lekin og'zaki kelishuvda uch yil degan edik."),
  (21.5, 24.0, 'Buni tuzatish kerak.'),
  (24.0, 38.6, "Uchinchi bandda to'lov har oyning beshinchi sanasigacha qilinadi."),
  (38.6, 52.3, "Kechiksa, har bir kun uchun nol butun bir foiz penya hisoblanadi. Bu mijoz uchun og'ir emasmi?"),
  (52.3, 71.0, "Yo'q, mijoz bunga rozi. Faqat penyaning umumiy miqdori qarz summasining o'n foizidan oshmasin."),
  (71.0, 84.4, "Yana bir narsa: ijara obyektini topshirish dalolatnomasi alohida ilova bo'lsin."),
];

/// Daraxt: namuna papkalar va fayllar + yozuvlar turli holatlarda: eng
/// yuqori darajada yoki ([folder] berilsa) "Qo'ng'iroq yozuvlari" papkasida.
Map<String, dynamic> wsSttTreeJson({List<Map<String, dynamic>>? audio, String folder = ''}) {
  final base = wsPreviewTreeJson();
  return {
    ...base,
    'folders': [...(base['folders'] as List), if (folder.isNotEmpty) wsFolderJson(folder, "Qo'ng'iroq yozuvlari")],
    'files': [...(base['files'] as List), ...(audio ?? wsSttAudioFiles(folder: folder))],
  };
}

/// Yozuvlar: so'ralmagan, navbatda, o'girilmoqda, tayyor, xato, video ([folder] — papkasi).
List<Map<String, dynamic>> wsSttAudioFiles({String folder = ''}) => [
  wsAudioJson('a-new', "Mijoz bilan qo'ng'iroq 21-noyabr.m4a", folder: folder, created: '2026-11-23T07:40:00Z'),
  wsAudioJson(
    'a-queued',
    'Sud majlisi yozuvi.mp3',
    folder: folder,
    created: '2026-11-22T15:00:00Z',
    transcript: wsTranscriptJson(status: 'queued', jobId: 'j-q'),
  ),
  wsAudioJson(
    'a-proc',
    'Guvoh suhbati.amr',
    folder: folder,
    size: 900 * 1024,
    created: '2026-11-22T12:10:00Z',
    transcript: wsTranscriptJson(status: 'processing', jobId: 'j-p'),
  ),
  wsAudioJson(
    'a-ready',
    'Ijara shartnomasi muhokamasi.m4a',
    folder: folder,
    created: '2026-11-21T10:00:00Z',
    transcript: wsTranscriptJson(status: 'ready', jobId: 'j-r', duration: 84.4),
  ),
  wsAudioJson(
    'a-failed',
    'Ovozli xabar (buzilgan).ogg',
    folder: folder,
    size: 120 * 1024,
    created: '2026-11-20T18:30:00Z',
    transcript: wsTranscriptJson(status: 'failed', jobId: 'j-f', errorCode: 'stt_audio_unreadable'),
  ),
  wsAudioJson(
    'a-video',
    'Dalolatnoma videosi.mov',
    folder: folder,
    size: 48 * 1024 * 1024,
    created: '2026-11-19T09:00:00Z',
  ),
];

/// Fayllar va matn yo'llari. [transcripts] — `GET …/transcript` javoblari
/// (fayl ID → JSON); [transcribe] — `POST /workspace/files/transcribe` javobi.
WsFakeApi wsSttApi({
  Map<String, dynamic>? tree,
  Map<String, Object? Function()>? transcripts,
  Object? Function(Object? body)? transcribe,
}) {
  final api = wsPreviewApi(tree: tree ?? wsSttTreeJson());
  for (final e in (transcripts ?? wsSttDefaultTranscripts()).entries) {
    api.routes['GET /workspace/files/${e.key}/transcript'] = (_, _) => e.value();
  }
  api.routes['POST /workspace/files/transcribe'] = (body, _) {
    final custom = transcribe;
    if (custom != null) return custom(body);
    final ids = strList(dict(body)['file_ids']);
    return {
      'items': [
        for (final id in ids)
          {
            ...wsTranscriptJson(
              fileId: id,
              status: 'queued',
              jobId: 'j-new-$id',
              language: '${dict(body)['language']}',
              requestedAt: DateTime.now().toUtc().toIso8601String(),
            ),
            'source_type': 'workspace_file',
            'source_id': id,
          },
      ],
      'queued': ids.length,
    };
  };
  api.routes['POST /workspace/files/a-ready/signed-url'] = (_, _) => {
    'relative_url': '/workspace/files/a-ready/download?token=t-1',
    'expires_in_seconds': 900,
  };
  api.routes['DOWNLOAD /workspace/files/a-ready/download'] = (_, _) => DownloadedFile(
    bytes: Uint8List.fromList(List<int>.filled(64, 0)),
    fileName: 'yozuv.m4a',
    contentType: 'audio/mp4',
  );
  return api;
}

/// Standart `GET …/transcript` javoblari (daraxtdagi holatlar bilan bir xil).
Map<String, Object? Function()> wsSttDefaultTranscripts() => {
  'a-new': () => wsTranscriptJson(fileId: 'a-new', status: 'not_requested', jobId: ''),
  'a-queued': () => wsTranscriptJson(fileId: 'a-queued', status: 'queued', jobId: 'j-q'),
  'a-proc': () => wsTranscriptJson(fileId: 'a-proc', status: 'processing', jobId: 'j-p'),
  'a-ready': () => wsTranscriptJson(
    fileId: 'a-ready',
    fileName: 'Ijara shartnomasi muhokamasi.m4a',
    status: 'ready',
    jobId: 'j-r',
    text: wsSampleText,
    duration: 84.4,
    segments: wsSampleSegments,
  ),
  'a-failed': () =>
      wsTranscriptJson(fileId: 'a-failed', status: 'failed', jobId: 'j-f', errorCode: 'stt_audio_unreadable'),
};

/// Matnga o'girish ko'rinishlari va testlari uchun override'lar.
List<Override> wsSttOverrides({
  WsFakeApi? api,
  WsFakePicker? picker,
  WsSttSession Function()? session,
  WsSttSocket? socket,
  MemoryWsSttJobStore? store,
  VoiceNotePlatform? player,
}) {
  final a = api ?? wsSttApi();
  return [
    ...workspacePreviewOverrides(api: a, picker: picker),
    sessionProvider.overrideWith(session ?? WsSttSession.new),
    userSocketProvider.overrideWithValue(socket ?? WsSttSocket(a)),
    wsSttJobStoreProvider.overrideWithValue(store ?? MemoryWsSttJobStore()),
    voiceNotePlatformProvider.overrideWithValue(player ?? WsFakeVoicePlatform()),
  ];
}

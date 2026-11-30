import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/quality_complaint.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_livekit_url.dart';

final urgentRepositoryProvider = Provider<UrgentRepository>(
  (ref) => UrgentRepository(UrgentApi(ref.read(apiClientProvider))),
);

/// Fayl havolasining backend yo'li (Bearer bilan yuklash uchun).
typedef BackendPath = ({String path, Map<String, dynamic>? query});

/// Tezkor advokat: JSON → modellar va xato kodlari.
class UrgentRepository {
  const UrgentRepository(this._api);

  final UrgentApi _api;

  Future<UrgentCatalog> catalog() async => UrgentCatalog.fromJson(await _api.catalog());

  /// Modul yoqilmagan backend (404/405/501) — bo'sh ro'yxat.
  Future<List<UrgentRequest>> mine() async {
    try {
      final body = await _api.mine();
      return mapList(listFrom(body, const ['items', 'data', 'requests']), UrgentRequest.fromJson);
    } on ApiError catch (e) {
      if (e.status == 404 || e.status == 405 || e.status == 501) return const [];
      rethrow;
    }
  }

  Future<UrgentRequest> request(String id) async => UrgentRequest.fromJson(dict(await _api.request(id)));

  /// Bekor qiladi va yangilangan yozuvni qaytaradi. Javobda yozuv bo'lmasa
  /// (`{ok}` yoki boshqa shakl), u qayta o'qiladi; o'qib bo'lmasa ham bekor
  /// qilish muvaffaqiyatli (ro'yxat keyin yangilanadi).
  Future<UrgentRequest> cancel(String id, String reason) async {
    final body = dict(await _api.cancel(id, reason));
    final nested = dict(pick(body, const ['request', 'item', 'data']));
    final record = UrgentRequest.fromJson(nested.isNotEmpty ? nested : body);
    if (record.id == id && record.status.isNotEmpty) return record;
    try {
      return await request(id);
    } on ApiError {
      return record;
    }
  }

  /// 409 `urgent_request_not_cancellable` — so'rov endi bekor qilinmaydi
  /// (advokat olgan yoki yakunlangan).
  static bool isNotCancellable(Object? e) =>
      e is ApiError && e.status == 409 && e.errorCode == 'urgent_request_not_cancellable';

  /// `{rating, comment, complaint?}`. Shikoyat faqat bo'sh bo'lmasa yuboriladi.
  Future<QualityComplaint?> rate(String id, {required int rating, String comment = '', String complaint = ''}) async {
    final body = <String, dynamic>{'rating': rating, 'comment': comment.trim()};
    if (complaint.trim().isNotEmpty) body['complaint'] = complaint.trim();
    return QualityComplaint.fromJson(dict(await _api.rate(id, body))['quality_complaint']);
  }

  /// Uchrashuvga qo'shilish: operator uchrashuvida qatnashchi, o'z
  /// express/YTH qo'ng'irog'ida chaqiruvchi ([UrgentRequest.joinsAsCaller]).
  Future<CallSession> joinMeeting(UrgentRequest r, {required String title}) async {
    final creds = dict(await _api.joinToken(r.secureChatRoomId, r.callId));
    return meetingSession(creds, r, title: title);
  }

  /// Mavjud qo'ng'iroq uchun o'z LiveKit tokenim:
  /// `GET /secure-chats/{room}/calls/{call}/join-token`. Web `CallRoom` buni
  /// `call_session` da token bo'lmaganda ham qiladi (chaqiruvchi uchun ham).
  Future<CallSession> joinCall({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async {
    final creds = dict(await _api.joinToken(roomId, callId));
    return joinSession(creds, roomId: roomId, callId: callId, callType: callType, title: title, isCaller: isCaller);
  }

  /// join-token javobi → [CallSession]. Express/YTH audio
  /// (`payload.call_channel == audio`), qolgani video. Mijozning o'z
  /// express/YTH qo'ng'irog'ida — chaqiruvchi (tugatish `.../end`).
  static CallSession meetingSession(Map<String, dynamic> creds, UrgentRequest r, {String title = ''}) => joinSession(
    creds,
    roomId: r.secureChatRoomId,
    callId: r.callId,
    callType: r.joinsAsAudio ? UrgentChannels.audio : UrgentChannels.video,
    title: title,
    isCaller: r.joinsAsCaller,
  );

  /// join-token javobi (`livekit_url|url`, `livekit_token|token`,
  /// `livekit_room|room`) → [CallSession]. Web `getCallJoinToken` tartibi:
  /// `livekit_*` avval, keyin qisqa nom.
  static CallSession joinSession(
    Map<String, dynamic> creds, {
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) => CallSession.fromJson(
    {
      ...creds,
      'url': urgentLivekitUrl(pick(creds, const ['livekit_url', 'url'])),
      'token': pick(creds, const ['livekit_token', 'token']),
      'room': pick(creds, const ['livekit_room', 'room']),
      'id': callId,
      'room_id': roomId,
      'call_type': callType,
    },
    title: title,
    isCaller: isCaller,
  );

  /// Faylni Bearer bilan yuklaydi. Havola backend domenida bo'lmasa null
  /// (token begona domenga yuborilmaydi).
  Future<DownloadedFile?> download(UrgentAttachment a) async {
    final target = backendPathOf(a.url);
    if (target == null) return null;
    return _api.download(target.path, query: target.query);
  }

  /// Nisbiy havola yoki API domenidagi to'liq havola → yo'l; boshqasi null.
  static BackendPath? backendPathOf(String url, {String apiBase = Env.apiBase}) {
    final raw = url.trim();
    if (raw.isEmpty) return null;
    final u = Uri.tryParse(raw);
    if (u == null) return null;
    Map<String, dynamic>? query(Uri x) =>
        x.queryParameters.isEmpty ? null : Map<String, dynamic>.from(x.queryParameters);
    if (!u.hasScheme && u.host.isEmpty) {
      final path = u.path.startsWith('/') ? u.path : '/${u.path}';
      return (path: path, query: query(u));
    }
    final base = Uri.tryParse(apiBase);
    if (base == null) return null;
    final sameOrigin =
        u.scheme.toLowerCase() == base.scheme.toLowerCase() &&
        u.host.toLowerCase() == base.host.toLowerCase() &&
        u.port == base.port;
    if (!sameOrigin) return null;
    return (path: u.path.isEmpty ? '/' : u.path, query: query(u));
  }

  // ── Xato kodlari ───────────────────────────────────────────────────

  static final _closedRe = RegExp(r'rating_window_closed|already|expired', caseSensitive: false);

  /// Baholash oynasi yopiq (409): muddati o'tgan, allaqachon baholangan yoki
  /// hali ochilmagan. Bu xato emas, holat.
  static bool isRatingClosed(Object? e) {
    if (e is! ApiError || e.status != 409) return false;
    final code = e.errorCode;
    return code.isEmpty || _closedRe.hasMatch(code);
  }

  /// `expired` | `submitted` | `not_ready` ('' — noma'lum).
  static String ratingClosedReason(Object? e) => e is ApiError ? str(dict(e.data['detail'])['reason']).trim() : '';
}

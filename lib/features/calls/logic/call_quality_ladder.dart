import 'dart:math' as math;

import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';

/// Sifat zinapoyasining bir qadami: [profile] bo'lsa — kamera shu
/// pog'onada; null — "faqat ovoz" (kamera vaqtincha o'chadi, mikrofon qoladi).
class QualityMove {
  const QualityMove(this.rung, [this.profile]);

  /// `audio_only` | `low` | `medium` | `high`.
  final String rung;
  final CallVideoProfile? profile;

  bool get audioOnly => profile == null;
}

/// Moslashuvchan sifat (backend `quality_policy.connection_quality_actions`,
/// web `CallRoom.tsx` `onQuality` / `applyProfile`) — sof mantiq, LiveKit'siz.
///
/// Faqat O'Z aloqam bahosi ([onQuality]: `excellent` | `good` | `poor` |
/// `lost`) hisobga olinadi: boshqalarniki o'z yuklashi haqida. Qoidalar:
/// - siyosat yo'q, `connection_hints.auto_quality == false`,
///   `user_visible_quality_prompt == true` yoki `mode` "adaptive" emas — hech
///   narsa qilinmaydi;
/// - pog'onalar kuchsizdan kuchliga: `audio_only` < `low` < `medium` <
///   `high`; yuqoriga — faqat `auto_upgrade`, pastga — faqat
///   `auto_downgrade`; "faqat ovoz"ga — faqat `audio_only_fallback`;
/// - `camera_allowed == false` yoki video yopiq siyosat — "faqat ovoz".
///
/// Boshlanishi: video qo'ng'iroqda `start_profile` (`low`), audioda
/// `audio_only` — birinchi baho yo'nalishni to'g'ri aniqlaydi.
class CallQualityLadder {
  CallQualityLadder({CallQuality? policy, this.autoQuality = true}) : _policy = policy {
    rung = _startOf(policy);
  }

  CallQuality? _policy;

  /// `connection_hints.auto_quality` (false — zinapoya yurmaydi).
  bool autoQuality;

  /// Joriy pog'ona.
  late String rung;

  static const rungs = ['audio_only', 'low', 'medium', 'high'];

  CallQuality? get policy => _policy;

  /// Pog'onaning tartibi (noma'lum — -1).
  static int rankOf(String name) => rungs.indexOf(name);

  static String _startOf(CallQuality? p) {
    if (p == null || !p.videoEnabled) return 'audio_only';
    final s = p.startProfile;
    return rankOf(s) > 0 ? s : 'low';
  }

  /// Yangi siyosat (ulanishda yo'q edi — `GET call` dan keldi, yoki audio
  /// qo'ng'iroq videoga o'tdi). Pog'ona saqlanadi; avval siyosat bo'lmagan
  /// yoki video yopiq bo'lgan bo'lsa — yangisining boshlanishidan.
  void adopt(CallQuality? next) {
    if (next == null) return;
    final old = _policy;
    _policy = next;
    if (old == null || (!old.videoEnabled && next.videoEnabled && rung == 'audio_only')) rung = _startOf(next);
  }

  /// O'z aloqam bahosi o'zgardi. null — hech narsa qilinmaydi.
  QualityMove? onQuality(String rating) {
    final p = _policy;
    if (p == null || !autoQuality || p.userVisibleQualityPrompt) return null;
    if (p.mode.isNotEmpty && p.mode != 'adaptive') return null;
    final act = p.actions[rating.trim().toLowerCase()];
    if (act == null) return null;
    final target = act.profile;
    final up = rankOf(target) > rankOf(rung);
    if (up ? !p.autoUpgrade : !p.autoDowngrade) return null;
    if (!p.audioOnlyFallback && target == 'audio_only') return null;
    if (!act.cameraAllowed || target == 'audio_only' || !p.videoEnabled) {
      rung = 'audio_only';
      return const QualityMove('audio_only');
    }
    final prof = p.profiles[target];
    if (prof == null || !prof.isUsable) return null;
    rung = target;
    return QualityMove(target, prof);
  }

  /// Yangi (yoki qayta yoqilgan) kamera uchun profil: joriy video pog'onasi,
  /// "faqat ovoz"da yoki noma'lumda — boshlang'ich (`low`).
  CallVideoProfile? get cameraProfile {
    final p = _policy;
    if (p == null) return null;
    final own = p.profiles[rung];
    return own != null && own.isUsable ? own : p.startVideo;
  }

  /// [cameraProfile] qaysi pog'onaniki ('' — siyosat yo'q).
  String get cameraRung {
    final p = _policy;
    if (p == null) return '';
    final own = p.profiles[rung];
    if (own != null && own.isUsable) return rung;
    return p.profiles.containsKey(p.startProfile) ? p.startProfile : 'low';
  }

  /// Yangi ulanish (qayta urinish) — aloqa bahosi noma'lum, boshlanish pog'onasi.
  void reset() => rung = _startOf(_policy);

  // ── LiveKit sozlamalari (siyosatdan) ───────────────────────────────

  /// Ilova biladigan va telefonda apparat qo'llaydigan kodeklar. Backend
  /// boshqa nom yuborsa — `vp8` (web: noma'lum nom e'lon qilinmaydi).
  static const _codecs = {'vp8', 'h264'};

  static String videoCodecOf(String name) {
    final c = name.trim().toLowerCase();
    return _codecs.contains(c) ? c : 'vp8';
  }

  /// Profil → LiveKit video parametrlari (o'lcham va bitreyt chegarasi).
  static lk.VideoParameters paramsOf(CallVideoProfile p) =>
      lk.VideoParameters(dimensions: lk.VideoDimensions(p.width, p.height), encoding: encodingOf(p));

  /// Profilning bitreyt chegarasi (0 — chegara yo'q).
  static lk.VideoEncoding? encodingOf(CallVideoProfile? p) => p != null && p.maxBitrate > 0
      ? lk.VideoEncoding(maxBitrate: p.maxBitrate, maxFramerate: p.fps > 0 ? p.fps : 15)
      : null;

  /// Xona sozlamalari. Siyosat bo'lmasa — avvalgidek (adaptiveStream va
  /// dynacast yoqiq, kamera). Siyosat bilan (web `roomOptionsFor`):
  /// `recommended_room_options`, `audio_capture_defaults` (aks-sado, shovqin,
  /// ovoz balandligi), `publish_defaults` (simulcast, kodek, zaxira kodek,
  /// DTX, RED), mikrofon bitreyti (`audio_only.audio_bitrate`), kamera
  /// boshlang'ich pog'onasi chegarasi va ekran ulashish byudjeti.
  static lk.RoomOptions roomOptions(CallQuality? q, lk.CameraCaptureOptions camera) {
    if (q == null) {
      return lk.RoomOptions(adaptiveStream: true, dynacast: true, defaultCameraCaptureOptions: camera);
    }
    final ss = q.screenShare;
    return lk.RoomOptions(
      adaptiveStream: q.adaptiveStream,
      dynacast: q.dynacast,
      stopLocalTrackOnUnpublish: q.stopLocalTrackOnUnpublish,
      defaultCameraCaptureOptions: camera,
      defaultAudioCaptureOptions: lk.AudioCaptureOptions(
        echoCancellation: q.audioCapture.echoCancellation,
        noiseSuppression: q.audioCapture.noiseSuppression,
        autoGainControl: q.audioCapture.autoGainControl,
      ),
      defaultAudioPublishOptions: lk.AudioPublishOptions(
        dtx: q.publish.dtx,
        red: q.publish.red,
        encoding: q.audioOnlyBitrate > 0 ? lk.AudioEncoding(maxBitrate: q.audioOnlyBitrate) : null,
      ),
      defaultVideoPublishOptions: lk.VideoPublishOptions(
        simulcast: q.publish.simulcast,
        videoCodec: videoCodecOf(q.publish.videoCodec),
        backupVideoCodec: lk.BackupVideoCodec(enabled: q.publish.backupCodec),
        videoEncoding: encodingOf(q.startVideo),
        screenShareEncoding: ss != null && ss.maxBitrate > 0
            ? lk.VideoEncoding(maxBitrate: ss.maxBitrate, maxFramerate: ss.fps > 0 ? ss.fps : 5)
            : null,
      ),
    );
  }

  /// Simulcast qatlamlari bitreytini [ceiling] ga bo'lib beradi — maydoniga
  /// mutanosib (web `capSender`): `restartTrack` faqat kamerani almashtiradi,
  /// kodlovchi esa avvalgi chegarada qoladi. Xato — e'tiborsiz (keyingi
  /// pog'ona almashuvi qo'llaydi).
  static Future<void> capSender(lk.LocalVideoTrack? track, int ceiling, {int fps = 0}) async {
    final sender = track?.sender;
    if (sender == null || ceiling <= 0) return;
    try {
      final params = sender.parameters;
      final encodings = params.encodings;
      if (encodings == null || encodings.isEmpty) return;
      double area(double? scale) {
        final s = scale != null && scale > 1 ? scale : 1.0;
        return 1 / (s * s);
      }

      final total = encodings.fold<double>(0, (sum, e) => sum + area(e.scaleResolutionDownBy));
      for (final e in encodings) {
        e.maxBitrate = math.max(1, (ceiling * area(e.scaleResolutionDownBy) / (total > 0 ? total : 1)).round());
        if (fps > 0) e.maxFramerate = fps;
      }
      await sender.setParameters(params);
    } catch (_) {
      // Muzokara paytida rad etiladi — keyingi almashuv qo'llaydi.
    }
  }
}

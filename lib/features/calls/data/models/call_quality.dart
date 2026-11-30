import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Video profili (`quality_policy.profiles.low|medium|high`).
class CallVideoProfile {
  const CallVideoProfile({required this.width, required this.height, required this.fps, required this.maxBitrate});

  final int width;
  final int height;
  final int fps;
  final int maxBitrate;

  bool get isUsable => width > 0 && height > 0;

  factory CallVideoProfile.fromJson(Map<String, dynamic> j) => CallVideoProfile(
    width: intOf(j['width']),
    height: intOf(j['height']),
    fps: intOf(j['fps']),
    maxBitrate: intOf(j['max_bitrate']),
  );
}

/// Ekran ulashish byudjeti (`profiles.screen_share`): kadr soni va bitreyt.
class CallScreenShareProfile {
  const CallScreenShareProfile({this.fps = 5, this.maxBitrate = 500000});

  final int fps;
  final int maxBitrate;

  factory CallScreenShareProfile.fromJson(Map<String, dynamic> j) => CallScreenShareProfile(
    fps: j.containsKey('fps') ? intOf(j['fps']) : 5,
    maxBitrate: j.containsKey('max_bitrate') ? intOf(j['max_bitrate']) : 500000,
  );
}

/// Aloqa sifati bahosiga javob (`connection_quality_actions.<baho>`): qaysi
/// pog'onaga o'tish va kamera ruxsat etiladimi.
class CallQualityAction {
  const CallQualityAction({required this.profile, required this.cameraAllowed});

  /// `audio_only` | `low` | `medium` | `high`.
  final String profile;
  final bool cameraAllowed;

  factory CallQualityAction.fromJson(Map<String, dynamic> j) =>
      CallQualityAction(profile: str(j['profile']).trim().toLowerCase(), cameraAllowed: j['camera_allowed'] == true);
}

/// Mikrofon yozish sozlamalari (`audio_capture_defaults`).
class CallAudioCapture {
  const CallAudioCapture({this.echoCancellation = true, this.noiseSuppression = true, this.autoGainControl = true});

  final bool echoCancellation;
  final bool noiseSuppression;
  final bool autoGainControl;

  factory CallAudioCapture.fromJson(Map<String, dynamic> j) => CallAudioCapture(
    echoCancellation: j['echoCancellation'] != false,
    noiseSuppression: j['noiseSuppression'] != false,
    autoGainControl: j['autoGainControl'] != false,
  );
}

/// E'lon qilish sozlamalari (`publish_defaults`).
class CallPublishDefaults {
  const CallPublishDefaults({
    this.simulcast = true,
    this.videoCodec = 'vp8',
    this.backupCodec = true,
    this.dtx = true,
    this.red = true,
  });

  final bool simulcast;

  /// Backend erkin matn yuboradi — ilova faqat bilgan kodekni oladi
  /// (`CallQualityLadder.videoCodecOf`), aks holda `vp8`.
  final String videoCodec;
  final bool backupCodec;
  final bool dtx;
  final bool red;

  factory CallPublishDefaults.fromJson(Map<String, dynamic> j) => CallPublishDefaults(
    simulcast: j['simulcast'] != false,
    videoCodec: (strOrNull(j['videoCodec']) ?? 'vp8').trim().toLowerCase(),
    backupCodec: j['backupCodec'] != false,
    dtx: j['dtx'] != false,
    red: j['red'] != false,
  );
}

/// Ulanish izohlari (`connection_hints`) — ilova faqat `auto_quality` ni
/// o'qiydi: false bo'lsa sifat zinapoyasi umuman yurmaydi.
class CallConnectionHints {
  const CallConnectionHints({this.autoQuality = true});

  final bool autoQuality;

  /// Map bo'lmasa null (izoh yo'q — zinapoya yuradi).
  static CallConnectionHints? fromJson(Object? v) {
    if (v is! Map) return null;
    return CallConnectionHints(autoQuality: dict(v)['auto_quality'] != false);
  }
}

/// Backend qo'ng'iroq sifat siyosati (`quality_policy`), ilova ishlatadigan
/// qismi. Standartlar hujjatdagi xatti-harakatni beradi.
///
/// Web: `normQuality` (`lib/services/backend.ts`). Asosiysi `video_enabled`:
/// express/YTH qo'ng'irog'i nomida video bo'lsa ham audio ochiladi va
/// kamera e'lon qilinmaydi. Moslashuvchan sifat (2026-11-23, w2):
/// [actions] — o'z aloqa sifati bahosiga ko'ra pog'ona; [autoUpgrade] /
/// [autoDowngrade] — qaysi yo'nalishda yurish mumkin; [audioOnlyFallback]
/// — "faqat ovoz"ga tushish ruxsati; [audioCapture] va [publish] — xona
/// sozlamalari.
class CallQuality {
  const CallQuality({
    required this.mode,
    required this.videoEnabled,
    required this.startProfile,
    required this.adaptiveStream,
    required this.dynacast,
    required this.profiles,
    this.stopLocalTrackOnUnpublish = true,
    this.userVisibleQualityPrompt = false,
    this.audioPriority = true,
    this.autoDowngrade = true,
    this.autoUpgrade = true,
    this.audioOnlyFallback = true,
    this.audioCapture = const CallAudioCapture(),
    this.publish = const CallPublishDefaults(),
    this.audioOnlyBitrate = 24000,
    this.screenShare,
    this.actions = const {},
  });

  final String mode;
  final bool videoEnabled;

  /// Kamera boshlanadigan profil (`low`).
  final String startProfile;
  final bool adaptiveStream;
  final bool dynacast;
  final bool stopLocalTrackOnUnpublish;
  final Map<String, CallVideoProfile> profiles;

  /// Production'da doim false: ilova sifatni so'ramasdan almashtiradi. true
  /// bo'lsa ("avval so'rang") — ilovada so'rash oynasi yo'q, zinapoya yurmaydi
  /// (web kabi).
  final bool userVisibleQualityPrompt;

  /// Ovoz ustun: aloqa yomonlashsa avval kamera ketadi, mikrofon — oxirgi.
  final bool audioPriority;
  final bool autoDowngrade;
  final bool autoUpgrade;
  final bool audioOnlyFallback;
  final CallAudioCapture audioCapture;
  final CallPublishDefaults publish;

  /// Mikrofon bitreyti (`profiles.audio_only.audio_bitrate`, standart 24 000).
  final int audioOnlyBitrate;
  final CallScreenShareProfile? screenShare;

  /// Aloqa sifati bahosi (`excellent` | `good` | `poor` | `lost`) → amal.
  final Map<String, CallQualityAction> actions;

  /// Boshlang'ich kamera profili (bo'lmasa `low`).
  CallVideoProfile? get startVideo => profiles[startProfile] ?? profiles['low'];

  /// Shu siyosat, lekin video ruxsat etilgan — audio qo'ng'iroq videoga
  /// o'tganda (web `promoteToVideo`: boshqa hech narsa o'zgarmaydi).
  CallQuality withVideo() => videoEnabled
      ? this
      : CallQuality(
          mode: mode,
          videoEnabled: true,
          startProfile: startProfile == 'audio_only' ? 'low' : startProfile,
          adaptiveStream: adaptiveStream,
          dynacast: dynacast,
          profiles: profiles,
          stopLocalTrackOnUnpublish: stopLocalTrackOnUnpublish,
          userVisibleQualityPrompt: userVisibleQualityPrompt,
          audioPriority: audioPriority,
          autoDowngrade: autoDowngrade,
          autoUpgrade: autoUpgrade,
          audioOnlyFallback: audioOnlyFallback,
          audioCapture: audioCapture,
          publish: publish,
          audioOnlyBitrate: audioOnlyBitrate,
          screenShare: screenShare,
          actions: actions,
        );

  /// Map bo'lmasa null (eski backend — siyosat yo'q).
  static CallQuality? fromJson(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final room = dict(d['recommended_room_options']);
    final pr = dict(d['profiles']);
    final profiles = <String, CallVideoProfile>{
      for (final k in const ['low', 'medium', 'high'])
        if (pr[k] is Map) k: CallVideoProfile.fromJson(dict(pr[k])),
    };
    final audioOnly = dict(pr['audio_only']);
    final acts = dict(d['connection_quality_actions']);
    return CallQuality(
      mode: strOrNull(d['mode']) ?? 'adaptive',
      videoEnabled: d['video_enabled'] != false,
      startProfile: strOrNull(d['start_profile']) ?? 'low',
      adaptiveStream: room['adaptiveStream'] != false,
      dynacast: room['dynacast'] != false,
      stopLocalTrackOnUnpublish: room['stopLocalTrackOnUnpublish'] != false,
      profiles: profiles,
      userVisibleQualityPrompt: d['user_visible_quality_prompt'] == true,
      audioPriority: d['audio_priority'] != false,
      autoDowngrade: d['auto_downgrade'] != false,
      autoUpgrade: d['auto_upgrade'] != false,
      audioOnlyFallback: d['audio_only_fallback'] != false,
      audioCapture: CallAudioCapture.fromJson(dict(d['audio_capture_defaults'])),
      publish: CallPublishDefaults.fromJson(dict(d['publish_defaults'])),
      audioOnlyBitrate: audioOnly.containsKey('audio_bitrate') ? intOf(audioOnly['audio_bitrate']) : 24000,
      screenShare: pr['screen_share'] is Map ? CallScreenShareProfile.fromJson(dict(pr['screen_share'])) : null,
      actions: {
        for (final e in acts.entries)
          if (e.value is Map) e.key.trim().toLowerCase(): CallQualityAction.fromJson(dict(e.value)),
      },
    );
  }
}

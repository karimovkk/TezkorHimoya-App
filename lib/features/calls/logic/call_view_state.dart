import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';

/// Qo'ng'iroq bosqichi.
enum CallPhase {
  /// LiveKit xonasiga ulanmoqda.
  connecting,

  /// Ulandik, boshqa ishtirokchi hali yo'q (chaqiruvchi uchun "Chaqirilmoqda").
  waiting,

  /// Suhbat davom etmoqda.
  live,

  /// Aloqa uzildi, LiveKit qayta ulanmoqda.
  reconnecting,

  /// Tugadi (men tugatdim, boshqa tomon tugatdi yoki aloqa yo'qoldi).
  ended,

  /// Ulanib bo'lmadi yoki aloqa uzilib qoldi ([CallViewState.dropped]) —
  /// "Qayta urinish" (yangi join-token bilan).
  failed,
}

/// Qo'ng'iroq nega tugadi ([CallViewState.endReason], faqat [CallPhase.ended] da).
enum CallEndReason {
  /// Men tugatdim ("Tugatish" yoki bildirishnomadagi tugma).
  hungUp,

  /// Suhbatdosh tugatdi yoki qo'ng'iroq backendda yopildi.
  remoteEnded,

  /// Chaqiruvchi: 60 s (`RingRules.ringTimeout`) hech kim javob bermadi —
  /// "Javob bermadi" (ikki kishilik qo'ng'iroqni backend o'zi tugatadi:
  /// suhbatdosh `missed`; zaxira — `POST .../end`).
  noAnswer,

  /// Chaqiruvchi: yagona taklif qilingan rad etdi — "Rad etildi".
  declined,

  /// Tashkilotchi meni chiqardi.
  removed,

  /// Shu hisob boshqa joyda chiqdi yoki boshqa qurilmadan kirdi.
  elsewhere,

  /// Hamma chiqib ketdi (bo'sh xona).
  empty,

  /// Vaqt chegarasi tugadi (backend `auto_ended`).
  timeLimit,
}

/// Ekrandagi boshqa ishtirokchi.
class CallPeer {
  const CallPeer({
    required this.identity,
    required this.name,
    required this.speaking,
    required this.micMuted,
    this.video,
    this.screen,
  });

  /// LiveKit identity = backend `user_id`.
  final String identity;

  /// Ism ('' — noma'lum, ekranda "Kimdir").
  final String name;
  final bool speaking;
  final bool micMuted;

  /// Ko'rsatiladigan video (kamera, bo'lmasa ekran ulashish).
  final lk.VideoTrack? video;

  /// Ulashilayotgan ekran (null — ulashmayapti). Alohida sahnada
  /// ko'rsatiladi (`CallScreenShareStage`).
  final lk.VideoTrack? screen;

  /// Faqat kamera ([video] ekran ulashishning o'zi bo'lsa — null).
  lk.VideoTrack? get camera => video != null && !identical(video, screen) ? video : null;
}

/// Bir necha kishilik video sahnasi ko'rinishi (web `layout: grid | speaker`).
enum CallLayout {
  /// Hamma bir xil katakda.
  grid,

  /// Bittasi katta (mahkamlangan, gapirayotgan yoki birinchi), qolganlari
  /// pastdagi qatorda.
  speaker,
}

/// Mahkamlangan plitka: ishtirokchi ([screen] — uning ulashgan ekrani).
class CallPin {
  const CallPin(this.identity, {this.screen = false});

  final String identity;
  final bool screen;

  @override
  bool operator ==(Object other) => other is CallPin && other.identity == identity && other.screen == screen;

  @override
  int get hashCode => Object.hash(identity, screen);
}

/// Sahnada nima katta ko'rinadi ([pickStage] natijasi).
class CallStagePick {
  const CallStagePick({this.stage, this.share = false, this.strip = const [], this.shares = const []});

  /// Katta plitka egasi (null — panjara).
  final CallPeer? stage;

  /// Katta plitkada [stage] ning ekrani (kamerasi emas).
  final bool share;

  /// Pastki qatordagi ishtirokchilar (kamera yoki avatar).
  final List<CallPeer> strip;

  /// Pastki qatordagi boshqa ekran ulashishlar (katta plitkada emas).
  final List<CallPeer> shares;

  bool get isGrid => stage == null;
}

/// Sahna tanlovi (web `CallRoom.tsx` 2005-2018). Ustuvorlik: mahkamlangan
/// (hali shu yerda bo'lsa; ekran — hali ulashayotgan bo'lsa) > ekran
/// ulashish (birinchi ulashuvchi) > [CallLayout.speaker] da gapirayotgan
/// ([speaker] — oxirgi gapirgan, hali shu yerda bo'lsa) > birinchi
/// ishtirokchi. [CallLayout.grid] da (mahkamlash va ulashish bo'lmasa) —
/// panjara.
///
/// Ekran sahnasida ulashuvchining kamerasi alohida kichik oynada, shuning
/// uchun u pastki qatorga kirmaydi; mahkamlangan odam sahnada bo'lsa, ekran
/// ulashishlar pastki qatorga o'z plitkasi bilan tushadi.
CallStagePick pickStage(List<CallPeer> peers, {CallLayout layout = CallLayout.grid, CallPin? pinned, String? speaker}) {
  CallPeer? find(String? id) {
    if (id == null) return null;
    for (final p in peers) {
      if (p.identity == id) return p;
    }
    return null;
  }

  CallPeer? stage;
  var share = false;
  final pin = pinned;
  if (pin != null) {
    final p = find(pin.identity);
    if (p != null && (!pin.screen || p.screen != null)) {
      stage = p;
      share = pin.screen;
    }
  }
  if (stage == null) {
    for (final p in peers) {
      if (p.screen != null) {
        stage = p;
        share = true;
        break;
      }
    }
  }
  if (stage == null && layout == CallLayout.speaker && peers.isNotEmpty) {
    stage = find(speaker) ?? peers.first;
  }
  final s = stage;
  if (s == null) return CallStagePick(strip: peers);
  return CallStagePick(
    stage: s,
    share: share,
    strip: [
      for (final p in peers)
        if (!identical(p, s)) p,
    ],
    shares: [
      for (final p in peers)
        if (p.screen != null && !(identical(p, s) && share)) p,
    ],
  );
}

/// Qo'ng'iroq ekranining holati.
class CallViewState {
  const CallViewState({
    this.phase = CallPhase.connecting,
    this.videoAllowed = false,
    this.micOn = false,
    this.camOn = false,
    this.camBusy = false,
    this.speakerOn = false,
    this.canSwitchSpeaker = false,
    this.canSwitchCamera = false,
    this.micDenied = false,
    this.camDenied = false,
    this.startedAt,
    this.peers = const [],
    this.localVideo,
    this.emptyLeft,
    this.declinedName,
    this.upgradedToVideo = false,
    this.endedByMe = false,
    this.paused = false,
    this.hostMuted = false,
    this.dropped = false,
    this.endReason,
    this.unanswered = false,
    this.rejected = false,
    this.rec = CallRecState.initial,
    this.videoSuspended = false,
    this.extendedSeq = 0,
  });

  final CallPhase phase;

  /// Siyosat videoga ruxsat beradi (`quality_policy.video_enabled`, bo'lmasa `call_type == video`).
  final bool videoAllowed;
  final bool micOn;
  final bool camOn;
  final bool camBusy;
  final bool speakerOn;
  final bool canSwitchSpeaker;
  final bool canSwitchCamera;

  /// Mikrofon/kamera ruxsati berilmagan (yoki qurilma yo'q).
  final bool micDenied;
  final bool camDenied;

  /// Suhbat boshlangan vaqt (davomiylik hisobi): chaqiruvchida — birinchi
  /// suhbatdosh kelgan payt (jiringlash vaqti sanalmaydi), qabul qiluvchida —
  /// ulanish. Qayta ulanish va "Qayta urinish"da o'zgarmaydi.
  final DateTime? startedAt;
  final List<CallPeer> peers;
  final lk.VideoTrack? localVideo;

  /// Hamma chiqib ketdi — qo'ng'iroq shuncha soniyadan keyin tugaydi.
  final int? emptyLeft;

  /// Qo'ng'iroqni rad etgan ishtirokchi ('' — ismi noma'lum).
  final String? declinedName;

  /// Boshqa ishtirokchi kamerani yoqib, qo'ng'iroq videoga o'tdi.
  final bool upgradedToVideo;

  /// Men tugatdim (ekran darhol yopiladi).
  final bool endedByMe;

  /// Uchrashuv to'xtatilgan: mikrofon va kamera vaqtincha o'chirilgan,
  /// yoqib bo'lmaydi (backend: pauzada LiveKit'ga e'lon qilinmaydi).
  final bool paused;

  /// Tashkilotchi meni ovozsiz qildi — o'zim yoqa olmayman.
  final bool hostMuted;

  /// [CallPhase.failed] ning sababi: suhbat davom etayotgan edi, aloqa
  /// uzilib qoldi (LiveKit urinishlari tugadi), qo'ng'iroq esa hali faol —
  /// qayta ulanish mumkin. false — umuman ulanib bo'lmadi.
  final bool dropped;

  /// Tugash sababi ([CallPhase.ended] da; oldin — null).
  final CallEndReason? endReason;

  /// Chaqiruvchi: 60 s hech kim qo'shilmadi — "Javob bermadi" (gudok
  /// to'xtadi). Uchrashuvda qo'ng'iroq davom etadi; ikki kishilik
  /// qo'ng'iroqda backendning o'z tugatishi kutilmoqda (`CallController.noAnswerGrace`).
  final bool unanswered;

  /// Ikki kishilik qo'ng'iroq chaqiruvchisi: suhbatdosh rad etdi — "Rad
  /// etildi" (2 s — `RingRules.declinedShow` — dan keyin qo'ng'iroq tugaydi).
  final bool rejected;

  /// Uchrashuvni yozib olish (8-band): mening yozuvim, menga kelgan rozilik/
  /// ruxsat so'rovlari, kim yozmoqda, saqlangan yozuv ([CallRecState]).
  final CallRecState rec;

  /// Internet sust: moslashuvchan sifat kamerani vaqtincha o'chirdi ("faqat
  /// ovoz" pog'onasi) — aloqa tiklanganda o'zi qaytadi. Ekranda izoh: «Internet
  /// sust — video vaqtincha o'chirildi». Foydalanuvchi kamerani o'zi bossa —
  /// false (uning tanlovi ustun).
  final bool videoSuspended;

  /// Uchrashuv uzaytirildi (`call.extended`, mazmunsiz ham): har yangi
  /// uzaytirishda bir marta oshadi — ekran ikkala tomonda (tashkilotchi va
  /// to'lagan mijoz) "Uchrashuv uzaytirildi" deydi.
  final int extendedSeq;

  /// Chaqiruvchi javob kutmoqda ("Chaqirilmoqda…", gudok).
  bool get calling => phase == CallPhase.waiting && !unanswered && !rejected;

  bool get isActive => phase == CallPhase.waiting || phase == CallPhase.live || phase == CallPhase.reconnecting;

  /// Kamera tugmasi: video ruxsat etilgan yoki audio qo'ng'iroqni videoga
  /// o'tkazish mumkin (faqat suhbat davomida, web `canUpgradeToVideo`).
  bool get camControl => videoAllowed || phase == CallPhase.live;

  /// Mikrofonni bosish mumkinmi (pauza yoki tashkilotchi o'chirgan bo'lsa yo'q).
  bool get canToggleMic => isActive && !paused && !(hostMuted && !micOn);

  CallViewState copyWith({
    CallPhase? phase,
    bool? videoAllowed,
    bool? micOn,
    bool? camOn,
    bool? camBusy,
    bool? speakerOn,
    bool? canSwitchSpeaker,
    bool? canSwitchCamera,
    bool? micDenied,
    bool? camDenied,
    DateTime? startedAt,
    List<CallPeer>? peers,
    lk.VideoTrack? localVideo,
    bool clearLocalVideo = false,
    int? emptyLeft,
    bool clearEmptyLeft = false,
    String? declinedName,
    bool? upgradedToVideo,
    bool? endedByMe,
    bool? paused,
    bool? hostMuted,
    bool? dropped,
    CallEndReason? endReason,
    bool? unanswered,
    bool? rejected,
    CallRecState? rec,
    bool? videoSuspended,
    int? extendedSeq,
  }) => CallViewState(
    phase: phase ?? this.phase,
    videoAllowed: videoAllowed ?? this.videoAllowed,
    micOn: micOn ?? this.micOn,
    camOn: camOn ?? this.camOn,
    camBusy: camBusy ?? this.camBusy,
    speakerOn: speakerOn ?? this.speakerOn,
    canSwitchSpeaker: canSwitchSpeaker ?? this.canSwitchSpeaker,
    canSwitchCamera: canSwitchCamera ?? this.canSwitchCamera,
    micDenied: micDenied ?? this.micDenied,
    camDenied: camDenied ?? this.camDenied,
    startedAt: startedAt ?? this.startedAt,
    peers: peers ?? this.peers,
    localVideo: clearLocalVideo ? null : (localVideo ?? this.localVideo),
    emptyLeft: clearEmptyLeft ? null : (emptyLeft ?? this.emptyLeft),
    declinedName: declinedName ?? this.declinedName,
    upgradedToVideo: upgradedToVideo ?? this.upgradedToVideo,
    endedByMe: endedByMe ?? this.endedByMe,
    paused: paused ?? this.paused,
    hostMuted: hostMuted ?? this.hostMuted,
    dropped: dropped ?? this.dropped,
    endReason: endReason ?? this.endReason,
    unanswered: unanswered ?? this.unanswered,
    rejected: rejected ?? this.rejected,
    rec: rec ?? this.rec,
    videoSuspended: videoSuspended ?? this.videoSuspended,
    extendedSeq: extendedSeq ?? this.extendedSeq,
  );
}

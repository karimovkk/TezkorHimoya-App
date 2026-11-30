import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_background.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_signal_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_processor.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_data_channel.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_events_bus.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_quality_ladder.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/livekit_rec_room.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_hooks.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';

/// LiveKit qo'ng'iroq boshqaruvi. Argument — qo'ng'iroq sessiyasi.
final callControllerProvider = NotifierProvider.autoDispose.family<CallController, CallViewState, CallSession>(
  CallController.new,
);

/// LiveKit'ning xona va qurilma nuqtalari. Testlarda soxtasi bilan
/// almashtiriladi ([callMediaProvider]) — LiveKit, kamera va tarmoqsiz.
class CallMedia {
  const CallMedia();

  lk.Room createRoom(lk.RoomOptions options) => lk.Room(roomOptions: options);

  bool get canSwitchSpeaker => lk.AudioManager.instance.canSwitchSpeakerphone;

  /// Karnay afzalligi (quloqchin yoki Bluetooth ulangan bo'lsa — ular ustun).
  Future<void> setSpeaker(bool on) => lk.AudioManager.instance.setSpeakerOutputPreferred(on);

  Future<int> cameraCount() async => (await lk.Hardware.instance.videoInputs()).length;

  /// Ovoz hozir quloqchinga (simli, Bluetooth, mashina) ketadimi.
  Future<bool> headsetConnected() async => (await lk.Hardware.instance.audioOutputs()).any(isHeadset);

  /// Audio qurilmalar o'zgardi (quloqchin ulandi yoki uzildi).
  Stream<void> get deviceChanges => lk.Hardware.instance.onDeviceChange.stream;

  /// Ishlab turgan kamerani yangi sifat pog'onasiga o'tkazadi: o'sha e'lon
  /// ichida kamera qayta ochiladi (`restartTrack` — ikkinchi e'lon yo'q,
  /// backend buni "muzokara halqasi" deb belgilamaydi) va kodlovchi chegarasi
  /// yangilanadi (web `applyProfile`: `restartTrack` + `capCamera`).
  Future<void> applyCameraProfile(lk.LocalParticipant lp, lk.CameraCaptureOptions options, CallVideoProfile p) async {
    for (final pub in lp.videoTrackPublications) {
      final track = pub.track;
      if (pub.source != lk.TrackSource.camera || track == null) continue;
      try {
        await track.restartTrack(options);
      } catch (_) {
        // Kamera band — keyingi pog'ona almashuvi yana urinadi.
      }
      await CallQualityLadder.capSender(track, p.maxBitrate, fps: p.fps);
      return;
    }
  }

  /// iOS — joriy ovoz yo'nalishi turi (`AVAudioSession.Port`), Android —
  /// qurilma turi (flutter_webrtc).
  static bool isHeadset(lk.MediaDevice d) => _headsetKinds.contains(d.groupId) || _headsetKinds.contains(d.deviceId);

  static const _headsetKinds = {
    'Headphones',
    'BluetoothA2DPOutput',
    'BluetoothHFP',
    'BluetoothLE',
    'CarAudio',
    'USBAudio',
    'AirPlay',
    'LineOut',
    'HDMI',
    'wired-headset',
    'bluetooth',
  };
}

final callMediaProvider = Provider<CallMedia>((ref) => const CallMedia());

/// Web `components/chat/CallRoom.tsx` asosida (mobil):
/// - `session.url` ga `session.token` bilan ulanadi. Holat (`GET .../calls/{call}`)
///   ulanish bilan bir vaqtda so'raladi va ko'pi bilan [policyWait] kutiladi;
///   mikrofon ulanishdan keyin darhol e'lon qilinadi, kamera kutilmaydi.
///   Ruxsat yo'q bo'lsa qo'ng'iroq audio holda davom etadi.
/// - Signal socketi: `call.join`, tugatishda `call.end` / `call.leave`.
/// - Holat har 15 s va `call.*` hodisalarida qayta o'qiladi — tugaganini,
///   ishtirokchilar ismini, kim rad etganini, pauzani va tashkilotchi
///   amallarini bildiradi.
/// - Pauzada treklar o'chiriladi, davom etganda oldingi holat tiklanadi.
/// - O'z qatorim `removed` bo'lsa chiqaman; tashkilotchi mikrofonimni
///   o'chirsa, o'zim yoqa olmayman. Qayta ulanish paytida va undan keyin
///   [leftGrace] davomida `left` e'tiborsiz (LiveKit ulanishi ustun).
/// - Hamma chiqib ketsa 10 soniyadan keyin tugaydi; ikki kishilik qo'ng'iroq
///   backendda ham yopiladi (chaqiruvchi `end`, qatnashchi `leave`).
/// - Tugatish: chaqiruvchi `POST .../end` (zaxira `PATCH /calls/{id}`),
///   qatnashchi `POST .../leave`. Boshqa tomon tugatsa API chaqirilmaydi.
///   Tugatish tugmasisiz yopilsa ham (ekran yopildi, hisobdan chiqildi) —
///   signal va `leave`/`end` BIR marta ketadi (provider yopilishida).
/// - LiveKit aloqani tiklay olmasa: qo'ng'iroq backendda hali faol bo'lsa —
///   [CallViewState.dropped] va "Qayta urinish" (yangi join-token bilan),
///   bo'lmasa — tugadi.
/// - Ilova fonga o'tsa kamera o'chiriladi (boshqa tomonda kadr qotib
///   qolmasin), qaytganda niyat bo'yicha tiklanadi.
/// - Telefon tomoni ([CallDevice]): Android'da doimiy bildirishnoma va
///   xizmat, video'da ekran yoniq, audio'da yaqinlik sensori; bildirishnoma
///   tugmalari — [toggleMic] / [hangUp].
/// - Davom etayotgan qo'ng'iroq yozuvi [Prefs.activeCall] da (token YO'Q).
/// - Telefon kabi ([CallTones]): chaqiruvchi javob kutayotganda gudok
///   (birinchi suhbatdosh, rad yoki tugashgacha); kimdir qo'shildi/chiqdi —
///   qisqa ohang; tugadi — tugash ohangi. 60 s ([RingRules.ringTimeout]) hech
///   kim kelmasa — "Javob bermadi" ([CallViewState.unanswered]), gudok
///   to'xtaydi. Ikki kishilik qo'ng'iroqni backend 60 s da o'zi tugatadi
///   (taklif `missed`, `call.ended`, suhbatdoshga `call_missed` — MOBILE
///   §7.3): ilova [noAnswerGrace] davomida shuni kutadi va `POST .../end`
///   yubormaydi (aks holda backend `missed` ni `cancelled` qilib, suhbatdosh
///   bildirishnomasiz qolardi); kelmasa — zaxira `POST .../end` (eski backend).
///   Uchrashuv tugatilmaydi, faqat xabar. Ikki kishilik qo'ng'iroqda yagona
///   taklif qilingan rad etsa — "Rad etildi" ([CallViewState.rejected]) 2 s,
///   keyin tugatiladi. Tugash sababi — [CallViewState.endReason].
/// - 3-faza modullari uchun: holat oqimi [callMetaProvider], LiveKit data
///   kanali [callDataProvider], `call.*` hodisalari [callEventsProvider]
///   (shu yerda tirik ushlanadi; signal socketi kadrlari mazmuni bilan
///   uzatiladi). Xona socketi endi ochilmaydi: bu hodisalar signal socketida
///   va `/ws/users/me` da ham keladi (MOBILE §7.2).
/// - Uchrashuvni yozib olish (8-band, [CallRecording]) — har LiveKit xonasi
///   uchun bittasi (ulanishdan OLDIN yaratiladi), holati
///   [CallViewState.rec], ekran amallari [recIntents]. Qo'ng'iroq tugaganda
///   AVVAL yozuv saqlanadi ("rec off" ham yuboriladi), KEYIN xona uziladi
///   ([RecHooks.endThenDisconnect]); aloqa uzilsa — yozuv darhol saqlanadi.
///   Yozib olish hodisalari (`call.recording_*`) faqat [CallRecording] ga
///   uzatiladi — boshqaruvchi o'zi so'rov yubormaydi.
/// - Moslashuvchan sifat (2026-11-23, [CallQualityLadder]): xona
///   sozlamalari siyosatdan (`publish_defaults`, `audio_capture_defaults`,
///   mikrofon bitreyti); O'Z aloqam bahosi (`ConnectionQualityChanged`)
///   bo'yicha kamera pog'onasi almashadi (`restartTrack` + bitreyt chegarasi,
///   ko'pi bilan [rungRestartGap] da bir marta — telefon qizimasin), "faqat
///   ovoz"da kamera vaqtincha o'chadi ([CallViewState.videoSuspended]) va
///   aloqa tiklanganda o'zi qaytadi. Foydalanuvchi o'chirgan kamerani
///   zinapoya hech qachon yoqmaydi; fonda va pauzada — qaytganda.
/// - Ekran ulashish: suhbatdoshning ekrani [CallPeer.screen] da alohida
///   (sahna uni katta ko'rsatadi), kamerasi — [CallPeer.video].
class CallController extends Notifier<CallViewState> {
  CallController(this.session);

  final CallSession session;

  static const emptyGraceSeconds = 10;
  static const metaEvery = Duration(seconds: 15);

  /// Pauzada holat tezroq so'raladi (web: faqat pauza paytida 3 s).
  static const pausedMetaEvery = Duration(seconds: 3);

  /// Ulanishda qo'ng'iroq holatini (pauza) ko'pi bilan shuncha kutamiz —
  /// LiveKit ulanishi bilan bir vaqtda; keyin mikrofon kutmaydi (web
  /// `POLICY_WAIT_MS`).
  static const policyWait = Duration(milliseconds: 2500);

  /// Qayta ulangandan keyin o'z qatorimdagi `left` shuncha e'tiborsiz:
  /// backend meni vaqtincha chiqqan deb yozgan bo'lishi mumkin.
  static const leftGrace = Duration(seconds: 10);

  /// Aloqa uzilganda qo'ng'iroq holatini so'rash chegarasi.
  static const dropCheckLimit = Duration(seconds: 5);

  /// Qayta ulangandan keyin shuncha vaqt "qo'shildi" ohangi chalinmaydi
  /// (LiveKit to'liq qayta ulanishda suhbatdoshlar qayta "kiradi").
  static const rejoinQuiet = Duration(seconds: 3);

  /// Kamera sifat pog'onasi shundan tez-tez almashmaydi: har almashuv
  /// kamerani qayta ochadi (kadr bir zum qotadi, telefon qiziydi). Oraliqda
  /// kelgan baho eslab qolinadi va oraliq tugaganda qo'llanadi. "Faqat
  /// ovoz"ga tushish — darhol (aloqani tejaydi).
  static const rungRestartGap = Duration(seconds: 6);

  /// Ikki kishilik qo'ng'iroq: 60 s dan keyin backendning o'z tugatishi
  /// (`call.ended` yoki suhbatdosh `missed`) shuncha kutiladi, keyin zaxira
  /// `POST .../end` (MOBILE §7.3). Jiringlashning oxirgi shuncha vaqtida
  /// kelgan `call.ended` ham "Javob bermadi" (backend 60 s ni qo'ng'iroq
  /// yaratilgan paytdan sanaydi — bizdan biroz oldin).
  static const noAnswerGrace = Duration(seconds: 10);

  /// `call.extended` ikki socketdan (signal va `/ws/users/me`) keladi — shu
  /// oraliqdagi ikkinchisi yangi uzaytirish emas.
  static const extendedQuietFor = Duration(seconds: 3);

  late CallsRepository _repo;
  late IncomingCallWatcher _watcher;
  late CallMedia _media;
  late CallDevice _device;
  late CallTones _tones;
  late CallMetaController _meta;
  late CallDataChannel _data;
  late CallEventsBus _bus;
  Prefs? _prefs;
  String _me = '';

  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _events;
  CallSignalSocket? _signal;
  StreamSubscription<String>? _signalSub;

  /// Signal socketi kadrlari butunligicha (yozib olish hodisalari uchun).
  StreamSubscription<Map<String, dynamic>>? _signalFramesSub;

  /// Joriy LiveKit xonasining yozib olishi (har yangi xona — yangisi).
  CallRecording? _rec;
  StreamSubscription<CallEvent>? _busSub;
  StreamSubscription<CallDeviceAction>? _deviceSub;
  StreamSubscription<void>? _routeSub;
  AppLifecycleListener? _life;
  Timer? _metaTimer;
  Timer? _pausePoll;
  Timer? _emptyTimer;
  Timer? _leftGraceTimer;

  /// Chaqiruvchi: 60 s javob kutish ([RingRules.ringTimeout]).
  Timer? _ringTimer;
  bool _ringTimedOut = false;

  /// Jiringlashning oxirgi [noAnswerGrace] qismi boshlandi: shundan keyin
  /// backend tugatgan qo'ng'iroq — "Javob bermadi" ([_overReason]).
  Timer? _ringLateTimer;
  bool _ringLate = false;

  /// 60 s o'tdi, ikki kishilik qo'ng'iroq: backend tugatishini kutish, keyin
  /// zaxira `POST .../end` ([noAnswerGrace]).
  Timer? _noAnswerTimer;

  /// Suhbatdoshning taklifi backendda `missed` (60 s javob bermadi).
  bool _missedSeen = false;

  /// `call.extended` takrori kutilmoqda ([extendedQuietFor]).
  Timer? _extendedQuiet;

  /// Ikki kishilik qo'ng'iroqda rad etildi: "Rad etildi" ko'rinib turibdi.
  Timer? _declineTimer;

  /// Gudok chalinmoqda.
  bool _ringbackOn = false;

  /// LiveKit endigina qayta ulandi — "qo'shildi" ohangi jim ([rejoinQuiet]).
  Timer? _rejoinQuiet;

  /// Holat o'qilayotganda yana so'raldi — tugagach yana bir marta o'qiladi
  /// (hodisadan oldingi javob bilan qolib ketmaslik uchun).
  bool _metaAgain = false;

  /// Chegarali kutishlar ([_within]) — yopilishda bo'shatiladi.
  final _waits = <({Timer timer, Completer<void> done})>{};

  List<CallParticipant> _roster = const [];
  final _declinedSeen = <String>{};
  bool _hadRemote = false;
  bool _leaving = false;
  bool _retrying = false;

  /// Bir vaqtda ko'rilgan eng ko'p suhbatdosh (ro'yxat noma'lum bo'lsa
  /// ikki kishilik qo'ng'iroqni shundan bilamiz).
  int _maxRemotes = 0;

  /// Joriy xona LiveKit'ga ulandi (`room.connect` muvaffaqiyatli tugadi).
  bool _connected = false;

  /// Shu qo'ng'iroqda bir marta bo'lsa ham ulandik.
  bool _everConnected = false;

  /// Backendga chiqish/tugatish yuborildi yoki kerak emas (qo'ng'iroq
  /// boshqa tomonda tugadi) — har qo'ng'iroqda bir marta.
  bool _farewellDone = false;

  /// Qayta urinishda olingan yangi LiveKit ma'lumoti (bo'lmasa sessiyaniki).
  ({String url, String token})? _fresh;
  bool _metaBusy = false;
  bool _metaOff = false;
  lk.CameraPosition _position = lk.CameraPosition.front;

  /// Foydalanuvchi niyati: qayta urinish va fondan qaytishda shu tiklanadi.
  bool _micWanted = true;
  bool _camWanted = false;

  /// Pauza boshlanganda nima yoqilgan edi — davom etganda AYNAN shu
  /// tiklanadi (o'zini o'chirgan odam qayta efirga chiqmasin).
  bool _wasPaused = false;
  ({bool mic, bool cam}) _prePause = (mic: false, cam: false);

  /// Ilova fonda (iOS kamerani to'xtatadi — biz ham o'chirib, xonaga bildiramiz).
  bool _inBackground = false;

  /// Fonga o'tganda kamera yoqiq edi — qaytganda yoqiladi.
  bool _bgCam = false;

  /// Ro'yxatdagi o'z `mic_enabled` qiymatim (tashkilotchi o'zgartirganini bilish uchun).
  bool? _prevMic;

  /// Shu sessiyada o'zimni qo'ng'iroq ichida ko'rdim (eski `left` qatoriga aldanmaslik uchun).
  bool _seenInCall = false;

  /// Ovoz quloqchinga ketmoqda (yaqinlik sensori kerak emas).
  bool _headset = false;

  /// Telefonga oxirgi yuborilgan holat (null — xizmat ishlamayapti).
  CallDeviceInfo? _deviceSent;
  bool _screenOnSent = false;
  bool _proximitySent = false;

  /// Bildirishnomadagi ism — bir marta bilingach o'zgarmaydi.
  String _peerName = '';

  /// Prefs'ga oxirgi yozilgan yozuv (`saved_at` siz; null — yozilmagan).
  Map<String, Object?>? _recordSent;

  CallQuality? get _quality => CallQuality.fromJson(session.raw['quality_policy']);
  String get _roomId => session.roomId ?? '';

  /// Moslashuvchan sifat zinapoyasi (siyosat ulanishda bo'lmasa — `GET
  /// call` dan, audio qo'ng'iroq videoga o'tsa — video bilan).
  late CallQualityLadder _ladder;

  /// Kamerani zinapoya o'chirdi ("faqat ovoz") — aloqa tiklanganda qaytadi.
  bool _autoCamOff = false;

  /// Oxirgi qadam "faqat ovoz" edi: aloqa video ko'tarmaydi (fondan yoki
  /// pauzadan qaytishda kamera yoqilmaydi).
  bool _linkAudioOnly = false;

  /// Ishlab turgan (yoki keyingi yoqiladigan) kamera shu pog'onada.
  String _camRung = '';

  /// Kamera yaqinda qayta ochildi ([rungRestartGap]) va shu orada kelgan qadam.
  Timer? _rungCooldown;
  QualityMove? _rungPending;

  /// Telefon xizmatining egasi — shu qo'ng'iroq.
  String get _owner => session.sessionId.isNotEmpty ? session.sessionId : session.room;

  @override
  CallViewState build() {
    _repo = ref.read(callsRepositoryProvider);
    _watcher = ref.read(incomingCallWatcherProvider.notifier);
    _media = ref.read(callMediaProvider);
    _device = ref.read(callDeviceProvider);
    _tones = ref.read(callTonesProvider);
    _prefs = _readPrefs();
    _me = ref.read(sessionProvider).user?.id ?? '';
    // 3-faza modullari uchun oqimlar — qo'ng'iroq davomida tirik.
    ref.listen(callMetaProvider(session), (_, _) {});
    _meta = ref.read(callMetaProvider(session).notifier)..bind(reload: _loadMeta, apply: _applyMeta);
    ref.listen(callDataProvider(session), (_, _) {});
    _data = ref.read(callDataProvider(session));
    ref.listen(callEventsProvider(session), (_, _) {});
    _bus = ref.read(callEventsProvider(session));
    _watcher.callStarted(session.sessionId);
    _ladder = CallQualityLadder(
      policy: _quality,
      autoQuality: CallConnectionHints.fromJson(session.raw['connection_hints'])?.autoQuality ?? true,
    );
    _deviceSub = _device.actions.listen(_onDeviceAction);
    ref.onDispose(_onDispose);
    listenSelf(_onState);
    // `video_enabled` hal qiladi, `call_type` emas: express qo'ng'irog'i
    // nomida video bo'lsa ham audio sessiya ochadi.
    final videoAllowed = _quality?.videoEnabled ?? session.isVideo;
    _camWanted = videoAllowed;
    Future.microtask(_connect);
    return CallViewState(
      videoAllowed: videoAllowed,
      speakerOn: videoAllowed,
      canSwitchSpeaker: _media.canSwitchSpeaker,
    );
  }

  /// `main()` da yuklanadi; ba'zi testlarda yo'q — yozuv shunchaki yozilmaydi.
  Prefs? _readPrefs() {
    try {
      return ref.read(prefsProvider);
    } catch (_) {
      return null;
    }
  }

  /// Holatni faqat provider tirik bo'lsa o'zgartiradi (`state` o'qilmaydi).
  void _update(CallViewState Function(CallViewState s) change) {
    if (ref.mounted) state = change(state);
  }

  // ── Ulanish ────────────────────────────────────────────────────────

  /// Kamera sozlamasi: sifat zinapoyasining joriy pog'onasi (boshida —
  /// `start_profile`), siyosat yo'q bo'lsa — 360p. Shu sozlama bilan
  /// ochilgan kamera pog'onasi [_camRung] ga yoziladi.
  lk.CameraCaptureOptions _cameraOptions() {
    final p = _ladder.cameraProfile;
    _camRung = _ladder.cameraRung;
    final params = p != null && p.isUsable ? CallQualityLadder.paramsOf(p) : lk.VideoParametersPresets.h360_169;
    // Fon effekti (2026-11-28): har yangi kamera trekiga o'z ishlovchisi — jo'natilishidan OLDIN ulanadi.
    final background = ref.read(callBackgroundProvider).supported == true
        ? CallBackgroundTrackProcessor(ref.read(callBackgroundChannelProvider))
        : null;
    return lk.CameraCaptureOptions(cameraPosition: _position, params: params, processor: background);
  }

  /// Fon effekti kamera yoqilishidan OLDIN tayyor bo'lsin (haqiqiy xona bir kadr ham ketmasin). Effektni
  /// ko'tarmaydigan telefonda (Android, testlar) — null: hech narsa kutilmaydi.
  Future<void>? _backgroundReady() {
    final bg = ref.read(callBackgroundProvider.notifier);
    if (!bg.mayBeSupported) return null;
    return bg
        .ready(front: _position == lk.CameraPosition.front)
        .timeout(const Duration(seconds: 2), onTimeout: () {})
        .catchError((Object _) {});
  }

  Future<void> _connect() async {
    if (!ref.mounted || _leaving) return;
    final url = _fresh?.url ?? session.url;
    final token = _fresh?.token ?? session.token;
    if (url.isEmpty || token.isEmpty) {
      state = state.copyWith(phase: CallPhase.failed);
      return;
    }
    // Holat (pauza, ishtirokchilar) LiveKit ulanishi bilan bir vaqtda; mikrofon
    // uni ko'pi bilan [policyWait] kutadi, kech kelgan pauza — `_holdTracks`.
    final metaReady = _within(_loadMeta(), policyWait);
    // Yangi xona — aloqa bahosi noma'lum: zinapoya boshidan, zinapoya
    // o'chirgan kamera (foydalanuvchi xohlasa) yana yoqiladi.
    _resetLink();
    final room = _media.createRoom(CallQualityLadder.roomOptions(_ladder.policy, _cameraOptions()));
    _room = room;
    _data.attach(room);
    final events = room.createListener();
    _events = events;
    _wire(events);
    room.addListener(_sync);
    _newRecording(room);
    // Karnay afzalligi ulanishdan OLDIN: aks holda audio qo'ng'iroqning
    // birinchi so'zlari karnaydan eshitiladi (LiveKit standarti — karnay).
    await _setSpeaker(state.speakerOn);
    if (!ref.mounted || _leaving || !identical(_room, room)) return;
    try {
      await room.connect(url, token, connectOptions: const lk.ConnectOptions(autoSubscribe: true));
    } catch (_) {
      if (ref.mounted && !_leaving && identical(_room, room)) state = state.copyWith(phase: CallPhase.failed);
      return;
    }
    if (!identical(_room, room)) return;
    _connected = true;
    _everConnected = true;
    if (!ref.mounted || _leaving) {
      unawaited(_disconnect());
      return;
    }
    // Backend meni hali "chiqqan" deb yozgan bo'lishi mumkin (qayta urinish).
    _startLeftGrace();
    await metaReady;
    if (!ref.mounted || _leaving || !identical(_room, room) || state.phase == CallPhase.failed) return;
    final lp = room.localParticipant;
    final wantMic = _micWanted && !state.hostMuted;
    final wantCam = _camWanted && state.videoAllowed;
    var micDenied = false;
    if (_wasPaused) {
      // Uchrashuv to'xtatilgan: davom etganda yoqiladi.
      _prePause = (mic: wantMic, cam: wantCam);
    } else if (wantMic) {
      try {
        // Birinchi marta — tizimning ruxsat oynasi: ilova qulfi pardasi chiqmasin.
        AppLockTrip.expectReturn();
        await lp?.setMicrophoneEnabled(true);
      } catch (_) {
        micDenied = true;
      }
      if (!ref.mounted || _leaving) return;
      // Pauza mikrofon yoqilayotganda bilindi: e'lon qilingan ovoz o'chiriladi.
      if (_wasPaused && !micDenied && lp != null) {
        _prePause = (mic: true, cam: _prePause.cam || wantCam);
        unawaited(_holdTracks(lp));
      }
    }
    if (state.phase == CallPhase.failed) return;
    // Avval treklar (mikrofon holati), keyin bosqich: telefon xizmati to'g'ri
    // holat bilan boshlansin.
    _sync();
    _hadRemote = room.remoteParticipants.isNotEmpty;
    final now = DateTime.now();
    _update(
      (s) => s.copyWith(
        phase: _hadRemote ? CallPhase.live : CallPhase.waiting,
        micDenied: micDenied,
        dropped: false,
        // Chaqiruvchida taymer birinchi suhbatdoshdan (jiringlash sanalmaydi),
        // qabul qiluvchida ulanishdan; qayta urinishda o'zgarmaydi.
        startedAt: s.startedAt ?? (!session.isCaller || _hadRemote ? now : null),
      ),
    );
    _startSignal();
    _startMeta();
    _listenEvents();
    _rec?.announce();
    _watchApp();
    _watchAudioRoute();
    unawaited(_afterConnect(lp, camera: wantCam && !_wasPaused));
  }

  /// Yozib olish — har yangi LiveKit xonasi uchun (qayta urinishda ham)
  /// yangisi. Ulanishdan OLDIN: ulanish paytida kelgan `rec on` ham tutiladi.
  void _newRecording(lk.Room room) {
    _rec?.dispose();
    final user = ref.read(sessionProvider).user;
    _rec = CallRecording(
      room: LiveKitRecRoom(room),
      api: ref.read(recordingApiProvider),
      recorder: ref.read(meetingRecorderProvider.notifier),
      me: RecMe(userId: _me, isSeller: user?.isSeller ?? false, name: user?.name ?? ''),
      call: RecCall(roomId: _roomId, callId: session.sessionId, title: session.title.trim(), video: state.videoAllowed),
      onChange: (r) => _update((s) => s.copyWith(rec: r)),
    );
  }

  /// Yozib olish tugmalari (boshlash va to'xtatish oynalari, rozilik/ruxsat
  /// kartasi, "Saqlandi" kartasi) — joriy [CallRecording] ga.
  RecIntents get recIntents => RecIntents(
    start: () async => await _rec?.start(),
    stop: () async => await _rec?.stop(),
    cancel: () => _rec?.cancel(),
    answerApprover: (id, ok) async => await _rec?.answerApprover(id, ok),
    answerConsent: (id, ok) async => await _rec?.answerConsent(id, ok),
    dismissDone: () => _rec?.dismissDone(),
  );

  /// Ulangandan keyingi ishlar — suhbatni kutdirmaydi: kamera (ruxsat oynasi
  /// bo'lishi mumkin), keyin Android'da Bluetooth va bildirishnoma ruxsati
  /// (oynalar ketma-ket chiqsin).
  Future<void> _afterConnect(lk.LocalParticipant? lp, {required bool camera}) async {
    if (camera && lp != null) await _startCamera(lp);
    if (!ref.mounted || _leaving) return;
    await _device.ensureBluetoothPermission();
    if (!ref.mounted || _leaving) return;
    await _device.requestNotificationPermission();
  }

  /// Kamera alohida: rad etilsa ham audio qo'ng'iroq ishlayveradi. Yoqilayotganda
  /// pauza, fon yoki tugash bo'lsa — darhol o'chiriladi, niyat eslab qolinadi.
  Future<void> _startCamera(lk.LocalParticipant lp) async {
    if (_linkAudioOnly) {
      // Aloqa hozir video ko'tarmaydi — tiklanganda zinapoya yoqadi.
      _suspendVideo();
      return;
    }
    final background = _backgroundReady();
    if (background != null) await background;
    try {
      AppLockTrip.expectReturn();
      await lp.setCameraEnabled(true, cameraCaptureOptions: _cameraOptions());
    } catch (_) {
      _update((s) => s.copyWith(camDenied: true));
      _sync();
      return;
    }
    if (!ref.mounted) return;
    if (_leaving || _wasPaused) {
      // Pauzada hech narsa e'lon qilinmaydi (backend pauzani biladi) — davom
      // etganda yoqiladi; tugagan qo'ng'iroqqa esa hech narsa yuborilmaydi.
      if (_wasPaused) _prePause = (mic: _prePause.mic, cam: true);
      try {
        await lp.setCameraEnabled(false);
      } catch (_) {
        // Allaqachon o'chgan.
      }
      _sync();
      return;
    }
    if (_inBackground) {
      // Ilovaga qaytganda yoqiladi; xona kadr qotganini ko'rmasin.
      _bgCam = true;
      await _cameraOff(lp);
      return;
    }
    if (_linkAudioOnly) {
      // Yoqilayotganda aloqa "faqat ovoz"ga tushdi.
      _suspendVideo();
      try {
        await lp.setCameraEnabled(false);
      } catch (_) {
        // Allaqachon o'chgan.
      }
      _sync();
      return;
    }
    final cameras = await _cameraCount();
    _update((s) => s.copyWith(canSwitchCamera: cameras > 1, camDenied: false));
    _sync();
  }

  Future<int> _cameraCount() async {
    try {
      return await _media.cameraCount();
    } catch (_) {
      return 0;
    }
  }

  Future<void> _setSpeaker(bool on) async {
    try {
      await _media.setSpeaker(on);
    } catch (_) {
      // Karnayni boshqarib bo'lmaydi — standart chiqish qoladi.
    }
  }

  void _wire(lk.EventsListener<lk.RoomEvent> events) {
    events
      ..on<lk.ParticipantConnectedEvent>((_) {
        _joinTone();
        _remoteArrived();
        _goLive();
        _sync();
      })
      ..on<lk.ParticipantDisconnectedEvent>((_) {
        _leaveTone();
        _sync();
        final room = _room;
        // Qayta ulanish paytida ishtirokchilar vaqtincha "chiqib ketadi".
        if (room != null &&
            room.remoteParticipants.isEmpty &&
            _hadRemote &&
            !_leaving &&
            ref.mounted &&
            state.phase != CallPhase.reconnecting) {
          _startEmpty();
        }
      })
      ..on<lk.TrackSubscribedEvent>((_) {
        _goLive();
        _sync();
      })
      ..on<lk.RoomReconnectingEvent>((_) => _reconnecting())
      ..on<lk.RoomResumingEvent>((_) => _reconnecting())
      ..on<lk.RoomReconnectedEvent>((_) {
        final room = _room;
        if (room == null || !ref.mounted || _leaving) return;
        _rejoinQuiet?.cancel();
        _rejoinQuiet = Timer(rejoinQuiet, () => _rejoinQuiet = null);
        _startLeftGrace();
        final empty = room.remoteParticipants.isEmpty;
        _update((s) => s.copyWith(phase: empty ? CallPhase.waiting : CallPhase.live));
        _sync();
        // To'liq qayta ulanishda boshqalar meni "yangi kirgan" deb ko'radi —
        // advokat roli yana e'lon qilinadi.
        _rec?.announce();
        // Suhbatdosh qaytmasa — bo'sh xona qoidasi (u qaytsa bekor bo'ladi).
        if (empty && _hadRemote) _startEmpty();
      })
      // O'Z aloqam bahosi — moslashuvchan sifat (boshqalarniki ularning yuklashi haqida).
      ..on<lk.ParticipantConnectionQualityUpdatedEvent>((e) {
        if (e.participant is lk.LocalParticipant) unawaited(_onLinkQuality(e.connectionQuality));
      })
      // LiveKit o'z urinishlarini tugatgandan keyin (yoki xona o'chirilganda).
      // Ulanmagan xona yoki ulanish paytida — "ulanib bo'lmadi" (qayta urinish
      // mumkin), suhbat paytida — backenddan so'raladi ([_dropped]).
      ..on<lk.RoomDisconnectedEvent>((e) {
        if (!ref.mounted || _leaving) return;
        if (disconnectFails(connected: _connected, phase: state.phase)) {
          state = state.copyWith(phase: CallPhase.failed);
          return;
        }
        unawaited(_dropped(e.reason));
      });
    // Yozib olish: har ma'lumot paketi (mavzu filtrisiz), kirdi/chiqdi,
    // treklar (ovozsiz qilish va qayta yoqish ham), qayta ulanish, rol.
    RecHooks.wire(events, () => _rec);
  }

  // ── Moslashuvchan sifat ────────────────────────────────────────────

  /// Yangi xona: zinapoya boshidan; zinapoya o'chirgan kamera endi "o'chirilgan"
  /// emas (foydalanuvchi xohlasa yangi xonada yoqiladi).
  void _resetLink() {
    _ladder.reset();
    _linkAudioOnly = false;
    _rungCooldown?.cancel();
    _rungCooldown = null;
    _rungPending = null;
    if (!_autoCamOff) return;
    _autoCamOff = false;
    _update((s) => s.copyWith(videoSuspended: false));
  }

  /// O'z aloqam bahosi o'zgardi: zinapoya qadami bo'lsa — qo'llanadi. Ulanish
  /// tugamagan, tugayotgan yoki siyosatsiz qo'ng'iroqda — hech narsa.
  Future<void> _onLinkQuality(lk.ConnectionQuality q) async {
    if (!ref.mounted || _leaving || !_connected) return;
    final move = _ladder.onQuality(q.name);
    if (move == null) return;
    if (move.audioOnly) {
      await _linkToAudio();
    } else {
      await _linkToVideo(move);
    }
  }

  /// "Faqat ovoz" (web `applyProfile` audio_only): kamera vaqtincha o'chadi
  /// (fonda yoki pauzada — qaytganda yoqilmaydi), aloqa paytida yo'qolgan
  /// mikrofon (foydalanuvchi o'chirmagan, tashkilotchi o'chirmagan, pauza
  /// emas) qaytariladi. Backend ro'yxatiga yozilmaydi (vaqtinchalik holat).
  Future<void> _linkToAudio() async {
    _linkAudioOnly = true;
    _rungCooldown?.cancel();
    _rungCooldown = null;
    _rungPending = null;
    final lp = _room?.localParticipant;
    if (lp == null) return;
    if (_micWanted && !state.hostMuted && !_wasPaused && !state.micDenied && !lp.isMicrophoneEnabled()) {
      try {
        await lp.setMicrophoneEnabled(true);
      } catch (_) {
        // Ruxsat yo'q — holat `_sync` dan.
      }
      if (!ref.mounted || _leaving) return;
    }
    if (lp.isCameraEnabled()) {
      _suspendVideo();
      _update((s) => s.copyWith(camBusy: true));
      try {
        await lp.setCameraEnabled(false);
      } catch (_) {
        // Allaqachon o'chgan.
      }
      _update((s) => s.copyWith(camBusy: false));
    } else if (_bgCam) {
      // Fonda: qaytganda kamera yoqilmaydi — aloqa tiklanganda yoqiladi.
      _bgCam = false;
      _suspendVideo();
    } else if (_wasPaused && _prePause.cam) {
      _prePause = (mic: _prePause.mic, cam: false);
      _suspendVideo();
    }
    _sync();
  }

  void _suspendVideo() {
    _autoCamOff = true;
    _update((s) => s.copyWith(videoSuspended: true));
  }

  void _unsuspendVideo() {
    if (!_autoCamOff && !state.videoSuspended) return;
    _autoCamOff = false;
    _update((s) => s.copyWith(videoSuspended: false));
  }

  /// Video pog'onasi: zinapoya o'chirgan kamera qaytadi (pauzada va fonda —
  /// ular tugaganda); yoqiq kamera yangi pog'onaga o'tadi (ko'pi bilan
  /// [rungRestartGap] da bir marta).
  Future<void> _linkToVideo(QualityMove move) async {
    _linkAudioOnly = false;
    final lp = _room?.localParticipant;
    if (lp == null || _leaving || !ref.mounted) return;
    if (!lp.isCameraEnabled()) {
      // Faqat zinapoya o'chirgan kamera qaytadi — foydalanuvchi o'chirgani emas.
      if (!_autoCamOff) return;
      if (!_camWanted) {
        _unsuspendVideo();
        return;
      }
      if (_wasPaused) {
        _prePause = (mic: _prePause.mic, cam: true);
        _unsuspendVideo();
        return;
      }
      if (_inBackground) {
        _bgCam = true;
        _unsuspendVideo();
        return;
      }
      _unsuspendVideo();
      await _cameraOn(lp);
      return;
    }
    if (_camRung == move.rung) return;
    if (_rungCooldown != null) {
      _rungPending = move;
      return;
    }
    await _applyRung(lp, move);
  }

  /// Yoqiq kamerani [move] pog'onasiga o'tkazadi va oraliq taymerini boshlaydi.
  Future<void> _applyRung(lk.LocalParticipant lp, QualityMove move) async {
    final prof = move.profile;
    if (prof == null) return;
    _rungCooldown = Timer(rungRestartGap, _afterRungCooldown);
    final options = _cameraOptions();
    await _media.applyCameraProfile(lp, options, prof);
    if (ref.mounted && !_leaving) _sync();
  }

  /// Oraliq tugadi: shu orada kelgan qadam (hali joriy bo'lsa) qo'llanadi.
  void _afterRungCooldown() {
    _rungCooldown = null;
    final move = _rungPending;
    _rungPending = null;
    if (move == null || !ref.mounted || _leaving || move.rung != _ladder.rung) return;
    unawaited(_linkToVideo(move));
  }

  /// `RoomDisconnectedEvent` "ulanib bo'lmadi" degani (tugash emas). LiveKit
  /// `connect` xatosida ham bu hodisani yuboradi, lekin `_cleanUp` dan keyin —
  /// `connect` ning `catch` i holatni allaqachon `failed` qilgan bo'ladi.
  static bool disconnectFails({required bool connected, required CallPhase phase}) =>
      !connected || phase == CallPhase.connecting || phase == CallPhase.failed;

  /// Qo'ng'iroq tugagani aniq bo'lgan uzilish sabablari: xona o'chirildi yoki
  /// yopildi, meni chiqarishdi, shu hisob boshqa qurilmadan kirdi.
  static const _finalReasons = {
    lk.DisconnectReason.roomDeleted,
    lk.DisconnectReason.roomClosed,
    lk.DisconnectReason.participantRemoved,
    lk.DisconnectReason.duplicateIdentity,
  };

  /// LiveKit aloqani tiklay olmadi. Qo'ng'iroq backendda hali davom etsa (yoki
  /// internet yo'qligidan bilib bo'lmasa) — "aloqa uzildi" va "Qayta urinish"
  /// ([CallViewState.dropped]); tugagan bo'lsa — tugadi.
  Future<void> _dropped(lk.DisconnectReason? reason) async {
    _connected = false;
    // Aloqa uzildi — yozuv shu paytgacha saqlanadi ("Qayta urinish"da yangisi).
    unawaited(_rec?.end());
    _cancelEmpty();
    if (_finalReasons.contains(reason)) {
      _finish(switch (reason) {
        lk.DisconnectReason.participantRemoved => CallEndReason.removed,
        lk.DisconnectReason.duplicateIdentity => CallEndReason.elsewhere,
        _ => _overReason(),
      });
      return;
    }
    if (state.isActive) _update((s) => s.copyWith(phase: CallPhase.reconnecting));
    final on = await _callStillOn();
    if (!ref.mounted || _leaving) return;
    if (on == false) {
      _finish(_overReason());
      return;
    }
    _update((s) => s.copyWith(phase: CallPhase.failed, dropped: true));
  }

  /// Qo'ng'iroq backendda hali davom etmoqdami. null — bilib bo'lmadi.
  Future<bool?> _callStillOn() async {
    if (_roomId.isEmpty || session.sessionId.isEmpty) return null;
    try {
      final info = await _repo.call(_roomId, session.sessionId).timeout(dropCheckLimit);
      if (info.isOver) return false;
      return info.participant(_me)?.status != 'removed';
    } on ApiError catch (e) {
      return e.isNotFound || e.isForbidden ? false : null;
    } on TimeoutException {
      return null;
    }
  }

  /// "Qo'shildi" ohangi (chaqiruvchi uchun — suhbatdosh javob berdi). LiveKit
  /// qayta ulanayotganda va undan keyin [rejoinQuiet] davomida — jim
  /// (suhbatdoshlar qayta "kiradi").
  void _joinTone() {
    if (_leaving || !ref.mounted || state.phase == CallPhase.reconnecting || _rejoinQuiet != null) return;
    unawaited(_tones.tone(CallTone.join));
  }

  /// "Chiqdi" ohangi (qayta ulanish paytida emas, qo'ng'iroq tugayotganda emas).
  void _leaveTone() {
    if (_leaving || !ref.mounted || state.phase == CallPhase.reconnecting || !state.isActive) return;
    unawaited(_tones.tone(CallTone.leave));
  }

  void _remoteArrived() {
    _hadRemote = true;
    _cancelEmpty();
    // Chaqiruvchining taymeri suhbatdosh kelgan paytdan.
    if (_connected && ref.mounted && state.startedAt == null) {
      state = state.copyWith(startedAt: DateTime.now());
    }
  }

  void _goLive() {
    if (!ref.mounted) return;
    if (state.phase == CallPhase.connecting || state.phase == CallPhase.waiting) {
      state = state.copyWith(phase: CallPhase.live);
    }
  }

  void _reconnecting() {
    if (ref.mounted && !_leaving && state.isActive) state = state.copyWith(phase: CallPhase.reconnecting);
  }

  /// Ishtirokchilar va o'z treklarim holatini qayta yig'adi.
  void _sync() {
    final room = _room;
    if (room == null || !ref.mounted) return;
    final peers = <CallPeer>[];
    for (final p in room.remoteParticipants.values) {
      // Kamera va ekran ulashish alohida: sahna ekranni katta, kamerani
      // kichik oynada ko'rsatadi. [CallPeer.video] — avvalgidek kamera,
      // bo'lmasa ekran (yoki boshqa manba).
      lk.VideoTrack? camera;
      lk.VideoTrack? screen;
      lk.VideoTrack? other;
      for (final pub in p.videoTrackPublications) {
        final t = pub.track;
        if (t == null || pub.muted) continue;
        if (pub.source == lk.TrackSource.camera) {
          camera ??= t;
        } else if (pub.source == lk.TrackSource.screenShareVideo) {
          screen ??= t;
        } else {
          other ??= t;
        }
      }
      peers.add(
        CallPeer(
          identity: p.identity,
          name: _nameOf(p.identity, p.name),
          speaking: p.isSpeaking,
          micMuted: p.isMuted,
          video: camera ?? screen ?? other,
          screen: screen,
        ),
      );
    }
    if (peers.length > _maxRemotes) _maxRemotes = peers.length;
    final lp = room.localParticipant;
    lk.VideoTrack? local;
    if (lp != null) {
      for (final pub in lp.videoTrackPublications) {
        final t = pub.track;
        if (pub.source == lk.TrackSource.camera && !pub.muted && t != null) local = t;
      }
    }
    state = state.copyWith(
      peers: peers,
      localVideo: local,
      clearLocalVideo: local == null,
      micOn: lp?.isMicrophoneEnabled(),
      camOn: lp?.isCameraEnabled(),
    );
    // Yozuv manbalari: mikrofon o'chsa — darhol uziladi, yoqilsa (yangi media
    // trek) — eskisi uzilgach ulanadi.
    _rec?.onRoomChanged();
  }

  /// Ism: backend ro'yxati (identity = user_id) → LiveKit nomi → ''.
  String _nameOf(String identity, String lkName) {
    for (final p in _roster) {
      if (p.userId == identity && p.name.isNotEmpty) return p.name;
    }
    return lkName.trim();
  }

  /// Ikki kishilik qo'ng'iroq (chat, Tezkor advokat, hujjat uchrashuvi):
  /// ro'yxatda ko'pi bilan 2 kishi; ro'yxat noma'lum bo'lsa — LiveKit'da bir
  /// vaqtda ko'pi bilan bitta suhbatdosh ko'rilgan. Ko'p kishilik uchrashuvni
  /// tashkilotchining kutilmagan chiqishi hamma uchun tugatmaydi.
  bool get _oneToOne {
    final people = {
      for (final p in _roster)
        if (p.userId.isNotEmpty) p.userId,
    };
    return people.isNotEmpty ? people.length <= 2 : _maxRemotes <= 1;
  }

  // ── Boshqaruv ──────────────────────────────────────────────────────

  /// Pauzada yoki tashkilotchi o'chirgan mikrofonni yoqib bo'lmaydi.
  Future<void> toggleMic() async {
    final lp = _room?.localParticipant;
    if (lp == null || !ref.mounted || !state.canToggleMic) return;
    final on = !state.micOn;
    try {
      if (on) AppLockTrip.expectReturn();
      await lp.setMicrophoneEnabled(on);
      if (!ref.mounted) return;
      _micWanted = on;
      state = state.copyWith(micOn: on, micDenied: on ? false : null);
      _syncSelf({'mic_enabled': on});
    } catch (_) {
      if (on && ref.mounted) state = state.copyWith(micOn: false, micDenied: true);
    }
  }

  /// Kamera. Audio qo'ng'iroqda yoqilsa backend qo'ng'iroqni videoga o'tkazadi.
  Future<void> toggleCamera() async {
    final lp = _room?.localParticipant;
    if (lp == null || !ref.mounted || state.camBusy || !state.camControl || !state.isActive || state.paused) return;
    final on = !state.camOn;
    state = state.copyWith(camBusy: true);
    if (on) {
      final background = _backgroundReady();
      if (background != null) await background;
      if (!ref.mounted) return;
    }
    try {
      if (on) AppLockTrip.expectReturn();
      await lp.setCameraEnabled(on, cameraCaptureOptions: on ? _cameraOptions() : null);
      if (!ref.mounted) return;
      _camWanted = on;
      // Foydalanuvchi tanlovi zinapoyadan ustun: o'zi o'chirgan kamerani
      // zinapoya yoqmaydi, o'zi yoqqanini "vaqtincha o'chirilgan" demaydi.
      _autoCamOff = false;
      state = state.copyWith(camOn: on, camBusy: false, camDenied: on ? false : null, videoSuspended: false);
      _syncSelf({'camera_enabled': on});
      if (on && !state.canSwitchCamera) {
        final n = await _cameraCount();
        if (ref.mounted) state = state.copyWith(canSwitchCamera: n > 1);
      }
    } catch (_) {
      if (ref.mounted) state = state.copyWith(camOn: false, camBusy: false, camDenied: on ? true : null);
    }
  }

  /// Old ↔ orqa kamera.
  Future<void> switchCamera() async {
    final lp = _room?.localParticipant;
    if (lp == null) return;
    for (final pub in lp.videoTrackPublications) {
      final track = pub.track;
      if (pub.source != lk.TrackSource.camera || track == null) continue;
      final next = _position == lk.CameraPosition.front ? lk.CameraPosition.back : lk.CameraPosition.front;
      // Fon effekti faqat old kamerada: almashishdan OLDIN (old kameraga qaytishda xona bir kadr ham ochilmasin).
      final bg = ref.read(callBackgroundProvider.notifier);
      if (bg.mayBeSupported) await bg.setFrontCamera(next == lk.CameraPosition.front);
      try {
        await track.setCameraPosition(next);
        _position = next;
      } catch (_) {
        // Bitta kamera yoki band — o'zgarishsiz qoladi.
        if (bg.mayBeSupported && ref.mounted) await bg.setFrontCamera(_position == lk.CameraPosition.front);
      }
      return;
    }
  }

  Future<void> toggleSpeaker() async {
    if (!ref.mounted) return;
    final on = !state.speakerOn;
    try {
      await _media.setSpeaker(on);
      if (ref.mounted) state = state.copyWith(speakerOn: on);
    } catch (_) {
      // Qurilma qo'llab-quvvatlamaydi.
    }
  }

  /// Men tugataman: avval signal (boshqalarga darhol), keyin API. Ko'pi bilan
  /// [CallsRepository.farewellTimeout] kutiladi — hisobdan chiqishdan oldin ham
  /// shu yetadi (so'rov token bilan yuborilgan bo'ladi).
  Future<void> hangUp() async {
    if (_leaving) return;
    _leaving = true;
    _cancelEmpty();
    _stopRinging();
    final api = _farewell(end: session.isCaller);
    _update((s) => s.copyWith(phase: CallPhase.ended, endedByMe: true, endReason: CallEndReason.hungUp));
    await Future.wait([
      _within(api, CallsRepository.farewellTimeout),
      // Avval yozuv saqlanadi va "rec off" ketadi, keyin xona uziladi.
      _within(
        RecHooks.endThenDisconnect(_rec, _disconnect),
        CallRecording.endStopLimit + CallsRepository.farewellTimeout,
      ),
    ]);
  }

  /// Ulanib bo'lmaganda yoki aloqa uzilganda qayta urinish. Asl token muddati
  /// o'tgan bo'lishi mumkin — avval yangi join-token so'raladi (olinmasa
  /// eskisi bilan). Taymer o'zgarmaydi.
  Future<void> retry() async {
    if (_retrying || _leaving || !ref.mounted || state.phase != CallPhase.failed) return;
    _retrying = true;
    try {
      await _disposeRoom();
      if (!ref.mounted || _leaving) return;
      _update((s) => s.copyWith(phase: CallPhase.connecting));
      await _refreshCreds();
      await _connect();
    } finally {
      _retrying = false;
    }
  }

  Future<void> _refreshCreds() async {
    if (_roomId.isEmpty || session.sessionId.isEmpty) return;
    try {
      final s = await _repo.join(
        roomId: _roomId,
        callId: session.sessionId,
        callType: session.callType,
        title: session.title,
        isCaller: session.isCaller,
      );
      if (s.canJoin) _fresh = (url: s.url, token: s.token);
    } on ApiError {
      // Eski ma'lumot bilan urinib ko'riladi.
    }
  }

  /// Ulanib bo'lmagan (yoki aloqasi uzilgan) qo'ng'iroq ekrani yopilmoqda:
  /// [_goodbye] qoidasi — hech ulanmagan chaqiruvchi ham qo'ng'iroqni hamma
  /// uchun tugatadi, aks holda qabul qiluvchi bo'sh xonaga jiringlab qoladi
  /// (web: xato holatida ham "tugatish" tugmasi bor).
  void leaveFailed() {
    if (_leaving || !ref.mounted || state.phase != CallPhase.failed) return;
    _leaving = true;
    _goodbye();
  }

  /// Tugatish tugmasisiz chiqish: ulangan bo'lsam — chiqaman (ikki kishilik
  /// qo'ng'iroqning chaqiruvchisi — tugataman); hech ulanmagan chaqiruvchi
  /// tugatadi; hech ulanmagan qatnashchi hech narsa yubormaydi.
  void _goodbye() {
    if (_everConnected) {
      unawaited(_farewell(end: session.isCaller && _oneToOne));
    } else if (session.isCaller) {
      unawaited(_farewell(end: true));
    } else {
      _farewellDone = true;
      _clearRecord();
    }
  }

  /// Backendga "chiqdim" / "tugatdim" — har qo'ng'iroqda BIR marta. [end] —
  /// hamma uchun tugatish (faqat chaqiruvchi).
  Future<void> _farewell({required bool end}) {
    _clearRecord();
    if (_farewellDone) return Future<void>.value();
    _farewellDone = true;
    _signal?.send(end ? 'call.end' : 'call.leave');
    // Uchrashuvni tugatmasdan chiqayotgan tashkilotchi — faqat `leave`.
    return session.isCaller && !end ? _repo.leave(session) : _repo.hangUp(session);
  }

  /// Boshqa tomon tugatdi yoki qo'ng'iroq tugadi — API chaqirilmaydi.
  void _finish([CallEndReason reason = CallEndReason.remoteEnded]) {
    if (_leaving) return;
    _leaving = true;
    _farewellDone = true;
    _clearRecord();
    _cancelEmpty();
    _stopRinging();
    _update((s) => s.copyWith(phase: CallPhase.ended, endReason: reason));
    unawaited(RecHooks.endThenDisconnect(_rec, _disconnect));
  }

  /// Qo'ng'iroq boshqa joyda tugadi. Ikki kishilik qo'ng'iroq chaqiruvchisi
  /// hali hech kimni ko'rmagan bo'lsa: suhbatdosh rad etgan — "Rad etildi";
  /// uning taklifi `missed` yoki jiringlash vaqti tugagan (yoki oxirgi
  /// [noAnswerGrace] qismida — backend 60 s ni bizdan oldin sanaydi) —
  /// "Javob bermadi" (MOBILE §7.3). Aks holda — "Qo'ng'iroq tugadi".
  CallEndReason _overReason() {
    if (session.isCaller && !_hadRemote && _oneToOne) {
      if (_declinedSeen.isNotEmpty) return CallEndReason.declined;
      if (_missedSeen || _ringTimedOut || _ringLate) return CallEndReason.noAnswer;
    }
    return CallEndReason.remoteEnded;
  }

  /// Chaqiruvchi hali javob kutayotgan ikki kishilik qo'ng'iroq (backend uni
  /// 60 s da o'zi tugatadi). Tezkor navbatchi advokat qo'ng'irog'i
  /// ([CallSession.autoEnd] false) bunga kirmaydi.
  bool get _ringingOneToOne => session.isCaller && session.autoEnd && !_hadRemote && _oneToOne;

  /// Hodisada suhbatdoshning taklifi `missed` deyilganmi (`call.participants`
  /// qatori yoki `call.participant_*` ning `participant` / tepadagi
  /// `user_id` + `status`; o'z qatorim emas).
  bool _missedIn(Map<String, dynamic> e) {
    bool other(String id) => id.isNotEmpty && id != _me;
    for (final p in mapList(dict(e['call'])['participants'], CallParticipant.fromJson)) {
      if (other(p.userId) && p.status == 'missed') return true;
    }
    final participant = dict(e['participant']);
    final subject = str(pick(e, const ['participant_user_id']) ?? pick(participant, const ['user_id']) ?? e['user_id'])
        .trim();
    final top = str(e['event']).startsWith('call.participant_') ? str(e['status']) : '';
    final status = str(participant['status']).trim().isNotEmpty ? str(participant['status']) : top;
    return other(subject) && status.trim().toLowerCase() == 'missed';
  }

  /// Suhbatdoshning taklifi backendda `missed` bo'ldi: ikki kishilik
  /// qo'ng'iroqni backend o'zi tugatadi — "Javob bermadi", `POST .../end`
  /// yuborilmaydi ([_finish]).
  void _noteMissed(Map<String, dynamic> e) {
    if (_missedSeen || !session.isCaller || _hadRemote || !_missedIn(e)) return;
    _missedSeen = true;
    if (!_leaving && _ringingOneToOne) _finish(CallEndReason.noAnswer);
  }

  /// Men tugataman, sabab bilan ("Javob bermadi", "Rad etildi"): signal va
  /// API ([end] — hamma uchun), keyin LiveKit'dan chiqish.
  void _endWith(CallEndReason reason, {required bool end}) {
    if (_leaving) return;
    _leaving = true;
    _cancelEmpty();
    _stopRinging();
    unawaited(_farewell(end: end));
    _update((s) => s.copyWith(phase: CallPhase.ended, endReason: reason));
    unawaited(RecHooks.endThenDisconnect(_rec, _disconnect));
  }

  // ── Chaqiruvchi: gudok, 60 s, rad ──────────────────────────────────

  /// Chaqiruvchi hali javob kutmoqda (gudok va 60 s hisobi shu holatda).
  bool _isCalling(CallViewState s) => session.isCaller && !_hadRemote && !_leaving && s.calling;

  /// Gudok holatga qarab yoqiladi/o'chadi; 60 s hisobi birinchi kutishdan
  /// boshlanadi (qayta ulanishda to'xtamaydi, qaytadan boshlanmaydi).
  void _syncRinging(CallViewState s) {
    final calling = _isCalling(s);
    if (calling != _ringbackOn) {
      _ringbackOn = calling;
      unawaited(_tones.ringback(calling));
    }
    if (calling && _ringTimer == null && !_ringTimedOut) {
      _ringTimer = Timer(RingRules.ringTimeout, _onNoAnswer);
      _ringLateTimer ??= Timer(RingRules.ringTimeout - noAnswerGrace, () {
        _ringLateTimer = null;
        _ringLate = true;
      });
    } else if (_hadRemote || _leaving) {
      _cancelRingTimers();
    }
  }

  void _cancelRingTimers() {
    _ringTimer?.cancel();
    _ringTimer = null;
    _ringLateTimer?.cancel();
    _ringLateTimer = null;
    _noAnswerTimer?.cancel();
    _noAnswerTimer = null;
  }

  /// Gudok va kutish to'xtaydi (tugash, suhbatdosh keldi).
  void _stopRinging() {
    _cancelRingTimers();
    _declineTimer?.cancel();
    _declineTimer = null;
    if (_ringbackOn) {
      _ringbackOn = false;
      unawaited(_tones.ringback(false));
    }
  }

  /// 60 s hech kim kelmadi: "Javob bermadi", gudok to'xtaydi.
  /// - Ikki kishilik qo'ng'iroq: backend uni o'zi tugatadi (MOBILE §7.3) —
  ///   [noAnswerGrace] davomida `call.ended` yoki suhbatdosh `missed` kutiladi
  ///   (holat ham bir marta so'raladi), `POST .../end` darhol yuborilmaydi:
  ///   u `missed` ni `cancelled` ga aylantirib, suhbatdoshni `call_missed`
  ///   bildirishnomasidan mahrum qilardi. Kelmasa — zaxira `POST .../end`.
  /// - Uchrashuv va Tezkor navbatchi advokat qo'ng'irog'i ([CallSession.autoEnd]
  ///   false — backend boshqa advokatga o'tkazishi mumkin): faqat xabar,
  ///   qo'ng'iroq davom etadi.
  void _onNoAnswer() {
    _ringTimer = null;
    _ringTimedOut = true;
    if (!ref.mounted || _leaving || _hadRemote || !session.isCaller) return;
    _update((s) => s.copyWith(unanswered: true));
    if (!_ringingOneToOne) return;
    _noAnswerTimer ??= Timer(noAnswerGrace, _noAnswerFallback);
    unawaited(_loadMeta());
  }

  /// Backend [noAnswerGrace] ichida qo'ng'iroqni tugatmadi (eski backend):
  /// chaqiruvchi o'zi tugatadi (`POST .../end`).
  void _noAnswerFallback() {
    _noAnswerTimer = null;
    if (!ref.mounted || _leaving || _hadRemote) return;
    _endWith(CallEndReason.noAnswer, end: true);
  }

  /// Ikki kishilik qo'ng'iroqda yagona taklif qilingan rad etdi (chaqiruvchi,
  /// hali hech kim kelmagan): "Rad etildi" [RingRules.declinedShow], keyin
  /// qo'ng'iroq hamma uchun tugatiladi. Uchrashuvda va Tezkor navbatchi
  /// advokat qo'ng'irog'ida ([CallSession.autoEnd] false) — faqat xabar
  /// ([CallViewState.declinedName]), qo'ng'iroq davom etadi.
  void _checkRejected() {
    if (!session.autoEnd) return;
    if (!session.isCaller || _hadRemote || _leaving || _declineTimer != null || state.rejected || !_oneToOne) return;
    final others = [
      for (final p in _roster)
        if (p.userId.isNotEmpty && p.userId != _me) p,
    ];
    if (others.isEmpty || others.any((p) => p.status != 'declined')) return;
    _update((s) => s.copyWith(rejected: true));
    _declineTimer = Timer(RingRules.declinedShow, () {
      _declineTimer = null;
      if (!ref.mounted || _leaving) return;
      _endWith(CallEndReason.declined, end: true);
    });
  }

  Future<void> _disconnect() async {
    try {
      await _room?.disconnect();
    } catch (_) {
      // Allaqachon uzilgan.
    }
  }

  // ── Bo'sh xona ─────────────────────────────────────────────────────

  void _startEmpty() {
    if (_emptyTimer != null) return;
    var left = emptyGraceSeconds;
    _update((s) => s.copyWith(emptyLeft: left));
    _emptyTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      left -= 1;
      if (left > 0) {
        _update((s) => s.copyWith(emptyLeft: left));
        return;
      }
      t.cancel();
      _emptyTimer = null;
      _update((s) => s.copyWith(clearEmptyLeft: true));
      _endEmpty();
    });
  }

  void _cancelEmpty() {
    _emptyTimer?.cancel();
    _emptyTimer = null;
    if (ref.mounted && state.emptyLeft != null) state = state.copyWith(clearEmptyLeft: true);
  }

  /// Hamma chiqib ketdi. Ikki kishilik qo'ng'iroq backendda ham yopiladi
  /// (chaqiruvchi — `end`, qatnashchi — `leave`): aks holda u "faol" qolib,
  /// keyingi qo'ng'iroq yangisini ochmaydi. Uchrashuvda — avvalgidek, faqat shu yerda.
  void _endEmpty() {
    if (_leaving) return;
    if (!_oneToOne) {
      _finish(CallEndReason.empty);
      return;
    }
    _endWith(CallEndReason.empty, end: session.isCaller);
  }

  // ── Backend bilan sinxronlash ─────────────────────────────────────

  void _startSignal() {
    final existing = _signal;
    if (existing != null) {
      // Qayta urinishdan keyin: xonaga yana "qo'shildim".
      existing.send('call.join');
      return;
    }
    if (_roomId.isEmpty || session.sessionId.isEmpty) return;
    final s = _repo.signalSocket(_roomId, session.sessionId);
    _signal = s;
    s.joined = true;
    _signalSub = s.types.listen(_onSignal);
    _signalFramesSub = s.frames.listen(_onSignalFrame);
    s.connect();
  }

  /// Signal socketidagi kadr butunligicha (haqiqiy socket avval turini —
  /// [_onSignal], keyin kadrni beradi): modullarga mazmuni bilan
  /// (`call.*` — takrorsiz, `/ws/users/me` nusxasi bilan bitta hodisa; MOBILE
  /// §7.2), yozib olish hodisasi — yozib olishga, suhbatdosh `missed` —
  /// "Javob bermadi".
  void _onSignalFrame(Map<String, dynamic> m) {
    _bus.addSignal(str(m['event']), m);
    if (_leaving || !ref.mounted) return;
    if (RecHooks.isRecordingEvent(str(m['event']))) _rec?.onServerEvent(m);
    _noteMissed(m);
  }

  /// Ro'yxat/holatni qayta o'qitadigan kadrlar. Web `CallRoom` signal
  /// socketidagi `call.*` oilasini ham xonaga uzatadi (pauza, davom etish,
  /// uzaytirish, videoga o'tish, ishtirokchilar) — hammasi holatni yangilaydi.
  static final _metaFrame = RegExp(r'^(participant|media|call)\.');

  void _onSignal(String type) {
    if (_leaving) return;
    if (type == 'call.extended') _noteExtended();
    if (type.contains('auto_ended')) {
      _finish(CallEndReason.timeLimit);
      return;
    }
    if (type == 'call.end' || type == 'call.ended') {
      _finish(_overReason());
      return;
    }
    if (type == 'call.upgraded_to_video') _promoteToVideo();
    if (_metaFrame.hasMatch(type)) unawaited(_loadMeta());
  }

  /// Davriy so'rov (birinchisi `_connect` da, ulanish bilan bir vaqtda).
  void _startMeta() {
    if (_roomId.isEmpty || session.sessionId.isEmpty) return;
    _metaTimer ??= Timer.periodic(metaEvery, (_) => unawaited(_loadMeta()));
  }

  /// Holatni o'qiydi va qo'llaydi ([_applyMeta]). O'qish davom etayotganda
  /// yana so'ralsa (hodisa keldi) — tugagach yana bir marta o'qiladi.
  Future<void> _loadMeta() async {
    if (_metaOff || _leaving || !ref.mounted || _roomId.isEmpty) return;
    if (_metaBusy) {
      _metaAgain = true;
      return;
    }
    _metaBusy = true;
    try {
      do {
        _metaAgain = false;
        final info = await _repo.call(_roomId, session.sessionId);
        if (!ref.mounted || _leaving) return;
        _applyMeta(info);
      } while (_metaAgain && ref.mounted && !_leaving && !_metaOff);
    } on ApiError catch (e) {
      if (e.isForbidden || e.isNotFound || e.isRouteMissing) _metaOff = true;
    } finally {
      _metaBusy = false;
      _metaAgain = false;
    }
  }

  /// Qo'ng'iroq holati (o'zim o'qiganim yoki modul amalining javobi —
  /// [CallMetaController.apply]): tugaganmi, ro'yxat, o'z qatorim, kim rad
  /// etdi, video, pauza. Modullar uchun [callMetaProvider] ga e'lon qilinadi.
  void _applyMeta(CallInfo info) {
    if (!ref.mounted || _leaving) return;
    _meta.publish(info);
    String? declined;
    for (final p in info.participants) {
      if (p.status != 'declined' || p.userId.isEmpty || p.userId == _me) continue;
      if (_declinedSeen.add(p.userId)) declined = p.name;
    }
    _roster = info.participants;
    // Suhbatdoshning taklifi `missed` (60 s, backend) — "Javob bermadi".
    if (session.isCaller &&
        !_hadRemote &&
        info.participants.any((p) => p.userId.isNotEmpty && p.userId != _me && p.status == 'missed')) {
      _missedSeen = true;
    }
    if (info.isOver) {
      // Rad etilgani (yoki javob bo'lmagani) uchun backend o'zi yopgan bo'lsa
      // ham — "Rad etildi" ("Javob bermadi").
      _finish(_overReason());
      return;
    }
    // Ikki kishilik qo'ng'iroqni backend o'zi tugatmoqda — `POST .../end` yo'q.
    if (_missedSeen && _ringingOneToOne) {
      _finish(CallEndReason.noAnswer);
      return;
    }
    if (_applyOwnRow(info)) return;
    // Yozib olish: tashkilotchi (ruxsat beruvchini aniqlash) va kech kirganda
    // web'dan boshlangan yozuv belgisi (kanalda `rec` kelgan bo'lsa — e'tiborsiz).
    _rec?.setHost(_hostOf(info));
    _rec?.setServerState(startedByUserId: info.recording.startedByUserId);
    final promote = !state.videoAllowed && (info.callType == 'video' || (info.quality?.videoEnabled ?? false));
    // Siyosat bir marta (ulanishda yo'q bo'lsa — shu yerdan); videoga o'tsa — video bilan.
    _ladder.adopt(info.quality);
    if (promote) _ladder.adopt(_ladder.policy?.withVideo());
    _update((s) => s.copyWith(declinedName: declined, videoAllowed: promote ? true : null));
    _applyPause(info.paused);
    _sync();
    _checkRejected();
  }

  /// Qo'ng'iroq tashkilotchisi (`role: host`; null — ro'yxatda yo'q).
  static String? _hostOf(CallInfo info) {
    for (final p in info.participants) {
      if (p.isHost && p.userId.isNotEmpty) return p.userId;
    }
    return null;
  }

  /// O'z qatorim. Backend LiveKit darajasida chiqarmaydi va ovozsiz
  /// qilmaydi — har mijoz o'z qatoriga qarab o'zi bajaradi (web `CallRoom`).
  /// `true` — qo'ng'iroq tugadi.
  bool _applyOwnRow(CallInfo info) {
    final mine = info.participant(_me);
    if (mine == null) return false;
    // `removed` — tashkilotchi chiqardi. `left` — boshqa joyda chiqdim; eski
    // (oldingi kirishdan qolgan) qatorga aldanmaslik uchun faqat shu sessiyada
    // ichkarida ko'rilgandan keyin va LiveKit ulanishi tiklanayotganda emas.
    if (mine.status == 'removed' || (mine.status == 'left' && _seenInCall && !_leftIgnored)) {
      _finish(mine.status == 'removed' ? CallEndReason.removed : CallEndReason.elsewhere);
      return true;
    }
    if (mine.status != 'left') _seenInCall = true;
    final prev = _prevMic;
    _prevMic = mine.micEnabled;
    // Tashkilotchi mikrofonimni o'zgartirdi (o'zim o'zgartirsam ro'yxat holatimga teng).
    if (prev == null || mine.micEnabled == prev || mine.micEnabled == state.micOn) return false;
    _update((s) => s.copyWith(hostMuted: !mine.micEnabled));
    if (_wasPaused) {
      _prePause = (mic: mine.micEnabled, cam: _prePause.cam);
    } else {
      unawaited(_setMic(mine.micEnabled));
    }
    return false;
  }

  /// Backend meni vaqtincha `left` deb yozgan bo'lishi mumkin: LiveKit qayta
  /// ulanmoqda, qayta urinish kutilmoqda yoki endigina qayta ulandi.
  bool get _leftIgnored =>
      state.phase == CallPhase.reconnecting ||
      state.phase == CallPhase.connecting ||
      state.phase == CallPhase.failed ||
      _leftGraceTimer != null;

  void _startLeftGrace() {
    _leftGraceTimer?.cancel();
    _leftGraceTimer = Timer(leftGrace, () => _leftGraceTimer = null);
  }

  Future<void> _setMic(bool on) async {
    final lp = _room?.localParticipant;
    if (lp == null) return;
    try {
      await lp.setMicrophoneEnabled(on);
    } catch (_) {
      // Ruxsat yo'q — holat `_sync` dan olinadi.
    }
    _sync();
  }

  /// Pauza (backend: "paused=true bo'lsa LiveKit publishni vaqtincha
  /// bloklang"): e'lon qilingan treklar o'chiriladi, ulanish uzilmaydi
  /// (qayta ulanishlar backendda muzokara halqasi hisoblanadi). Davom
  /// etganda pauzadan oldingi holat tiklanadi (ilova fonda bo'lsa kamera —
  /// qaytganda). Pauzada holat har 3 s da so'raladi.
  void _applyPause(bool paused) {
    // Pauzada yangi yozuv boshlanmaydi (ketayotgani jimlik bilan davom etadi).
    _rec?.setPaused(paused);
    final lp = _room?.localParticipant;
    if (paused) {
      if (_wasPaused) return;
      _wasPaused = true;
      _prePause = (mic: lp?.isMicrophoneEnabled() ?? false, cam: (lp?.isCameraEnabled() ?? false) || _bgCam);
      _bgCam = false;
      _update((s) => s.copyWith(paused: true));
      if (lp != null) unawaited(_holdTracks(lp));
      _pausePoll ??= Timer.periodic(pausedMetaEvery, (_) => unawaited(_loadMeta()));
      return;
    }
    if (!_wasPaused) return;
    _wasPaused = false;
    _pausePoll?.cancel();
    _pausePoll = null;
    final restoreMic = _prePause.mic && !state.hostMuted;
    var restoreCam = _prePause.cam;
    if (restoreCam && _linkAudioOnly) {
      // Aloqa sust — kamera tiklanganda zinapoya bilan qaytadi.
      _suspendVideo();
      restoreCam = false;
    } else if (restoreCam && _inBackground) {
      _bgCam = true;
      restoreCam = false;
    }
    _update((s) => s.copyWith(paused: false));
    if (lp != null) unawaited(_restoreTracks(lp, mic: restoreMic, cam: restoreCam));
  }

  Future<void> _holdTracks(lk.LocalParticipant lp) async {
    try {
      await lp.setMicrophoneEnabled(false);
    } catch (_) {
      // Hali e'lon qilinmagan.
    }
    try {
      await lp.setCameraEnabled(false);
    } catch (_) {
      // Hali e'lon qilinmagan.
    }
    _sync();
  }

  Future<void> _restoreTracks(lk.LocalParticipant lp, {required bool mic, required bool cam}) async {
    if (mic) {
      try {
        await lp.setMicrophoneEnabled(true);
      } catch (_) {
        // Ruxsat yo'q.
      }
    }
    if (cam && ref.mounted && !_leaving) {
      final background = _backgroundReady();
      if (background != null) await background;
      try {
        await lp.setCameraEnabled(true, cameraCaptureOptions: _cameraOptions());
      } catch (_) {
        // Kamera band yoki ruxsat yo'q.
      }
    }
    _sync();
  }

  void _promoteToVideo() {
    _ladder.adopt(_ladder.policy?.withVideo());
    if (ref.mounted && !state.videoAllowed) {
      state = state.copyWith(videoAllowed: true, upgradedToVideo: true);
    }
  }

  /// `call.*` hodisalari ([callEventsProvider]: `/ws/users/me` va signal
  /// socketi). Xona socketi ochilmaydi: pauza, uzaytirish va yozib olish
  /// hodisalari endi signal socketida va har
  /// qatnashchining `/ws/users/me` socketida ham keladi (MOBILE §7.2) —
  /// qo'ng'iroq paytida qo'shimcha socket kerak emas.
  void _listenEvents() {
    _busSub ??= _bus.events.listen(_onCallEvent);
  }

  /// Shu qo'ng'iroqqa tegishli `call.*` hodisasi (boshqa qo'ng'iroqniki va
  /// takrorlar shina darajasida tashlangan). Signal socketi kadrlari
  /// [_onSignal] da allaqachon ishlangan. Pauza, davom etish, uzaytirish va
  /// yozib olish — holat darhol yangilanadi: hodisada qo'ng'iroqning
  /// to'liq holati (`call`) bo'lsa — o'sha qo'llanadi ([_eventCall]), takror
  /// `GET` yuborilmaydi; bo'lmasa — qayta o'qiladi.
  void _onCallEvent(CallEvent e) {
    if (_leaving || !ref.mounted || e.source == CallEventSource.signal) return;
    // Yozib olish hodisasi — faqat yozib olishga (so'rov yuborilmaydi).
    if (RecHooks.isRecordingEvent(e.name)) _rec?.onServerEvent(e.payload);
    // Suhbatdoshning taklifi `missed` (60 s) — tugash sababi "Javob bermadi".
    _noteMissed(e.payload);
    if (_leaving) return;
    // Vaqt chegarasi tugadi (user/xona socketidagi `call.auto_ended`) — signal
    // socketidagi kabi "Uchrashuv vaqti tugadi" sababi bilan.
    if (e.name.contains('auto_ended')) {
      _finish(CallEndReason.timeLimit);
      return;
    }
    if (e.name == 'call.ended') {
      _finish(_overReason());
      return;
    }
    if (e.name == 'call.extended') _noteExtended();
    if (e.name == 'call.upgraded_to_video') _promoteToVideo();
    final fresh = _metaBusy ? null : _eventInfo(e.payload);
    if (fresh != null) {
      _meta.apply(fresh);
      return;
    }
    unawaited(_loadMeta());
  }

  /// Hodisadagi qo'ng'iroq holati (`{event, room_id, call_id, call, ...}` —
  /// MOBILE §7.2), faqat to'liq bo'lsa: shu qo'ng'iroqniki va holat,
  /// ishtirokchilar hamda pauza bor (qisman obyekt ro'yxatni yoki pauzani
  /// noto'g'ri o'zgartirmasin). Oxirgi `GET call` ustiga qo'yiladi: hodisada
  /// yo'q maydonlar (vaqt chegaralari va h.k.) o'sha javobdan qoladi,
  /// ko'rinish huquqlari (`permissions`) esa doim undan — ular har qatnashchiga
  /// alohida, hodisada boshqa odamniki bo'lishi mumkin. Holat hali o'qilmagan
  /// yoki obyekt to'liq emas — null (holat qayta o'qiladi).
  CallInfo? _eventInfo(Map<String, dynamic> payload) {
    final last = ref.read(callMetaProvider(session));
    final call = dict(payload['call']);
    if (last == null || call['participants'] is! List) return null;
    if (!call.containsKey('status') || !call.containsKey('paused')) return null;
    final id = str(call['id']).trim();
    if (id.isNotEmpty && id != session.sessionId) return null;
    return CallInfo.fromJson({...last.raw, ...call, 'permissions': last.raw['permissions']});
  }

  /// Uchrashuv uzaytirildi (`call.extended` — signal socketi yoki
  /// `/ws/users/me`, mazmunsiz ham): [CallViewState.extendedSeq] bir marta
  /// oshadi, ekran ikkala tomonda "Uchrashuv uzaytirildi" deydi. Ikkinchi
  /// socketdagi nusxasi ([extendedQuietFor] ichida) sanalmaydi.
  void _noteExtended() {
    if (_extendedQuiet != null || !ref.mounted || _leaving) return;
    _extendedQuiet = Timer(extendedQuietFor, () => _extendedQuiet = null);
    _update((s) => s.copyWith(extendedSeq: s.extendedSeq + 1));
  }

  /// O'z mikrofon/kamera holatimni backend ro'yxatiga yozadi.
  void _syncSelf(Map<String, dynamic> patch) {
    if (_roomId.isEmpty || _me.isEmpty || session.sessionId.isEmpty) return;
    unawaited(() async {
      try {
        final r = await _repo.updateSelf(_roomId, session.sessionId, _me, patch);
        if (ref.mounted && !state.videoAllowed && r.promotedToVideo) {
          _ladder.adopt(r.quality ?? _ladder.policy?.withVideo());
          state = state.copyWith(videoAllowed: true);
        }
      } on ApiError {
        // Ro'yxat keyingi so'rovda yangilanadi.
      }
    }());
  }

  // ── Ilova foni ─────────────────────────────────────────────────────

  void _watchApp() {
    if (_life != null) return;
    _life = AppLifecycleListener(onStateChange: _onAppState);
    final now = WidgetsBinding.instance.lifecycleState;
    if (now == AppLifecycleState.paused || now == AppLifecycleState.hidden) _inBackground = true;
  }

  void _onAppState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      _toBackground();
    } else if (s == AppLifecycleState.resumed) {
      _toForeground();
    }
  }

  /// Fonda iOS kamerani to'xtatadi (Android'da ham kamera kerak emas): o'zimiz
  /// o'chirib, xonaga bildiramiz — boshqa tomonda kadr qotib qolmasin.
  void _toBackground() {
    if (_inBackground) return;
    _inBackground = true;
    if (_leaving || !ref.mounted) return;
    final lp = _room?.localParticipant;
    if (lp == null || !lp.isCameraEnabled()) return;
    _bgCam = true;
    unawaited(_cameraOff(lp));
  }

  /// Ilovaga qaytdi: fonga o'tganda yoqiq bo'lgan kamera yana yoqiladi (pauza
  /// bo'lsa — pauza tugaganda).
  void _toForeground() {
    if (!_inBackground) return;
    _inBackground = false;
    final want = _bgCam;
    _bgCam = false;
    if (!want || _leaving || !ref.mounted || !state.isActive) return;
    if (_linkAudioOnly) {
      // Aloqa hali sust — kamera tiklanganda zinapoya bilan qaytadi.
      _suspendVideo();
      return;
    }
    if (_wasPaused) {
      _prePause = (mic: _prePause.mic, cam: true);
      return;
    }
    final lp = _room?.localParticipant;
    if (lp != null) unawaited(_cameraOn(lp));
  }

  Future<void> _cameraOff(lk.LocalParticipant lp) async {
    _update((s) => s.copyWith(camBusy: true));
    try {
      await lp.setCameraEnabled(false);
    } catch (_) {
      // Allaqachon o'chgan.
    }
    _update((s) => s.copyWith(camBusy: false));
    _syncSelf({'camera_enabled': false});
    _sync();
  }

  Future<void> _cameraOn(lk.LocalParticipant lp) async {
    _update((s) => s.copyWith(camBusy: true));
    final background = _backgroundReady();
    if (background != null) await background;
    var on = false;
    try {
      await lp.setCameraEnabled(true, cameraCaptureOptions: _cameraOptions());
      on = true;
    } catch (_) {
      // Kamera band (boshqa ilova) yoki ruxsat olib qo'yilgan.
    }
    _update((s) => s.copyWith(camBusy: false));
    if (!ref.mounted) return;
    // Yoqilayotganda yana fonga o'tdi, pauza boshlandi yoki aloqa "faqat
    // ovoz"ga tushdi.
    if (on && (_leaving || _wasPaused || _inBackground || _linkAudioOnly)) {
      if (_wasPaused) {
        _prePause = (mic: _prePause.mic, cam: true);
      } else if (_inBackground) {
        _bgCam = true;
      } else if (_linkAudioOnly && !_leaving) {
        _suspendVideo();
      }
      try {
        await lp.setCameraEnabled(false);
      } catch (_) {
        // Allaqachon o'chgan.
      }
      _sync();
      return;
    }
    if (on) _syncSelf({'camera_enabled': true});
    _sync();
  }

  // ── Telefon tomoni va yozuv ────────────────────────────────────────

  void _onState(CallViewState? prev, CallViewState next) {
    _syncDevice(next);
    _syncRecord(next);
    _syncRinging(next);
    // Tugash ohangi — ulangan qo'ng'iroq tugaganda (men tugatsam ham).
    if (next.phase == CallPhase.ended && prev?.phase != CallPhase.ended && _everConnected) {
      unawaited(_tones.tone(CallTone.end));
    }
  }

  /// Video rejim: siyosat videoga ruxsat bergan yoki kimdir kamerani yoqqan
  /// (Live Activity'dagi qoida bilan bir xil).
  static bool _videoMode(CallViewState s) => s.videoAllowed || s.camOn || s.peers.any((p) => p.video != null);

  /// Bildirishnomada faqat suhbatdosh ismi (bir marta bilingach o'zgarmaydi);
  /// u hali noma'lum bo'lsa — qo'ng'iroq nomi.
  String _deviceTitle(CallViewState s) {
    if (_peerName.isEmpty) {
      for (final p in s.peers) {
        final n = p.name.trim();
        if (n.isNotEmpty) {
          _peerName = n;
          break;
        }
      }
    }
    return _peerName.isNotEmpty ? _peerName : session.title.trim();
  }

  /// Qo'ng'iroq davomida (ulangandan keyin): xizmat va bildirishnoma, video'da
  /// ekran yoniq, audio'da (karnay o'chiq, quloqchin yo'q) yaqinlik sensori.
  /// Bir xil holat qayta yuborilmaydi.
  void _syncDevice(CallViewState s) {
    if (!_everConnected || _leaving || !s.isActive) {
      _deviceOff();
      return;
    }
    final video = _videoMode(s);
    final info = CallDeviceInfo(title: _deviceTitle(s), video: video, muted: !s.micOn, startedAt: s.startedAt);
    final sent = _deviceSent;
    if (sent == null) {
      _deviceSent = info;
      unawaited(_device.start(_owner, info));
    } else if (info != sent) {
      _deviceSent = info;
      unawaited(_device.update(_owner, info));
    }
    _screenOn(video);
    _proximity(!video && !s.speakerOn && !_headset);
  }

  void _deviceOff() {
    _screenOn(false);
    _proximity(false);
    if (_deviceSent == null) return;
    _deviceSent = null;
    unawaited(_device.stop(_owner));
  }

  void _screenOn(bool on) {
    if (on == _screenOnSent) return;
    _screenOnSent = on;
    unawaited(_device.keepScreenOn(_owner, on));
  }

  void _proximity(bool on) {
    if (on == _proximitySent) return;
    _proximitySent = on;
    unawaited(_device.proximity(_owner, on));
  }

  /// Bildirishnoma tugmalari (Android).
  void _onDeviceAction(CallDeviceAction a) {
    if (!ref.mounted || _leaving || !_device.owns(_owner)) return;
    switch (a) {
      case CallDeviceAction.mute:
        unawaited(toggleMic());
      case CallDeviceAction.end:
        unawaited(hangUp());
    }
  }

  void _watchAudioRoute() {
    if (_routeSub != null) return;
    try {
      _routeSub = _media.deviceChanges.listen((_) => unawaited(_refreshHeadset()));
    } catch (_) {
      // Qurilma ro'yxati yo'q — quloqchin hisobga olinmaydi.
    }
    unawaited(_refreshHeadset());
  }

  Future<void> _refreshHeadset() async {
    bool on;
    try {
      on = await _media.headsetConnected();
    } catch (_) {
      on = false;
    }
    if (!ref.mounted || on == _headset) return;
    _headset = on;
    _syncDevice(state);
  }

  /// Davom etayotgan qo'ng'iroq yozuvi (token YO'Q) — ilova o'ldirilsa yoki
  /// aloqa uzilsa, keyingi ochilishda qaytishni taklif qilish uchun.
  void _syncRecord(CallViewState s) {
    final prefs = _prefs;
    if (prefs == null || _roomId.isEmpty || session.sessionId.isEmpty || !_everConnected || _leaving) return;
    if (!s.isActive && !(s.phase == CallPhase.failed && s.dropped)) return;
    final record = <String, Object?>{
      'room_id': _roomId,
      'call_id': session.sessionId,
      'call_type': session.isVideo || s.videoAllowed ? 'video' : 'audio',
      'is_caller': session.isCaller,
      'title': session.title.trim(),
      'started_at': s.startedAt?.millisecondsSinceEpoch,
      // Yozuv egasi: boshqa hisobga "qaytasizmi?" taklif qilinmasin.
      'user_id': _me,
    };
    final sent = _recordSent;
    if (sent != null && record.entries.every((e) => sent[e.key] == e.value)) return;
    _recordSent = record;
    unawaited(prefs.setActiveCall({...record, 'saved_at': DateTime.now().millisecondsSinceEpoch}));
  }

  void _clearRecord() {
    if (_recordSent == null) return;
    _recordSent = null;
    unawaited(_prefs?.clearActiveCall(callId: session.sessionId));
  }

  /// [f] tugaguncha, lekin ko'pi bilan [limit] kutadi (xatosi yutiladi).
  Future<void> _within(Future<void> f, Duration limit) {
    final done = Completer<void>();
    late final ({Timer timer, Completer<void> done}) wait;
    void finish() {
      wait.timer.cancel();
      _waits.remove(wait);
      if (!done.isCompleted) done.complete();
    }

    wait = (timer: Timer(limit, finish), done: done);
    _waits.add(wait);
    unawaited(f.then<void>((_) => finish(), onError: (Object _) => finish()));
    return done.future;
  }

  // ── Tozalash ───────────────────────────────────────────────────────

  void _onDispose() {
    _watcher.callEnded(session.sessionId);
    _metaTimer?.cancel();
    _pausePoll?.cancel();
    _emptyTimer?.cancel();
    _leftGraceTimer?.cancel();
    _rejoinQuiet?.cancel();
    _rungCooldown?.cancel();
    _rungCooldown = null;
    _rungPending = null;
    _stopRinging();
    for (final w in _waits.toList()) {
      w.timer.cancel();
      if (!w.done.isCompleted) w.done.complete();
    }
    _waits.clear();
    _life?.dispose();
    // Yozuv hali ketayotgan bo'lsa — yozuvchi uni oxirigacha saqlaydi (keepAlive).
    _rec?.dispose();
    _rec = null;
    _extendedQuiet?.cancel();
    _extendedQuiet = null;
    unawaited(_signalFramesSub?.cancel());
    unawaited(_busSub?.cancel());
    _meta.unbind();
    _data.detach();
    unawaited(_signalSub?.cancel());
    unawaited(_deviceSub?.cancel());
    unawaited(_routeSub?.cancel());
    // Tugatish tugmasisiz yopildi (ekran, hisobdan chiqish, ilova qulfi...):
    // backend qo'ng'iroqni "faol" deb saqlab qolmasin — signal va leave/end
    // shu yerda, BIR marta (`_repo` build'da olingan).
    if (!_farewellDone) _goodbye();
    _clearRecord();
    _deviceOff();
    final signal = _signal;
    _signal = null;
    if (signal != null) unawaited(signal.dispose());
    unawaited(_disposeRoom());
  }

  Future<void> _disposeRoom() async {
    final room = _room;
    final events = _events;
    _room = null;
    _events = null;
    _connected = false;
    if (room == null) return;
    _data.detach();
    room.removeListener(_sync);
    await events?.dispose();
    try {
      await room.disconnect();
    } catch (_) {
      // Allaqachon uzilgan.
    }
    try {
      await room.dispose();
    } catch (_) {
      // Allaqachon tozalangan.
    }
  }
}

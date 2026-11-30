import 'dart:async';
import 'dart:collection';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_room_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_signal_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_patch_result.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';

/// Qo'ng'iroq testlari uchun umumiy soxtalar (tarmoqsiz, LiveKit'siz).

/// `/ws/users/me` o'rniga: test hodisalarni o'zi yuboradi.
class FakeUserSocket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();

  void emit(Map<String, dynamic> e) => _events.add(e);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<Map<String, dynamic>> on(String prefix) => events.where((m) => str(m['event']).startsWith(prefix));
  @override
  Stream<void> get reconnected => const Stream.empty();
  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();
  @override
  bool get isOpen => true;
  @override
  void start() {}
  @override
  void stop() {}
  @override
  Future<void> reconnectNow() async {}
  @override
  Future<void> dispose() => _events.close();
}

/// Qo'ng'iroq API'si o'rniga: chaqiruvlarni yozib oladi.
class FakeCallsRepository implements CallsRepository {
  FakeCallsRepository({
    this.invites = const [],
    this.joinCreds = const {
      'livekit_url': 'wss://lk.example/livekit',
      'livekit_token': 'join-tok',
      'livekit_room': 'lk',
    },
    this.onCall,
    this.log,
  });

  /// `GET /calls/invited` javobi.
  List<InvitedCall> invites;

  /// `GET .../join-token` javobi.
  Map<String, dynamic> joinCreds;

  /// `GET .../calls/{call}` javobi; null — 404 (taklif qilingan, lekin xona
  /// a'zosi emas: qayta so'ralmaydi).
  Future<CallInfo> Function(String roomId, String callId)? onCall;

  /// Umumiy tartib jurnali (`GET call` — so'rov yuborildi).
  final List<String>? log;

  final declined = <String>[];
  final joined = <String>[];

  /// Tugatilgan qo'ng'iroqlar (`hangUp` — `isCaller` bilan: true — hamma
  /// uchun tugatish, false — qatnashchi chiqdi).
  final hungUp = <({String callId, bool isCaller})>[];

  /// `leave` — tashkilotchi uchrashuvni tugatmasdan chiqdi.
  final left = <String>[];

  /// `PATCH .../participants/{me}` tanalari.
  final patches = <Map<String, dynamic>>[];

  /// Yaratilgan signal socketlari.
  final sockets = <FakeSignalSocket>[];
  int invitedCalls = 0;
  int callReads = 0;

  /// join-token xatosi (null — muvaffaqiyat) va uni ushlab turish.
  Object? joinError;
  Completer<void>? joinGate;

  @override
  Future<List<InvitedCall>> invited() async {
    invitedCalls++;
    return invites;
  }

  @override
  Future<CallInfo> call(String roomId, String callId) async {
    callReads++;
    log?.add('GET call');
    final answer = onCall;
    if (answer == null) throw ApiError(404);
    return answer(roomId, callId);
  }

  @override
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async {
    joined.add('$roomId/$callId');
    final gate = joinGate;
    if (gate != null) await gate.future;
    final error = joinError;
    if (error != null) throw error;
    return CallsRepository.joinSession(
      joinCreds,
      roomId: roomId,
      callId: callId,
      callType: callType,
      title: title,
      isCaller: isCaller,
    );
  }

  @override
  Future<void> decline(String roomId, String callId, String userId) async => declined.add('$roomId/$callId/$userId');

  @override
  Future<CallPatchResult> updateSelf(String roomId, String callId, String userId, Map<String, dynamic> patch) async {
    patches.add(patch);
    return CallPatchResult.fromJson(null);
  }

  @override
  Future<void> hangUp(CallSession s) async => hungUp.add((callId: s.sessionId, isCaller: s.isCaller));

  @override
  Future<void> leave(CallSession s) async => left.add(s.sessionId);

  @override
  CallSignalSocket signalSocket(String roomId, String callId) {
    final s = FakeSignalSocket(roomId: roomId, callId: callId);
    sockets.add(s);
    return s;
  }
}

/// `CallInfo` — `GET .../calls/{call}` javobi. [people] — `user_id: status`.
CallInfo fakeCallInfo({String status = 'active', Map<String, String> people = const {}, bool paused = false}) =>
    CallInfo.fromJson({
      'id': 'call-1',
      'room_id': 'room-1',
      'status': status,
      'paused': paused,
      'participants': [
        for (final e in people.entries) {'user_id': e.key, 'name': 'Ism ${e.key}', 'status': e.value},
      ],
    });

/// Qo'ng'iroq signal socketi o'rniga (`/ws/secure-chats/.../calls/...`).
class FakeSignalSocket implements CallSignalSocket {
  FakeSignalSocket({required this.roomId, required this.callId});

  @override
  final String roomId;
  @override
  final String callId;
  @override
  bool joined = false;

  /// Socket ochiq (`send` yuboradi).
  bool open = true;
  bool connected = false;
  bool disposed = false;

  /// Yuborilgan hodisalar (`call.join`, `call.leave`, `call.end`).
  final sent = <String>[];
  final _types = StreamController<String>.broadcast();
  final _frames = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<String> get types => _types.stream;

  @override
  Stream<Map<String, dynamic>> get frames => _frames.stream;

  @override
  void connect() => connected = true;

  @override
  bool send(String event) {
    if (!open || disposed) return false;
    sent.add(event);
    return true;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _types.close();
    await _frames.close();
  }

  /// Xonadan kadr keldi.
  void frame(String type) => _types.add(type);

  /// Xonadan mazmunli kadr keldi (haqiqiy socketdagidek: avval turi, keyin
  /// butun kadr — `{...m, 'event': turi}`).
  void framePayload(String type, Map<String, dynamic> m) {
    _types.add(type);
    _frames.add({...m, 'event': type});
  }
}

/// LiveKit'ning o'zimiz ishlatadigan qismi soxtasi ([CallController] xonasi).
class FakeCallMedia extends CallMedia {
  FakeCallMedia({List<String>? log}) : log = log ?? <String>[];

  /// Umumiy tartib jurnali (`connect`, `mic:on`, `cam:off`, `speaker:false` ...).
  final List<String> log;
  final rooms = <FakeLkRoom>[];

  /// Har yangi xona yaratilganda (ulanishni ushlab turish, xato va h.k.).
  void Function(FakeLkRoom room)? onRoom;
  bool headset = false;
  final _changes = StreamController<void>.broadcast();

  FakeLkRoom get room => rooms.last;

  /// Audio qurilmalar o'zgardi (quloqchin ulandi/uzildi).
  void routeChanged() => _changes.add(null);

  @override
  lk.Room createRoom(lk.RoomOptions options) {
    final r = FakeLkRoom(log);
    rooms.add(r);
    onRoom?.call(r);
    return r;
  }

  @override
  bool get canSwitchSpeaker => true;

  @override
  Future<void> setSpeaker(bool on) async => log.add('speaker:$on');

  @override
  Future<int> cameraCount() async => 2;

  @override
  Future<bool> headsetConnected() async => headset;

  @override
  Stream<void> get deviceChanges => _changes.stream;
}

/// LiveKit xonasi o'rniga: ulanish, ishtirokchilar va hodisalar test qo'lida.
class FakeLkRoom implements lk.Room {
  FakeLkRoom(this.log) : local = FakeLocalParticipant(log);

  final List<String> log;
  final FakeLocalParticipant local;

  @override
  final events = lk.EventsEmitter<lk.RoomEvent>();
  final _remotes = <String, lk.RemoteParticipant>{};
  final _listeners = <VoidCallback>[];

  /// Ulanish shu tugaguncha kutadi (null — darhol).
  Completer<void>? connectGate;
  bool failConnect = false;
  bool connected = false;
  bool disposed = false;

  @override
  lk.EventsListener<lk.RoomEvent> createListener({bool synchronized = false}) =>
      lk.EventsListener<lk.RoomEvent>(events, synchronized: synchronized);

  @override
  Future<void> connect(
    String url,
    String token, {
    lk.ConnectOptions? connectOptions,
    lk.RoomOptions? roomOptions,
    lk.FastConnectOptions? fastConnectOptions,
  }) async {
    log.add('connect');
    final gate = connectGate;
    if (gate != null) await gate.future;
    if (failConnect) throw Exception('join failed');
    connected = true;
  }

  @override
  lk.LocalParticipant? get localParticipant => connected ? local : null;

  @override
  lk.ConnectionState get connectionState => connected ? lk.ConnectionState.connected : lk.ConnectionState.disconnected;

  @override
  UnmodifiableMapView<String, lk.RemoteParticipant> get remoteParticipants => UnmodifiableMapView(_remotes);

  @override
  Future<void> disconnect() async {
    if (!connected) return;
    connected = false;
    log.add('disconnect');
    emit(lk.RoomDisconnectedEvent(reason: lk.DisconnectReason.clientInitiated));
  }

  @override
  Future<bool> dispose() async {
    disposed = true;
    await events.dispose();
    return true;
  }

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  void notifyListeners() {
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  /// Hodisa (LiveKit kabi — tinglovchilarga keyingi microtask'da yetadi).
  void emit(lk.RoomEvent e) {
    if (events.isDisposed) return;
    // ignore: invalid_use_of_internal_member
    events.emit(e);
  }

  /// Suhbatdosh kirdi ([metadata] — LiveKit token metama'lumoti, rol).
  void join(String identity, {String name = '', String? metadata}) {
    final p = FakeRemoteParticipant(identity, name)..metadata = metadata;
    _remotes[identity] = p;
    emit(lk.ParticipantConnectedEvent(participant: p));
    notifyListeners();
  }

  /// Suhbatdosh chiqdi.
  void leave(String identity) {
    final p = _remotes.remove(identity);
    if (p == null) return;
    emit(lk.ParticipantDisconnectedEvent(participant: p));
    notifyListeners();
  }

  void reconnecting() => emit(const lk.RoomReconnectingEvent());
  void reconnected() => emit(const lk.RoomReconnectedEvent());

  /// LiveKit urinishlari tugadi.
  void drop([lk.DisconnectReason reason = lk.DisconnectReason.reconnectAttemptsExceeded]) {
    connected = false;
    _remotes.clear();
    emit(lk.RoomDisconnectedEvent(reason: reason));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// O'zim (mikrofon va kamera). Ruxsat oynasini [micGate] / [camGate] bilan
/// ushlab turish mumkin.
class FakeLocalParticipant implements lk.LocalParticipant {
  FakeLocalParticipant(this.log);

  final List<String> log;
  bool mic = false;
  bool cam = false;
  Completer<void>? micGate;
  Completer<void>? camGate;
  bool micFails = false;
  bool camFails = false;

  @override
  String identity = 'u-client';

  @override
  Future<lk.LocalTrackPublication?> setMicrophoneEnabled(
    bool enabled, {
    lk.AudioCaptureOptions? audioCaptureOptions,
  }) async {
    log.add(enabled ? 'mic:on' : 'mic:off');
    if (enabled) {
      final gate = micGate;
      if (gate != null) await gate.future;
      if (micFails) throw Exception('mic denied');
    }
    mic = enabled;
    return null;
  }

  @override
  Future<lk.LocalTrackPublication?> setCameraEnabled(
    bool enabled, {
    lk.CameraCaptureOptions? cameraCaptureOptions,
  }) async {
    log.add(enabled ? 'cam:on' : 'cam:off');
    if (enabled) {
      final gate = camGate;
      if (gate != null) await gate.future;
      if (camFails) throw Exception('camera denied');
    }
    cam = enabled;
    return null;
  }

  /// Data kanaliga yuborilganlar.
  final published = <({List<int> data, bool? reliable, List<String>? to})>[];
  bool publishFails = false;

  /// Har yuborilgan paket (tartibni umumiy jurnalga yozish uchun).
  void Function(List<int> data)? onPublish;

  @override
  Future<void> publishData(List<int> data, {bool? reliable, List<String>? destinationIdentities, String? topic}) async {
    if (publishFails) throw Exception('data channel closed');
    published.add((data: data, reliable: reliable, to: destinationIdentities));
    onPublish?.call(data);
  }

  @override
  bool isMicrophoneEnabled() => mic;

  @override
  bool isCameraEnabled() => cam;

  /// E'lon qilingan treklar yo'q (yozib olishning ovoz manbalari bo'sh).
  @override
  lk.LocalTrackPublication? getTrackPublicationBySource(lk.TrackSource source) => null;

  @override
  List<lk.LocalTrackPublication<lk.LocalVideoTrack>> get videoTrackPublications => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Suhbatdosh (LiveKit identity = backend `user_id`).
class FakeRemoteParticipant implements lk.RemoteParticipant {
  FakeRemoteParticipant(this.identity, this.name);

  @override
  String identity;

  @override
  final String name;

  @override
  bool get isSpeaking => false;

  @override
  bool get isMuted => false;

  @override
  List<lk.RemoteTrackPublication<lk.RemoteVideoTrack>> get videoTrackPublications => const [];

  @override
  List<lk.RemoteTrackPublication<lk.RemoteAudioTrack>> get audioTrackPublications => const [];

  /// LiveKit token metama'lumoti (`{"role": "advokat"}`; null — yo'q).
  @override
  String? metadata;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `tezkor/call_device` kanali: native'ga yetgan chaqiruvlar yoziladi,
/// [press] — native bildirishnoma tugmasi. [device] — shu kanaldagi haqiqiy
/// [CallDevice] (testda yoqilgan).
class FakeDeviceChannel {
  FakeDeviceChannel() {
    _messenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      if (failing.contains(c.method)) throw PlatformException(code: 'call_device_error');
      return answers[c.method] ?? true;
    });
  }

  static const channel = MethodChannel(CallDevice.channelName);

  static TestDefaultBinaryMessenger get _messenger => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final calls = <MethodCall>[];

  /// Metod javoblari (standart — true).
  final answers = <String, Object?>{};

  /// Native xato beradigan metodlar.
  final failing = <String>{};

  late final device = CallDevice(channel: channel, enabled: true);

  /// Chaqirilgan metodlar ketma-ketligi.
  List<String> get methods => [for (final c in calls) c.method];

  /// [method] ning argumentlari (tartib bilan).
  List<Map<Object?, Object?>> argsOf(String method) => [
    for (final c in calls)
      if (c.method == method) (c.arguments as Map?) ?? const {},
  ];

  /// Bildirishnomadagi tugma bosildi (native → Dart `action {name}`).
  Future<void> press(String name) => _messenger.handlePlatformMessage(
    CallDevice.channelName,
    const StandardMethodCodec().encodeMethodCall(MethodCall('action', {'name': name})),
    (_) {},
  );

  void dispose() {
    _messenger.setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  }
}

TestDefaultBinaryMessenger get _testMessenger => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// `tezkor/call_tones` kanali: native'ga yetgan chaqiruvlar qisqa yozuv
/// bilan ([log]: `ringtone:on`, `ringback:off`, `tone:join`, `vibrate:ring`,
/// `stopAll`). [tones] — shu kanaldagi haqiqiy [CallTones] (yoqilgan).
class FakeTonesChannel {
  FakeTonesChannel() {
    _testMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return true;
    });
  }

  static const channel = MethodChannel(CallTones.channelName);

  final calls = <MethodCall>[];

  late final tones = CallTones(channel: channel, enabled: true);

  static String describe(MethodCall c) {
    final args = (c.arguments as Map?) ?? const {};
    return switch (c.method) {
      'ringtone' || 'ringback' => '${c.method}:${args['on'] == true ? 'on' : 'off'}',
      'tone' => 'tone:${args['kind']}',
      'vibrate' => 'vibrate:${args['pattern']}',
      _ => c.method,
    };
  }

  List<String> get log => [for (final c in calls) describe(c)];

  void clear() => calls.clear();

  void dispose() => _testMessenger.setMockMethodCallHandler(channel, null);
}

/// `tezkor/call_notify` kanali (Android): chaqiruvlar yoziladi ([answers] —
/// metod javoblari, standart true); [send] — native → Dart hodisa.
class FakeNotifyChannel {
  FakeNotifyChannel() {
    _testMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return answers.containsKey(c.method) ? answers[c.method] : true;
    });
  }

  static const channel = MethodChannel(CallNotify.channelName);

  final calls = <MethodCall>[];
  final answers = <String, Object?>{};

  late final notify = CallNotify(channel: channel, enabled: true);

  List<String> get methods => [for (final c in calls) c.method];

  /// [method] ning argumentlari (tartib bilan).
  List<Map<Object?, Object?>> argsOf(String method) => [
    for (final c in calls)
      if (c.method == method) (c.arguments as Map?) ?? const {},
  ];

  /// Native → Dart (`answer` | `decline` | `opened`). Natija — Dart javobi:
  /// `ok` — muvaffaqiyat, `missing` — `notImplemented`.
  Future<String> send(String method, Map<String, Object?> args) async {
    final reply = Completer<ByteData?>();
    await _testMessenger.handlePlatformMessage(
      CallNotify.channelName,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      reply.complete,
    );
    final data = await reply.future;
    if (data == null) return 'missing';
    const StandardMethodCodec().decodeEnvelope(data);
    return 'ok';
  }

  void dispose() {
    _testMessenger.setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  }
}

/// Qo'ng'iroq xonasi socketi o'rniga (`/ws/secure-chats/{room}`).
class FakeRoomSocket implements CallRoomSocket {
  FakeRoomSocket(this.roomId);

  final String roomId;
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  bool connected = false;
  bool disposed = false;

  /// Xonadan `call.*` kadri.
  void emit(Map<String, dynamic> frame) => _events.add(frame);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  void connect() => connected = true;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _events.close();
  }
}

/// Ochilgan xona socketlarini yozib oladi ([CallRoomSockets] o'rniga).
class FakeRoomSockets implements CallRoomSockets {
  final opened = <FakeRoomSocket>[];

  FakeRoomSocket get last => opened.last;

  @override
  CallRoomSocket? open(String roomId) {
    final s = FakeRoomSocket(roomId);
    opened.add(s);
    return s;
  }
}

/// Soxta soat (testWidgets) va haqiqiy navbat: LiveKit tozalashi (obunani
/// bekor qilish) ildiz zonadagi tayyor Future'ni kutadi — u soxta soat bilan
/// emas, haqiqiy navbatda bajariladi. Shuning uchun `retry()` kabi
/// chaqiruvlar `await` qilinmaydi: avval shu yerda haqiqiy navbatga yo'l
/// beriladi, keyin soxta microtask'lar o'tkaziladi.
Future<void> settleCall(WidgetTester tester, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(Duration.zero);
  }
}

/// Kirgan mijoz (`u-client`).
class SignedInClient extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-client', 'role': 'client', 'name': 'Aziz'}),
  );
}

/// `app.dart` dagi delegatlar bilan router ilovasi; [builder] — butun
/// ilovani o'raydigan vidjet (masalan `IncomingCallListener`),
/// [overrides] — qo'shimcha soxtalar.
Widget callTestApp(
  GoRouter router, {
  required FakeUserSocket socket,
  required FakeCallsRepository repo,
  TransitionBuilder? builder,
  List<Override> overrides = const [],
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    sessionProvider.overrideWith(SignedInClient.new),
    userSocketProvider.overrideWithValue(socket),
    callsRepositoryProvider.overrideWithValue(repo),
    ...overrides,
  ],
  child: MaterialApp.router(
    routerConfig: router,
    builder: builder,
    locale: const Locale('uz'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
  ),
);

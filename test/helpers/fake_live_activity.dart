import 'dart:async';

import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';

/// Rejalashtirilgan Live Activity ([FakeLiveActivityService.schedule]).
class FakeSchedule {
  const FakeSchedule({
    required this.header,
    required this.content,
    required this.startAt,
    required this.alert,
    this.staleAt,
  });

  final LiveHeader header;
  final LiveContent content;
  final DateTime startAt;
  final LiveAlert alert;
  final DateTime? staleAt;
}

/// Testlar uchun Live Activity xizmati: native kanal yo'q, chaqiruvlar
/// yoziladi va "ochiq" Live Activity'lar xotirada saqlanadi
/// (`liveActivityProvider.overrideWithValue(FakeLiveActivityService())`).
///
/// iOS qoidalari ham taqlid qilinadi:
/// - [foreground] false — yangi Live Activity ochilmaydi
///   ([LiveError.visibility]), ochiqlari yangilanaveradi;
/// - [failShow] — yangi Live Activity shu xato bilan ochilmaydi (`denied`,
///   `limit`...);
/// - [canSchedule] — iOS 26+ (rejalashtirish); [schedule] — [pendingKeys] ga,
///   vaqti kelganda testning o'zi [startScheduled] chaqiradi;
/// - [emitEnablement] — foydalanuvchi sozlamada yoqdi/o'chirdi.
class FakeLiveActivityService extends LiveActivityService {
  FakeLiveActivityService() : super(enabled: false);

  /// Ochiq Live Activity'lar: `kind:refId` → oxirgi holat.
  final open = <String, LiveContent>{};

  /// Ochilganda berilgan sarlavhalar.
  final headers = <String, LiveHeader>{};

  /// Yakunlanganlar: `kind:refId` → yakuniy holat (null — holatsiz).
  final ended = <String, LiveContent?>{};

  /// Hamma chaqiruvlar ketma-ketligi (`show u1`, `update u1`, `end u1`,
  /// `schedule u1`...).
  final log = <String>[];

  /// Alert bilan yuborilgan yangilanishlar.
  final alerts = <String, LiveAlert>{};

  /// Ilova old fonda: iOS yangi Live Activity'ni faqat shunda ochadi.
  bool foreground = true;

  /// Yangi Live Activity ochilmasin — shu xato bilan (null — ochiladi).
  LiveError? failShow;

  /// iOS 26+ (rejalashtirish mumkin).
  bool canSchedule = true;

  /// Rejalashtirilganlar: `kind:refId` → so'rov (oxirgisi).
  final scheduled = <String, FakeSchedule>{};

  /// Hali boshlanmagan (rejalashtirilgan) Live Activity'lar.
  final pendingKeys = <String>{};

  /// Xatolar ([errorOf]).
  final liveErrors = <String, LiveError>{};
  LiveError? _lastErrorValue;

  final _enablementFake = StreamController<bool>.broadcast();

  static String key(LiveKind kind, String refId) => '${kind.name}:$refId';

  LiveContent? contentOf(LiveKind kind, String refId) => open[key(kind, refId)];

  @override
  LiveError? get lastError => _lastErrorValue;

  @override
  LiveError? errorOf(LiveKind kind, String refId) => liveErrors[key(kind, refId)];

  @override
  Stream<bool> get enablementChanges => _enablementFake.stream;

  /// Foydalanuvchi sozlamada Live Activity'ni yoqdi/o'chirdi.
  void emitEnablement(bool enabled) => _enablementFake.add(enabled);

  /// Tizim rejalashtirilganini ochdi (vaqti keldi).
  void startScheduled(LiveKind kind, String refId) {
    final k = key(kind, refId);
    final s = scheduled[k];
    if (s == null || !pendingKeys.remove(k)) return;
    headers[k] = s.header;
    open[k] = s.content;
    alerts[k] = s.alert;
  }

  bool _result(String k, LiveError? error) {
    if (error == null) {
      liveErrors.remove(k);
      _lastErrorValue = null;
      return true;
    }
    liveErrors[k] = error;
    _lastErrorValue = error;
    return false;
  }

  @override
  Future<bool> supported() async => true;

  @override
  Future<bool> scheduleSupported() async => canSchedule;

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final k = key(header.kind, header.refId);
    log.add('show $k');
    if (!open.containsKey(k)) {
      final error = failShow ?? (foreground ? null : LiveError.visibility);
      if (error != null) return _result(k, error);
    }
    // Rejalashtirilgani o'rniga darhol (native kabi).
    pendingKeys.remove(k);
    headers.putIfAbsent(k, () => header);
    open[k] = content;
    if (alert != null) alerts[k] = alert;
    return _result(k, null);
  }

  @override
  Future<bool> update(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final k = key(kind, refId);
    if (!open.containsKey(k)) return _result(k, LiveError.gone);
    log.add('update $k');
    open[k] = content;
    if (alert != null) alerts[k] = alert;
    return _result(k, null);
  }

  @override
  Future<bool> schedule(
    LiveHeader header,
    LiveContent content, {
    required DateTime startAt,
    required LiveAlert alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final k = key(header.kind, header.refId);
    log.add('schedule $k');
    if (!canSchedule) return _result(k, LiveError.unsupported);
    if (open.containsKey(k)) {
      // Ko'rinib turibdi — faqat yangilanadi.
      open[k] = content;
      return _result(k, null);
    }
    final error = failShow ?? (foreground ? null : LiveError.visibility);
    if (error != null) return _result(k, error);
    scheduled[k] = FakeSchedule(header: header, content: content, startAt: startAt, alert: alert, staleAt: staleAt);
    pendingKeys.add(k);
    return _result(k, null);
  }

  @override
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) async {
    final k = key(kind, refId);
    log.add('end $k');
    open.remove(k);
    pendingKeys.remove(k);
    ended[k] = last;
  }

  @override
  Future<void> endAll({Set<LiveKind>? kinds}) async {
    log.add('endAll ${kinds?.map((k) => k.name).join(',') ?? '*'}');
    bool hit(String k) => kinds == null || kinds.any((kind) => k.startsWith('${kind.name}:'));
    final gone = open.keys.where(hit).toList();
    for (final k in gone) {
      open.remove(k);
      ended[k] = null;
    }
    pendingKeys.removeWhere(hit);
  }

  @override
  Future<List<({LiveKind kind, String refId})>> active() async => [
    for (final a in await activities()) (kind: a.kind, refId: a.refId),
  ];

  @override
  Future<List<LiveActivityInfo>> activities() async => [
    for (final k in open.keys) _info(k, LiveActivityState.active),
    for (final k in pendingKeys) _info(k, LiveActivityState.pending),
  ];

  static LiveActivityInfo _info(String k, LiveActivityState state) => LiveActivityInfo(
    kind: LiveKind.values.byName(k.split(':').first),
    refId: k.substring(k.indexOf(':') + 1),
    state: state,
  );
}

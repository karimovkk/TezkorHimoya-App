import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';

/// Live Activity xizmati (iOS 16.2+: Dynamic Island, ekran qulfi; iOS 18+ —
/// Apple Watch va CarPlay ham).
///
/// Native qismi: `ios/Runner/LiveActivityBridge.swift` (kanal
/// `tezkor/live_activity`), ko'rinishi: `ios/TezkorLiveActivity/`.
/// Android va eski iOS'da hamma chaqiruv jim (`false`, [lastError] —
/// [LiveError.unsupported]).
///
/// - [show] — yo'q bo'lsa ochadi (ilova ekranda bo'lishi shart — iOS
///   talabi), bor bo'lsa yangilaydi; rejalashtirilgani bo'lsa — o'rniga
///   darhol ochadi;
/// - [update] — faqat bor bo'lsa yangilaydi (foydalanuvchi ekran qulfidan
///   surib yopgan Live Activity qayta ochilmaydi);
/// - [schedule] — iOS 26+: tizim [schedule] `startAt` da o'zi ochadi (ilova
///   yopiq bo'lsa ham, push'siz), alert bilan;
/// - [end] — yakunlaydi (yakuniy holat ekran qulfida `dismissAfter` turadi).
///
/// [update] bir xil holatni (matn, `staleAt`, ustunlik) qayta yubormaydi.
/// [show] har doim yuboradi: u foydalanuvchi amalidan keladi va surib
/// yopilgan Live Activity'ni qayta ochishi kerak (xizmat buni bilmaydi).
///
/// Ochilmasa yoki yangilanmasa sababi — [lastError] / [errorOf]: ilova fonda
/// ([LiveError.visibility] — qaytganda qayta urinish), sozlamada o'chiq
/// ([LiveError.denied] — [enablementChanges] da `true` kelguncha), tizim
/// chegarasi ([LiveError.limit]), surib yopilgan ([LiveError.gone]).
///
/// Bir Live Activity (tur + id) bo'yicha hamma amal native'da ketma-ket
/// bajariladi: darhol `end` + `show` qilinsa, eskisi yopilgach yangisi ochiladi.
class LiveActivityService {
  LiveActivityService({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel('tezkor/live_activity'),
      enabled = enabled ?? (!kIsWeb && Platform.isIOS) {
    if (this.enabled) _channel.setMethodCallHandler(_onNative);
  }

  final MethodChannel _channel;

  /// Platforma Live Activity'ni qo'llaydimi (faqat iOS).
  final bool enabled;

  final _last = <String, _Sent>{};
  final _errors = <String, LiveError>{};
  LiveError? _lastError;
  final _opened = StreamController<LiveOpen>.broadcast();
  final _enablement = StreamController<bool>.broadcast();

  /// Foydalanuvchi bosgan Live Activity'lar (yoki ulardagi tugmalar).
  Stream<LiveOpen> get opened => _opened.stream;

  /// Foydalanuvchi sozlamada Live Activity'ni yoqdi (`true`) yoki o'chirdi.
  /// Yoqilganda ko'rsatilishi kerak bo'lganlar qayta ochiladi ([show]).
  Stream<bool> get enablementChanges => _enablement.stream;

  /// Oxirgi muvaffaqiyatsiz [show] / [update] / [schedule] sababi
  /// (muvaffaqiyatlisi — null).
  LiveError? get lastError => _lastError;

  /// Shu Live Activity'ning oxirgi xatosi (muvaffaqiyatli chaqiruvdan keyin —
  /// null).
  LiveError? errorOf(LiveKind kind, String refId) => _errors[_key(kind, refId)];

  static String _key(LiveKind kind, String refId) => '${kind.name}:$refId';

  /// Live Activity yoqilganmi (iOS 16.2+ va sozlamalarda ruxsat).
  Future<bool> supported() => _call<bool>('supported').then((v) => v ?? false);

  /// Rejalashtirish mumkinmi (iOS 26+ va yoqilgan) — [schedule] uchun.
  /// Bo'lmasa: muddat yaqinlashganda ilova ochilganini kutib, [show].
  Future<bool> scheduleSupported() => _call<bool>('scheduleSupported').then((v) => v ?? false);

  /// Yo'q bo'lsa ochadi, bor bo'lsa yangilaydi. true — ko'rsatilmoqda.
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) => _sync(
    header.kind,
    header.refId,
    content,
    header: header,
    alert: alert,
    staleAt: staleAt,
    relevance: relevance,
    create: true,
  );

  /// Faqat ochiq bo'lsa yangilaydi. [staleAt] almashtiriladi (null — olib
  /// tashlanadi).
  Future<bool> update(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) => _sync(kind, refId, content, alert: alert, staleAt: staleAt, relevance: relevance, create: false);

  /// iOS 26+: Live Activity'ni [startAt] da tizimning o'zi ochadi — ilova
  /// yopiq bo'lsa ham, push'siz ([alert] — ochilganda orol kattalashadi,
  /// ovoz). Shu tur + id ko'rinib turgan bo'lsa — faqat yangilanadi;
  /// rejalashtirilgani bo'lsa — yangi vaqt bilan qaytadan. [startAt] o'tgan
  /// bo'lsa — darhol ochiladi. Chaqiruv ham ilova old fonda bo'lganda.
  ///
  /// Rejalashtirilganlar ham tizim chegarasiga kiradi: bir vaqtda 1–2 ta.
  /// Muddat o'zgarsa yoki ish tugasa — [end]. iOS 26 dan pastda — false
  /// ([LiveError.unsupported]).
  Future<bool> schedule(
    LiveHeader header,
    LiveContent content, {
    required DateTime startAt,
    required LiveAlert alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final key = _key(header.kind, header.refId);
    if (!enabled) return _fail(key, LiveError.unsupported);
    if (header.refId.isEmpty) return false;
    final r = _parse(
      await _call<Object?>('schedule', {
        'attributes': header.toMap(),
        'state': content.toMap(),
        'alert': alert.toMap(),
        'startAt': startAt.millisecondsSinceEpoch,
        'staleAt': staleAt?.millisecondsSinceEpoch,
        'relevance': relevance,
      }),
    );
    return _note(key, r, _Sent(content, staleAt, relevance));
  }

  Future<bool> _sync(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveHeader? header,
    LiveAlert? alert,
    DateTime? staleAt,
    required double relevance,
    required bool create,
  }) async {
    final key = _key(kind, refId);
    if (!enabled) return _fail(key, LiveError.unsupported);
    if (refId.isEmpty) return false;
    final sent = _Sent(content, staleAt, relevance);
    if (!create && alert == null && _last[key] == sent) return true;
    final r = _parse(
      await _call<Object?>('sync', {
        'create': create,
        'attributes': (header ?? LiveHeader(kind: kind, refId: refId, appName: '', headline: '')).toMap(),
        'state': content.toMap(),
        'alert': alert?.toMap(),
        'staleAt': staleAt?.millisecondsSinceEpoch,
        'relevance': relevance,
      }),
    );
    return _note(key, r, sent);
  }

  /// Natijani eslab qoladi: muvaffaqiyatli — oxirgi holat (takror
  /// yuborilmasin), xato — sababi.
  bool _note(String key, _Result r, _Sent sent) {
    if (r.ok) {
      _last[key] = sent;
      _errors.remove(key);
      _lastError = null;
      return true;
    }
    _last.remove(key);
    return _fail(key, r.error ?? LiveError.other);
  }

  bool _fail(String key, LiveError error) {
    _errors[key] = error;
    _lastError = error;
    return false;
  }

  /// Native javobi: `{ok, state?, error?}` yoki (eski) `bool`; null — kanal
  /// xatosi.
  static _Result _parse(Object? raw) {
    if (raw is bool) return _Result(raw, raw ? null : LiveError.other);
    if (raw is Map) {
      final ok = raw['ok'] == true;
      return _Result(ok, ok ? null : (LiveError.parse(raw['error']) ?? LiveError.other));
    }
    return const _Result(false, LiveError.other);
  }

  /// Yakunlaydi. [last] — ekran qulfida qoladigan yakuniy holat,
  /// [dismissAfter] — qancha turishi (nol — darhol yo'qoladi).
  /// Rejalashtirilganini (hali boshlanmagan) bekor qiladi.
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) async {
    if (!enabled || refId.isEmpty) return;
    _last.remove(_key(kind, refId));
    await _call<bool>('end', {
      'kind': kind.name,
      'refId': refId,
      'state': last?.toMap(),
      'dismissAfter': dismissAfter.inSeconds,
    });
  }

  /// Hammasini (yoki faqat [kinds] turlarini) darhol yopadi —
  /// rejalashtirilganlarini ham.
  Future<void> endAll({Set<LiveKind>? kinds}) async {
    if (!enabled) return;
    _last.removeWhere((k, _) => kinds == null || kinds.any((kind) => k.startsWith('${kind.name}:')));
    await _call<void>('endAll', {'kinds': kinds?.map((k) => k.name).toList()});
  }

  /// Hozir ochiq Live Activity'lar — rejalashtirilganlari (iOS 26+) ham
  /// (ilova qayta ishga tushganda davom ettirish uchun). Foydalanuvchi
  /// yopganlari xotiradagi oxirgi holatlardan ham o'chiriladi.
  Future<List<({LiveKind kind, String refId})>> active() async => [
    for (final a in await activities()) (kind: a.kind, refId: a.refId),
  ];

  /// [active] holati bilan: ko'rinib turgan, muddati o'tgan yoki
  /// rejalashtirilgan.
  Future<List<LiveActivityInfo>> activities() async {
    final raw = await _call<List<Object?>>('active');
    if (raw == null) return const [];
    final out = <LiveActivityInfo>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final kind = _kindOf(item['kind']);
      final refId = item['refId'];
      if (kind == null || refId is! String || refId.isEmpty) continue;
      out.add(
        LiveActivityInfo(
          kind: kind,
          refId: refId,
          state: LiveActivityState.parse(item['state']) ?? LiveActivityState.active,
        ),
      );
    }
    final alive = {for (final a in out) _key(a.kind, a.refId)};
    _last.removeWhere((k, _) => !alive.contains(k));
    return out;
  }

  /// Ilova yopiq turganda bosilgan Live Activity (ishga tushgach bir marta).
  Future<LiveOpen?> takeOpened() async {
    final raw = await _call<Map<Object?, Object?>>('takeOpened');
    if (raw == null) return null;
    String s(String k) => raw[k] is String ? raw[k]! as String : '';
    return LiveOpen(kind: _kindOf(raw['kind']), refId: s('id'), route: s('route'));
  }

  Future<void> _onNative(MethodCall call) async {
    switch (call.method) {
      case 'opened':
        final open = await takeOpened();
        if (open != null) _opened.add(open);
      case 'enablement':
        final on = call.arguments;
        if (on is! bool) return;
        if (on) _errors.removeWhere((_, e) => e == LiveError.denied);
        if (on && _lastError == LiveError.denied) _lastError = null;
        _enablement.add(on);
    }
  }

  static LiveKind? _kindOf(Object? name) {
    for (final k in LiveKind.values) {
      if (k.name == name) return k;
    }
    return null;
  }

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!enabled) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// Native'ga yuborilgan oxirgi holat (bir xili [LiveActivityService.update]
/// da qayta yuborilmaydi).
class _Sent {
  const _Sent(this.content, this.staleAt, this.relevance);

  final LiveContent content;
  final DateTime? staleAt;
  final double relevance;

  @override
  bool operator ==(Object other) =>
      other is _Sent && other.content == content && other.staleAt == staleAt && other.relevance == relevance;

  @override
  int get hashCode => Object.hash(content, staleAt, relevance);
}

class _Result {
  const _Result(this.ok, this.error);

  final bool ok;
  final LiveError? error;
}

final liveActivityProvider = Provider<LiveActivityService>((ref) => LiveActivityService());

import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Matnga o'girish ishlari uchun BITTA umumiy so'rovchi (§6 "Foreground"):
/// ekranda ko'rinib turgan va hali `queued` / `processing` bo'lgan har
/// element o'z `GET` ini shu yerga qo'yadi, hammasi bitta soat bilan har
/// [every] da so'raladi. Asosiy yo'l — realtime hodisa; bu faqat zaxira.
///
/// Faqat ilova old fonda ishlaydi: fonda soat to'xtaydi (push qoplaydi),
/// qaytganda hammasi darhol bir marta so'raladi. Kuzatiladigan narsa
/// qolmasa — soat yo'q (tinch turganda hech narsa ishlamaydi). Bir elementning
/// oldingi so'rovi tugamagan bo'lsa, navbatdagisi o'tkazib yuboriladi.
class TranscriptPoller {
  TranscriptPoller({this.every = defaultEvery});

  /// Backend `retry_after: 5` beradi.
  static const defaultEvery = Duration(seconds: 5);

  final Duration every;

  final _ticks = <Object, Future<void> Function()>{};
  final _busy = <Object>{};
  Timer? _timer;
  bool _foreground = true;
  bool _disposed = false;

  /// Kuzatilayotgan elementlar soni.
  int get watching => _ticks.length;

  /// Soat ishlayaptimi.
  bool get running => _timer != null;

  /// [owner] uchun har [every] da [tick] (qayta chaqirilsa — almashtiriladi).
  void watch(Object owner, Future<void> Function() tick) {
    if (_disposed) return;
    _ticks[owner] = tick;
    _sync();
  }

  void unwatch(Object owner) {
    if (_ticks.remove(owner) == null) return;
    _sync();
  }

  /// Ilova holati: old fonga qaytganda — darhol bir marta.
  void setForeground(bool value) {
    if (_disposed || _foreground == value) return;
    _foreground = value;
    if (value) _tickAll();
    _sync();
  }

  void _sync() {
    if (_disposed || _ticks.isEmpty || !_foreground) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(every, (_) => _tickAll());
  }

  void _tickAll() {
    for (final e in _ticks.entries.toList()) {
      final owner = e.key;
      if (!_busy.add(owner)) continue;
      unawaited(
        Future<void>.sync(e.value).then<void>((_) {}, onError: (Object _) {}).whenComplete(() => _busy.remove(owner)),
      );
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _ticks.clear();
    _busy.clear();
  }
}

/// Yagona so'rovchi; ilova holatini o'zi kuzatadi.
final transcriptPollerProvider = Provider<TranscriptPoller>((ref) {
  final poller = TranscriptPoller();
  final life = AppLifecycleListener(onStateChange: (s) => poller.setForeground(s == AppLifecycleState.resumed));
  ref.onDispose(() {
    life.dispose();
    poller.dispose();
  });
  return poller;
});

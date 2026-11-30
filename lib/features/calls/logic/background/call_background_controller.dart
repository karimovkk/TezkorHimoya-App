import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/platform/call_background.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_backdrops.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';

@immutable
class CallBackgroundState {
  const CallBackgroundState({
    this.supported,
    this.selected = CallBackground.none,
    this.busy,
    this.failed = false,
    this.front = true,
  });

  /// Telefon fon effektini ko'taradimi (null — hali tekshirilmagan).
  final bool? supported;

  /// Tanlangan effekt (keyingi uchrashuvlarda ham — Google Meet'dagidek).
  final CallBackground selected;

  /// Qo'llanayotgan effekt (kartada aylana).
  final CallBackground? busy;

  /// Oxirgi tanlov qo'llanmadi (oldingisi qoldi).
  final bool failed;

  /// Old kamera yoqiq (orqa kamerada effekt o'chadi).
  final bool front;

  CallBackgroundState copyWith({
    bool? supported,
    CallBackground? selected,
    CallBackground? busy,
    bool clearBusy = false,
    bool? failed,
    bool? front,
  }) => CallBackgroundState(
    supported: supported ?? this.supported,
    selected: selected ?? this.selected,
    busy: clearBusy ? null : (busy ?? this.busy),
    failed: failed ?? this.failed,
    front: front ?? this.front,
  );
}

/// Uchrashuvdagi fon effekti (2026-11-28, egasi: "Google Meet'dagidek fon — xiralashtirish, virtual fon").
///
/// - Tanlov saqlanadi ([Prefs.callBackground]) va keyingi uchrashuvda o'zi qo'llanadi.
/// - Kamera yoqilishidan OLDIN [ready] — native'da effekt tayyor (haqiqiy fon bir kadr ham ketmasin); fon rasmi
///   chizilmasa — kuchli xiralashtirish (xona baribir yashirin).
/// - Effekt faqat old kamerada ([setFrontCamera]): orqa kamerada odam emas, atrof (hujjat, joy) ko'rsatiladi.
/// - Native chaqiruvlar navbat bilan (oxirgi tanlov yutadi); bir xil effekt qayta yuborilmaydi.
class CallBackgroundController extends Notifier<CallBackgroundState> {
  late final CallBackgroundChannel _channel = ref.read(callBackgroundChannelProvider);
  final _png = <CallBackdrop, Uint8List>{};
  Future<bool>? _support;
  Future<void> _queue = Future<void>.value();
  bool _front = true;

  /// Native'da hozir turgan effekt ([CallBackground.id]); null — hali hech narsa yuborilmagan.
  String? _native;

  @override
  CallBackgroundState build() {
    var saved = CallBackground.none;
    try {
      saved = CallBackground.parse(ref.read(prefsProvider).callBackground);
    } catch (_) {
      // Sozlamalar hali yo'q (testlar) — effektsiz.
    }
    return CallBackgroundState(selected: saved);
  }

  /// Ko'tarishi mumkinmi (sinxron): Android, veb va tekshiruvda "yo'q" chiqqan telefonda — false, hech narsa
  /// kutilmaydi.
  bool get mayBeSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && state.supported != false;

  Future<bool> supported() => _support ??= _channel.isSupported().then((ok) {
    if (ref.mounted) state = state.copyWith(supported: ok);
    return ok;
  });

  /// Kamera yoqilishidan oldin: tanlangan effekt native'da tayyor bo'lsin.
  Future<void> ready({bool front = true}) async {
    if (!await supported()) return;
    _setFront(front);
    await _serial(() => _apply(state.selected, fallback: true));
  }

  void _setFront(bool front) {
    _front = front;
    if (ref.mounted && state.front != front) state = state.copyWith(front: front);
  }

  /// Foydalanuvchi tanladi. false — qo'llanmadi (oldingisi qoladi, [CallBackgroundState.failed]).
  Future<bool> select(CallBackground next) async {
    if (!await supported() || !ref.mounted) return false;
    state = state.copyWith(busy: next, failed: false);
    final ok = await _serial(() => _apply(next));
    if (!ref.mounted) return ok;
    if (ok) {
      state = state.copyWith(selected: next, clearBusy: true);
      await ref.read(prefsProvider).setCallBackground(next.isNone ? null : next.id);
    } else {
      state = state.copyWith(clearBusy: true, failed: true);
      await _serial(() => _apply(state.selected, fallback: true));
    }
    return ok;
  }

  /// Kamera almashishidan OLDIN: orqa kamerada effekt o'chadi, old kamerada — qaytadi.
  Future<void> setFrontCamera(bool front) async {
    if (!await supported()) return;
    _setFront(front);
    await _serial(() => _apply(state.selected, fallback: true));
  }

  Future<T> _serial<T>(Future<T> Function() task) {
    final done = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        done.complete(await task());
      } catch (e, s) {
        done.completeError(e, s);
      }
    });
    return done.future;
  }

  Future<bool> _apply(CallBackground wanted, {bool fallback = false}) async {
    final effective = _front ? wanted : CallBackground.none;
    if (_native == effective.id) return true;
    var ok = false;
    if (effective.kind == CallBackgroundKind.backdrop) {
      final b = effective.backdrop!;
      final png = _png[b] ?? await ref.read(callBackdropRendererProvider)(b);
      if (png != null) {
        _png[b] = png;
        ok = await _channel.setEffect(effective.mode, image: png);
      }
    } else {
      ok = await _channel.setEffect(effective.mode);
    }
    if (ok) {
      _native = effective.id;
      return true;
    }
    // Rasm qo'yilmadi: xona ochilib qolmasin — kuchli xiralashtirish.
    if (fallback && !effective.isNone && await _channel.setEffect(CallBackground.blur.mode)) {
      _native = CallBackground.blur.id;
    }
    return false;
  }
}

/// Fon rasmini PNG qiladi (testlarda — tayyor baytlar: widget testida GPU chizishi haqiqiy vaqt kutadi).
final callBackdropRendererProvider = Provider<Future<Uint8List?> Function(CallBackdrop)>(
  (ref) =>
      (b) => renderCallBackdrop(b),
);

final callBackgroundProvider = NotifierProvider<CallBackgroundController, CallBackgroundState>(
  CallBackgroundController.new,
);

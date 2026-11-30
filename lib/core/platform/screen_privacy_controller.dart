import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/platform/screen_privacy_channel.dart';

/// Ekran himoyasi holati (himoyalangan matnni ko'rsatish qarori uchun).
@immutable
class ScreenPrivacyState {
  const ScreenPrivacyState({this.supported = false, this.active = false, this.captured = false, this.failed = false});

  /// Native himoya bor (iOS/Android ilovasi). false — testlar, web, debug'da
  /// o'chirilgan: himoya ham, yashirish ham yo'q.
  final bool supported;

  /// Native himoya yoqilganini tasdiqladi (va shundan beri o'chirilmagan).
  final bool active;

  /// Ekran yozilmoqda yoki boshqa ekranga uzatilmoqda (iOS).
  final bool captured;

  /// Himoyani yoqib bo'lmadi (native xato yoki tasdiqlamadi).
  final bool failed;

  /// Himoyalangan matnni ko'rsatish mumkinmi ([captured] alohida hisobga
  /// olinadi). Himoya tasdiqlanmaguncha (~1 kadr) va yoqilmasa — yo'q.
  bool get reveal => !supported || active || !ScreenPrivacyController.failClosed;

  ScreenPrivacyState copyWith({bool? active, bool? captured, bool? failed}) => ScreenPrivacyState(
    supported: supported,
    active: active ?? this.active,
    captured: captured ?? this.captured,
    failed: failed ?? this.failed,
  );

  @override
  bool operator ==(Object other) =>
      other is ScreenPrivacyState &&
      other.supported == supported &&
      other.active == active &&
      other.captured == captured &&
      other.failed == failed;

  @override
  int get hashCode => Object.hash(supported, active, captured, failed);

  @override
  String toString() =>
      'ScreenPrivacyState(supported: $supported, active: $active, captured: $captured, failed: $failed)';
}

/// Ekran himoyasini boshqaruvchi (yagona egasi): himoyalangan sahifalar
/// ([hold]) ko'rinib turgan paytda native himoya yoqiq — Android
/// `FLAG_SECURE`, iOS himoyalangan konteyner ([ScreenPrivacyChannel]).
///
/// - Bir nechta egasi bo'lishi mumkin: oxirgisi [release] qilgandan keyin
///   [releaseDelay] o'tib o'chadi (sahifalar almashganda himoya "miltillamaydi");
///   shu orada yangi [hold] o'chirishni bekor qiladi.
/// - [hold]/[release] holatni darhol o'zgartirmaydi (vidjet qurilishi va
///   yopilishi paytida chaqiriladi) — native chaqiruv mikrotopshiriqda,
///   ketma-ket: oxirgi istak doim oxirida qo'llanadi.
/// - Yopiq holatda qolish ([failClosed]): native himoyani tasdiqlamaguncha
///   matn ko'rsatilmaydi; o'chirishdan oldin `active` darhol tushiriladi.
/// - Ilova qulfi ham shu yerdan foydalanishi mumkin (`hold(#appLock)`):
///   `FLAG_SECURE` ga boshqa joy tegmaydi.
final screenPrivacyProvider = NotifierProvider<ScreenPrivacyController, ScreenPrivacyState>(
  ScreenPrivacyController.new,
);

class ScreenPrivacyController extends Notifier<ScreenPrivacyState> {
  /// Himoya tasdiqlanmasa matn yashirin qoladi (foydalanuvchi talabi: "hech
  /// qanaqa yo'l bilan"). false — faqat aniqlash rejimi (egasi qarori).
  static const failClosed = true;

  /// Oxirgi egasi ketgach himoya shuncha vaqtdan keyin o'chadi.
  static const releaseDelay = Duration(milliseconds: 300);

  late ScreenPrivacyChannel _channel;
  final _owners = <Object>{};
  final _shots = StreamController<void>.broadcast();
  Timer? _releaseTimer;

  /// Native'ga oxirgi yuborilgan qiymat (natijasidan qat'i nazar); null — hali yo'q.
  bool? _attempted;
  bool _retry = false;
  bool _running = false;

  /// Ekran rasmi olindi (iOS; rasmda himoyalangan matn yo'q — xabar uchun).
  Stream<void> get screenshots => _shots.stream;

  @override
  ScreenPrivacyState build() {
    _channel = ref.read(screenPrivacyChannelProvider);
    _channel.listen(onCaptured: _onCaptured, onScreenshot: _onScreenshot, onSecure: _onSecure);
    ref.onDispose(() {
      _releaseTimer?.cancel();
      _releaseTimer = null;
      _channel.stopListening();
      unawaited(_shots.close());
    });
    return ScreenPrivacyState(supported: _channel.enabled);
  }

  /// Himoya kerak (sahifa ko'rinib turibdi). [owner] — chaqiruvchining o'zi.
  void hold(Object owner) {
    if (!ref.mounted) return;
    _releaseTimer?.cancel();
    _releaseTimer = null;
    _owners.add(owner);
    _schedule();
  }

  /// Himoya endi kerak emas: oxirgi egasi bo'lsa — [releaseDelay] dan keyin o'chadi.
  void release(Object owner) {
    if (!ref.mounted || !_owners.remove(owner) || _owners.isNotEmpty) return;
    _releaseTimer?.cancel();
    _releaseTimer = Timer(releaseDelay, () {
      _releaseTimer = null;
      _schedule();
    });
  }

  /// Yoqib bo'lmagan himoyani qayta urinish ("Qayta urinish" tugmasi).
  void retry() {
    if (!ref.mounted || !_desired) return;
    _retry = true;
    state = state.copyWith(failed: false);
    _schedule();
  }

  bool get _desired => _owners.isNotEmpty || _releaseTimer != null;

  void _schedule() {
    if (_channel.enabled) scheduleMicrotask(_apply);
  }

  /// Istak bilan native holatini tenglashtiradi; bir vaqtda faqat bitta tsikl.
  Future<void> _apply() async {
    if (_running) return;
    _running = true;
    try {
      while (ref.mounted) {
        final want = _desired;
        if (want == _attempted && !(_retry && want)) break;
        _retry = false;
        _attempted = want;
        // O'chirishdan oldin: matn himoyasiz bir lahza ham ko'rinmasin.
        if (!want && state.active) state = state.copyWith(active: false);
        try {
          final reply = await _channel.setSecure(want);
          if (!ref.mounted) return;
          if (want != _desired) continue;
          state = want
              ? state.copyWith(active: reply.secure, captured: reply.captured, failed: !reply.secure)
              : state.copyWith(active: false, captured: false, failed: false);
        } on PlatformException {
          if (!ref.mounted) return;
          if (want == _desired) state = state.copyWith(active: false, failed: want);
        } on MissingPluginException {
          if (!ref.mounted) return;
          if (want == _desired) state = state.copyWith(active: false, failed: want);
        }
      }
    } finally {
      _running = false;
    }
  }

  void _onCaptured(bool captured) {
    if (ref.mounted && _desired) state = state.copyWith(captured: captured);
  }

  void _onScreenshot() {
    if (ref.mounted && _desired && !_shots.isClosed) _shots.add(null);
  }

  /// Himoya native tomonda o'z-o'zidan yo'qoldi yoki qaytdi.
  void _onSecure(bool secure) {
    if (ref.mounted && _desired && _attempted == true) state = state.copyWith(active: secure, failed: !secure);
  }
}

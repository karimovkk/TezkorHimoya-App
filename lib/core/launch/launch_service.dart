import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/launch/quick_actions_port.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';

/// Ilovani tashqaridan ochishning yagona kirishi: hamma manba bitta
/// [requests] oqimiga tushadi, uni faqat `app.dart` tinglaydi va bitta
/// darvozadan o'tkazadi (sessiya, kirish animatsiyasi, roziliklar, rol
/// siyosati, ilova qulfi).
///
/// Manbalar:
/// - Live Activity — [LiveActivityService.opened] / `takeOpened`;
/// - vidjetlar, Siri / Shortcuts (iOS App Intent), Google Assistant va
///   boshqa aniq Intent'lar — kanal `tezkor/launch` (iOS
///   `ios/Runner/LaunchBridge.swift`, Android `launch/LaunchPlugin.kt`):
///   native `opened` signal beradi, ma'lumotni Dart `take` bilan oladi —
///   ilova yopiq bo'lganda (sovuq ishga tushish) ham yo'qolmaydi;
/// - ilova belgisidagi tezkor menyu — `quick_actions` ([QuickActionsPort]).
///
/// [requests] bitta tinglovchili oqim: tinglovchi ulanguncha kelganlari
/// saqlanadi. Platforma xatolari jim yutiladi.
class LaunchService {
  LaunchService({
    required LiveActivityService live,
    MethodChannel? channel,
    QuickActionsPort? quickActions,
    bool? enabled,
  }) : this._(live, channel ?? const MethodChannel('tezkor/launch'), quickActions, enabled ?? _platformDefault);

  LaunchService._(this._live, this._channel, QuickActionsPort? quickActions, this.enabled)
    : _quick = quickActions ?? (enabled ? const PluginQuickActions() : const NoQuickActions()) {
    _liveSub = _live.opened.listen((o) {
      if (o.route.isNotEmpty) _emit(LaunchRequest.live(o.route));
    });
    if (enabled) {
      _channel.setMethodCallHandler(_onNative);
      unawaited(_guard(() => _quick.initialize(_onQuickAction)));
    }
  }

  /// Faqat iOS va Android ilovasida (widget testlarida — o'chiq).
  static bool get _platformDefault =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid) && !Platform.environment.containsKey('FLUTTER_TEST');

  final LiveActivityService _live;
  final MethodChannel _channel;
  final QuickActionsPort _quick;

  /// Kanal va tezkor menyu ishlaydimi.
  final bool enabled;

  final _requests = StreamController<LaunchRequest>();
  StreamSubscription<Object?>? _liveSub;

  List<QuickLaunchItem>? _shown;
  Future<void> _quickChain = Future<void>.value();

  /// Tashqaridan kelgan ochish so'rovlari.
  Stream<LaunchRequest> get requests => _requests.stream;

  /// Ilova yopiq turganda (shu bosish bilan ishga tushganda) kelgan so'rovlar.
  Future<List<LaunchRequest>> takeInitial() async {
    final out = <LaunchRequest>[];
    final live = await _live.takeOpened();
    if (live != null && live.route.isNotEmpty) out.add(LaunchRequest.live(live.route));
    final open = LaunchRequest.fromNative(await _takeRaw());
    if (open != null) out.add(open);
    return out;
  }

  /// Tezkor menyuni [items] ga keltiradi: bir xil ro'yxat qayta yuborilmaydi,
  /// bo'sh ro'yxat — tozalash. Chaqiruvlar ketma-ket bajariladi (oxirgisi
  /// oxirida qo'llanadi).
  Future<void> syncQuickActions(List<QuickLaunchItem> items) {
    if (!enabled) return Future<void>.value();
    final shown = _shown;
    if (shown != null && listEquals(shown, items)) return _quickChain;
    final next = List<QuickLaunchItem>.unmodifiable(items);
    _shown = next;
    return _quickChain = _quickChain.then((_) async {
      final ok = await _guard(() => next.isEmpty ? _quick.clear() : _quick.setItems(next));
      // Yetib bormadi — keyingi o'zgarishda (yoki shu ro'yxat bilan) qayta urinadi.
      if (!ok && identical(_shown, next)) _shown = null;
    });
  }

  void dispose() {
    unawaited(_liveSub?.cancel());
    if (enabled) _channel.setMethodCallHandler(null);
    unawaited(_requests.close());
  }

  void _emit(LaunchRequest? r) {
    if (r != null && !_requests.isClosed) _requests.add(r);
  }

  void _onQuickAction(String type) => _emit(LaunchRequest.fromQuickAction(type));

  Future<void> _onNative(MethodCall call) async {
    if (call.method != 'opened') return;
    _emit(LaunchRequest.fromNative(await _takeRaw()));
  }


  Future<Object?> _takeRaw() async {
    if (!enabled) return null;
    try {
      return await _channel.invokeMethod<Object?>('take');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<bool> _guard(Future<void> Function() call) async {
    try {
      await call();
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final launchServiceProvider = Provider<LaunchService>((ref) {
  final service = LaunchService(live: ref.watch(liveActivityProvider));
  ref.onDispose(service.dispose);
  return service;
});

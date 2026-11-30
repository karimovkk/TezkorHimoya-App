import 'package:tezkor_himoya_app/core/launch/launch_request.dart';

/// Kutayotgan ochish so'rovi — bitta o'rin, oxirgisi ustun.
///
/// - [offer] bir xil so'rovni [dedupeWindow] ichida ikkinchi marta qabul
///   qilmaydi: Android tezkor menyusi sovuq ishga tushishda bir bosishni ikki
///   marta yetkazadi (plagin `onAttachedToActivity` va `getLaunchAction`),
///   havola ham ikki yo'ldan kelishi mumkin;
/// - so'rov [ttl] dan keyin eskiradi (kirmagan foydalanuvchi shu vaqt ichida
///   kirsa — sahifa ochiladi, keyinroq — yo'q).
class LaunchQueue {
  LaunchQueue({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const dedupeWindow = Duration(seconds: 2);
  static const ttl = Duration(minutes: 10);

  final DateTime Function() _clock;

  LaunchRequest? _pending;
  DateTime? _pendingAt;
  LaunchRequest? _last;
  DateTime? _lastAt;

  /// Yangi so'rov. false — takror (oldingisi bilan bir xil, [dedupeWindow]
  /// ichida) va e'tiborsiz qoldirildi.
  bool offer(LaunchRequest r) {
    final now = _clock();
    final lastAt = _lastAt;
    if (_last == r && lastAt != null && now.difference(lastAt) < dedupeWindow) return false;
    _last = r;
    _lastAt = now;
    _pending = r;
    _pendingAt = now;
    return true;
  }

  /// Kutayotgan so'rov (eskirgani — yo'q).
  LaunchRequest? get pending {
    final at = _pendingAt;
    if (_pending == null || at == null) return null;
    if (_clock().difference(at) >= ttl) {
      clear();
      return null;
    }
    return _pending;
  }

  /// Kutayotgan so'rovni olib, o'rinni bo'shatadi.
  LaunchRequest? take() {
    final r = pending;
    clear();
    return r;
  }

  void clear() {
    _pending = null;
    _pendingAt = null;
  }

  /// Kutayotgan so'rovdan savolni olib tashlaydi (sahifa ochiladi, savol
  /// yuborilmaydi); vaqti o'zgarmaydi.
  void forgetQuestion() {
    final r = pending;
    if (r != null && r.question != null) _pending = r.withoutQuestion();
  }

}

import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/security/lock_policy.dart';

/// Kiritilayotgan PIN-kod raqamlari — faqat [Uint8List] buferda (satr,
/// matn maydoni yoki `Text` da hech qachon). [take] nusxani beradi va
/// buferni nollaydi; [dispose] da ham nollanadi.
class PinEntryController extends ChangeNotifier {
  PinEntryController({this.length = kPinLength}) : _buf = Uint8List(length);

  final int length;
  final Uint8List _buf;
  int _count = 0;
  bool _error = false;
  bool _verifying = false;
  int _shakeSeq = 0;
  bool _disposed = false;

  /// Kiritilgan raqamlar soni (nuqtalar uchun).
  int get count => _count;
  bool get isFull => _count >= length;

  /// Noto'g'ri kod: nuqtalar marjon rangda.
  bool get error => _error;
  bool get verifying => _verifying;

  /// Har [fail] da oshadi — nuqtalar silkinadi.
  int get shakeSeq => _shakeSeq;

  /// Raqam qo'shadi; kod to'lsa — true.
  bool add(int digit) {
    if (_disposed || _count >= length || digit < 0 || digit > 9) return false;
    if (_error) _error = false;
    _buf[_count++] = digit;
    notifyListeners();
    return _count == length;
  }

  void backspace() {
    if (_count == 0 || _error) return;
    _count--;
    _buf[_count] = 0;
    notifyListeners();
  }

  /// Hammasini o'chiradi.
  void clear() {
    _zero();
    if (_count == 0 && !_error && !_verifying) return;
    _count = 0;
    _error = false;
    _verifying = false;
    notifyListeners();
  }

  /// Kiritilgan raqamlar nusxasi; ichki bufer nollanadi (nuqtalar to'la qoladi).
  Uint8List take() {
    final out = Uint8List(_count)..setRange(0, _count, _buf);
    _zero();
    return out;
  }

  set verifying(bool v) {
    if (_verifying == v || _disposed) return;
    _verifying = v;
    notifyListeners();
  }

  /// Noto'g'ri: marjon nuqtalar va silkinish; raqamlar nollanadi.
  void fail() {
    if (_disposed) return;
    _zero();
    _count = length;
    _error = true;
    _verifying = false;
    _shakeSeq++;
    notifyListeners();
  }

  /// Asl holat (bo'sh halqalar).
  void reset() => clear();

  void _zero() => _buf.fillRange(0, _buf.length, 0);

  @override
  void dispose() {
    _zero();
    _disposed = true;
    super.dispose();
  }
}

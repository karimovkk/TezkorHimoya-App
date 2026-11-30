import 'dart:math' as math;
import 'dart:typed_data';

/// O'sadigan halqa bufer (PCM16 namunalar): bitta ovoz manbaining navbati.
///
/// [takeInto] namunalarni yig'uvchi massivga QO'SHADI (aralashtirish shu
/// yerning o'zida bo'ladi) — ortiqcha nusxa yo'q.
class PcmFifo {
  PcmFifo([int capacity = 4096]) : _buf = Int16List(math.max(16, capacity));

  Int16List _buf;

  /// Birinchi (eng eski) namunaning joyi.
  int _head = 0;
  int _length = 0;

  int get length => _length;
  bool get isEmpty => _length == 0;

  /// Oxiriga qo'shadi.
  void add(Int16List pcm) {
    final n = pcm.length;
    if (n == 0) return;
    _ensure(_length + n);
    var tail = (_head + _length) % _buf.length;
    var i = 0;
    while (i < n) {
      final chunk = math.min(n - i, _buf.length - tail);
      _buf.setRange(tail, tail + chunk, pcm, i);
      i += chunk;
      tail = (tail + chunk) % _buf.length;
    }
    _length += n;
  }

  /// Eng eski [n] tagacha namunani [acc] ning [offset] dan boshlab
  /// joylariga qo'shadi va navbatdan oladi. Olinganlar sonini qaytaradi.
  int takeInto(Int32List acc, int n, {int offset = 0}) {
    final take = math.min(math.max(0, n), _length);
    var done = 0;
    while (done < take) {
      final chunk = math.min(take - done, _buf.length - _head);
      final base = offset + done;
      for (var k = 0; k < chunk; k++) {
        acc[base + k] += _buf[_head + k];
      }
      done += chunk;
      _head = (_head + chunk) % _buf.length;
    }
    _length -= take;
    if (_length == 0) _head = 0;
    return take;
  }

  /// Eng eski [n] tagacha namunani tashlaydi.
  void dropOldest(int n) {
    final d = math.min(math.max(0, n), _length);
    _head = (_head + d) % _buf.length;
    _length -= d;
    if (_length == 0) _head = 0;
  }

  void clear() {
    _head = 0;
    _length = 0;
  }

  void _ensure(int need) {
    if (need <= _buf.length) return;
    var cap = _buf.length;
    while (cap < need) {
      cap *= 2;
    }
    final next = Int16List(cap);
    final first = math.min(_length, _buf.length - _head);
    next.setRange(0, first, _buf, _head);
    if (_length > first) next.setRange(first, _length, _buf, 0);
    _buf = next;
    _head = 0;
  }
}

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleListener;

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'voice_note_platform.dart';

/// Tinglanadigan ovoz: baytlar xotirada (diskka yozilmaydi), format ishorasi
/// (`m4a`, `caf`, `mp3`, `ogg`, `webm`, `wav`) va bilinsa — davomiyligi.
class VoiceClip {
  const VoiceClip({required this.bytes, this.hint = '', this.duration});

  final Uint8List bytes;
  final String hint;
  final Duration? duration;
}

/// Fayl nomidan format ishorasi.
String voiceHintOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
}

/// Tinglangan ovozlar keshi (sessiya davomida, ko'pi bilan [maxItems] ta va
/// [maxBytes]): qaytib aylantirganda yoki o'zim yuborgan xabarni tinglaganda
/// qayta yuklanmaydi. Hisob almashsa — yangi (bo'sh) kesh.
class VoiceClipCache {
  static const maxItems = 16;
  static const maxBytes = 40 * 1024 * 1024;

  // Map literali — qo'shilish tartibini saqlaydi (eng eskisi birinchi).
  final _items = <String, VoiceClip>{};
  int _bytes = 0;

  VoiceClip? operator [](String key) {
    final clip = _items.remove(key);
    if (clip != null) _items[key] = clip;
    return clip;
  }

  void put(String key, VoiceClip clip) {
    final old = _items.remove(key);
    if (old != null) _bytes -= old.bytes.length;
    _items[key] = clip;
    _bytes += clip.bytes.length;
    while (_items.length > 1 && (_items.length > maxItems || _bytes > maxBytes)) {
      final first = _items.keys.first;
      _bytes -= _items.remove(first)!.bytes.length;
    }
  }

  int get length => _items.length;
}

final voiceClipCacheProvider = Provider<VoiceClipCache>((ref) {
  ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
  return VoiceClipCache();
});

class VoicePlayerState {
  const VoicePlayerState({
    this.id = '',
    this.loading = false,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.rate = 1,
    this.failedId = '',
    this.title = '',
  });

  /// Pleerdagi ovoz ('' — yo'q).
  final String id;

  /// Kimning ovozi (mini pleer uchun; '' — mini pleer chiqmaydi).
  final String title;
  final bool loading;
  final bool playing;
  final Duration position;
  final Duration duration;

  /// Tezlik: 1 / 1,5 / 2 (hamma xabar uchun bitta).
  final double rate;

  /// Oxirgi yuklanmagan ovoz (pufakda "qayta urinish").
  final String failedId;

  /// [id] dagi joy 0..1.
  double progressOf(String id) {
    if (this.id != id || duration <= Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0, 1).toDouble();
  }

  VoicePlayerState copyWith({
    String? id,
    bool? loading,
    bool? playing,
    Duration? position,
    Duration? duration,
    double? rate,
    String? failedId,
    String? title,
  }) => VoicePlayerState(
    title: title ?? this.title,
    id: id ?? this.id,
    loading: loading ?? this.loading,
    playing: playing ?? this.playing,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    rate: rate ?? this.rate,
    failedId: failedId ?? this.failedId,
  );
}

/// Ovozli xabar pleeri — ilova bo'yi bitta (web: "bir vaqtda bitta ovoz").
/// Boshqa xabar bosilsa, avvalgisi to'xtaydi. O'ynayotganda holat har
/// [tick] da o'qiladi; pauzada va to'xtaganda taymer yo'q (tinch turganda
/// kadr yo'q). Ilova fonga o'tsa yoki qo'ng'iroq boshlansa — pauza; hisob almashsa — to'xtaydi.
/// Chat ekrani yopilganda xona controlleri [stopOwner] ni chaqiradi.
final voicePlayerProvider = NotifierProvider<VoicePlayerController, VoicePlayerState>(VoicePlayerController.new);

/// Navbatdagi ovoz (oldingisi oxirigacha eshitilgach o'zi boshlanadi — Telegram'dagidek).
class VoiceNext {
  const VoiceNext({required this.id, required this.load, this.title = ''});

  final String id;
  final Future<VoiceClip> Function() load;
  final String title;
}

class VoicePlayerController extends Notifier<VoicePlayerState> {
  static const tick = Duration(milliseconds: 120);

  /// Egasi (id boshi) → navbatdagi ovozni topuvchi (masalan, ochiq chat xonasi).
  final _next = <String, VoiceNext? Function(String id)>{};

  /// [prefix] li ovozlar uchun navbat ([resolve] null — olib tashlanadi).
  void setNext(String prefix, VoiceNext? Function(String id)? resolve) {
    if (resolve == null) {
      _next.remove(prefix);
    } else {
      _next[prefix] = resolve;
    }
  }

  /// Tezliklar navbati.
  static const rates = [1.0, 1.5, 2.0];

  late VoiceNotePlatform _platform;
  Timer? _timer;
  bool _polling = false;
  int _gen = 0;

  /// Fonga o'tishni tinglovchi — birinchi o'ynatishda yaratiladi (provayder
  /// vidjetsiz testlarda ham yaratilishi mumkin).
  AppLifecycleListener? _lifecycle;

  @override
  VoicePlayerState build() {
    _platform = ref.read(voiceNotePlatformProvider);
    ref.listen(sessionProvider.select((s) => s.user?.id ?? ''), (_, _) => unawaited(stop()));
    // Qo'ng'iroq boshlandi — ovozli xabar to'xtaydi (qo'ng'iroq ovozi bilan aralashmasin).
    ref.listen<bool>(activeCallProvider.select((c) => c != null), (_, inCall) {
      if (inCall) unawaited(pause());
    });
    ref.onDispose(() {
      _lifecycle?.dispose();
      _lifecycle = null;
      _timer?.cancel();
      _timer = null;
      unawaited(_platform.release().catchError((Object _) {}));
    });
    return const VoicePlayerState();
  }

  bool isPlaying(String id) => state.id == id && state.playing;

  /// O'ynatish / pauza. [load] — ovoz baytlari (birinchi marta bosilganda).
  Future<void> toggle(String id, Future<VoiceClip> Function() load, {String title = ''}) async {
    if (state.id == id && !state.loading && state.failedId != id) {
      if (state.playing) {
        await pause();
      } else {
        await _resume();
      }
      return;
    }
    await _open(id, load, title: title);
  }

  /// Mini pleerdagi ⏯ — joriy ovoz.
  Future<void> togglePlaying() async {
    if (state.id.isEmpty || state.loading) return;
    state.playing ? await pause() : await _resume();
  }

  /// [fraction] (0..1) joyga o'tadi. Faol bo'lmagan xabar — o'sha joydan o'ynaydi.
  Future<void> seekTo(String id, double fraction, Future<VoiceClip> Function() load, {String title = ''}) async {
    final f = fraction.clamp(0, 1).toDouble();
    if (state.id != id || state.failedId == id) {
      await _open(id, load, from: f, title: title);
      return;
    }
    if (state.loading || state.duration <= Duration.zero) return;
    final to = state.duration * f;
    state = state.copyWith(position: to);
    try {
      await _platform.seek(to);
    } on VoiceNoteException {
      // Keyingi o'lchov haqiqiy joyni ko'rsatadi.
    }
  }

  /// Tezlik: 1× → 1,5× → 2× → 1×.
  Future<void> cycleRate() async {
    final i = rates.indexOf(state.rate);
    final next = rates[(i + 1) % rates.length];
    state = state.copyWith(rate: next);
    if (state.playing) {
      try {
        await _platform.setRate(next);
      } on VoiceNoteException {
        // Tezlik keyingi o'ynatishda qo'llanadi.
      }
    }
  }

  Future<void> pause() async {
    if (!state.playing) return;
    _stopTimer();
    state = state.copyWith(playing: false);
    try {
      await _platform.pause();
    } on VoiceNoteException {
      // Pleer allaqachon to'xtagan.
    }
  }

  /// Pleerni bo'shatadi.
  Future<void> stop() async {
    _gen++;
    _stopTimer();
    if (state.id.isEmpty && !state.loading) return;
    state = VoicePlayerState(rate: state.rate);
    try {
      await _platform.release();
    } on VoiceNoteException {
      // Ko'prik yo'q — bo'shatadigan narsa ham yo'q.
    }
  }

  /// [prefix] bilan boshlanadigan ovoz (masalan, yopilgan chat xonasiniki) to'xtaydi.
  void stopOwner(String prefix) {
    if (!ref.mounted) return;
    if (state.id.startsWith(prefix)) unawaited(stop());
  }

  // ── Ichki ishlar ──────────────────────────────────────────────────

  Future<void> _open(String id, Future<VoiceClip> Function() load, {double from = 0, String title = ''}) async {
    _lifecycle ??= AppLifecycleListener(onHide: () => unawaited(pause()));
    final gen = ++_gen;
    _stopTimer();
    final rate = state.rate;
    state = VoicePlayerState(id: id, loading: true, rate: rate, title: title);
    try {
      final clip = await load();
      if (gen != _gen) return;
      final duration = await _platform.load(clip.bytes, hint: clip.hint);
      if (gen != _gen) return;
      final total = duration > Duration.zero ? duration : (clip.duration ?? Duration.zero);
      final start = from > 0 && from < 1 ? total * from : Duration.zero;
      if (start > Duration.zero) await _platform.seek(start);
      await _platform.play(rate: rate, keepSession: ref.read(activeCallProvider) != null);
      if (gen != _gen) return;
      state = VoicePlayerState(id: id, playing: true, position: start, duration: total, rate: rate, title: title);
      _startTimer();
    } catch (_) {
      if (gen != _gen) return;
      state = VoicePlayerState(rate: rate, failedId: id);
    }
  }

  Future<void> _resume() async {
    if (state.id.isEmpty) return;
    var from = state.position;
    // Oxiriga yetgan ovoz boshidan.
    if (state.duration > Duration.zero && from >= state.duration) from = Duration.zero;
    try {
      if (from == Duration.zero) await _platform.seek(Duration.zero);
      await _platform.play(rate: state.rate, keepSession: ref.read(activeCallProvider) != null);
    } on VoiceNoteException {
      state = VoicePlayerState(rate: state.rate, failedId: state.id);
      return;
    }
    state = state.copyWith(playing: true, position: from);
    _startTimer();
  }

  VoiceNext? _nextOf(String id) {
    for (final e in _next.entries) {
      if (id.startsWith(e.key)) return e.value(id);
    }
    return null;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(_poll()));
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _poll() async {
    if (_polling || !state.playing) return;
    _polling = true;
    final gen = _gen;
    try {
      final s = await _platform.playStatus();
      if (gen != _gen || !state.playing) return;
      if (s == null) {
        _stopTimer();
        state = VoicePlayerState(rate: state.rate);
        return;
      }
      if (s.completed) {
        // Oxirigacha eshitildi: navbatdagi ovoz bo'lsa — o'zi boshlanadi.
        final next = _nextOf(state.id);
        if (next != null) {
          _stopTimer();
          unawaited(_open(next.id, next.load, title: next.title.isEmpty ? state.title : next.title));
          return;
        }
      }
      if (s.completed || !s.playing) {
        // Oxirigacha eshitildi (yoki tizim to'xtatdi): boshiga qaytadi.
        _stopTimer();
        state = state.copyWith(
          playing: false,
          position: s.completed ? Duration.zero : s.position,
          duration: s.duration > Duration.zero ? s.duration : state.duration,
        );
        return;
      }
      state = state.copyWith(position: s.position, duration: s.duration > Duration.zero ? s.duration : state.duration);
    } on VoiceNoteException {
      // Bir o'lchov o'tkazib yuboriladi.
    } finally {
      _polling = false;
    }
  }
}

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';

import 'voice_note_file.dart';
import 'voice_note_platform.dart';

/// Yozish bosqichi.
enum VoiceRecPhase {
  idle,

  /// Ruxsat so'ralmoqda yoki mikrofon ochilmoqda.
  starting,
  recording,
  paused,

  /// Fayl yakunlanmoqda.
  stopping,

  /// Yozuv tayyor: eshitib ko'rish, yuborish yoki o'chirish.
  review,
}

/// [VoiceRecorderController.start] natijasi (ekran shunga qarab oyna yoki xabar ko'rsatadi).
enum VoiceStartResult { started, denied, inCall, failed }

class VoiceRecorderState {
  const VoiceRecorderState({
    this.phase = VoiceRecPhase.idle,
    this.elapsed = Duration.zero,
    this.levels = const [],
    this.note,
    this.limitReached = false,
  });

  final VoiceRecPhase phase;

  /// Yozilgan vaqt (pauzalarsiz).
  final Duration elapsed;

  /// Jonli to'lqin: oxirgi o'lchovlar (0..1), eng yangisi oxirida.
  final List<double> levels;

  /// [VoiceRecPhase.review] da — tayyor fayl.
  final VoiceNoteFile? note;

  /// Yozuv 10 daqiqa chegarasida o'zi to'xtadi.
  final bool limitReached;

  /// Panel ko'rinadimi (yozish, pauza, yakunlash yoki eshitib ko'rish).
  bool get active => phase != VoiceRecPhase.idle;

  /// Mikrofon ochiq (yozilmoqda yoki pauzada).
  bool get live => phase == VoiceRecPhase.recording || phase == VoiceRecPhase.paused;

  VoiceRecorderState copyWith({
    VoiceRecPhase? phase,
    Duration? elapsed,
    List<double>? levels,
    VoiceNoteFile? note,
    bool? limitReached,
  }) => VoiceRecorderState(
    phase: phase ?? this.phase,
    elapsed: elapsed ?? this.elapsed,
    levels: levels ?? this.levels,
    note: note ?? this.note,
    limitReached: limitReached ?? this.limitReached,
  );
}

/// Ovozli xabarlar papkasi (testlarda almashtiriladi).
final voiceNoteDirProvider = Provider<VoiceNoteDir>((ref) => defaultVoiceNoteDir);

/// Ovozli xabar yozuvchisi — bir vaqtda bitta (chat, keyinchalik Tezkor
/// so'rov sahifasi). Qoidalar (web `VoiceBar`):
/// - qo'ng'iroq paytida yozilmaydi ([VoiceStartResult.inCall]); yozuv
///   paytida qo'ng'iroq boshlansa — yozuv to'xtab, eshitib ko'rishga o'tadi;
/// - mikrofon ruxsati bir marta so'raladi, rad etilgan bo'lsa —
///   [VoiceStartResult.denied] (ekran "Sozlamalarni ochish" oynasini chiqaradi);
/// - [limit] (10 daqiqa) — o'zi to'xtaydi va eshitib ko'rishga o'tadi;
/// - pauza va davom ettirish; o'lchov faqat yozilayotganda (pauzada taymer yo'q);
/// - [minLength] dan qisqa yozuv tashlanadi;
/// - ekran yopilsa (provayder bo'shasa) yozuv to'xtab, fayli o'chadi.
final voiceRecorderProvider = NotifierProvider.autoDispose<VoiceRecorderController, VoiceRecorderState>(
  VoiceRecorderController.new,
);

class VoiceRecorderController extends Notifier<VoiceRecorderState> {
  /// Eng uzun yozuv (web `CAP_MS`).
  static const limit = Duration(minutes: 10);

  /// O'lchov oralig'i.
  static const tick = Duration(milliseconds: 100);

  /// Bundan qisqa yozuv yuborilmaydi (tasodifiy bosish).
  static const minLength = Duration(milliseconds: 600);

  /// Jonli to'lqinda nechta oxirgi o'lchov saqlanadi.
  static const liveLevels = 72;

  late VoiceNotePlatform _platform;

  /// Oxirgi holat (dispose paytida `state` o'qib bo'lmaydi).
  VoiceRecorderState _last = const VoiceRecorderState();

  @override
  set state(VoiceRecorderState value) {
    _last = value;
    super.state = value;
  }

  Timer? _timer;
  bool _polling = false;
  String? _path;
  final _samples = <double>[];
  int _gen = 0;
  static bool _swept = false;

  @override
  VoiceRecorderState build() {
    _platform = ref.read(voiceNotePlatformProvider);
    ref.listen<bool>(activeCallProvider.select((c) => c != null), (_, inCall) {
      // Qo'ng'iroq boshlandi — mikrofon unga kerak: yozuv saqlanib, eshitib ko'rishga.
      if (inCall && state.live) unawaited(stop());
    });
    ref.onDispose(() {
      // `onDispose` ichida `state` o'qilmaydi — oxirgi holat nusxasidan.
      _gen++;
      _timer?.cancel();
      _timer = null;
      final s = _last;
      if (s.live || s.phase == VoiceRecPhase.stopping || s.phase == VoiceRecPhase.starting) {
        unawaited(_platform.cancelRecording().catchError((Object _) {}));
      }
      final note = s.note;
      if (note != null) unawaited(deleteVoiceNoteFile(note.path));
    });
    return const VoiceRecorderState();
  }

  /// Yozishni boshlaydi.
  Future<VoiceStartResult> start() async {
    if (state.active) return VoiceStartResult.failed;
    if (ref.read(activeCallProvider) != null) return VoiceStartResult.inCall;
    final gen = ++_gen;
    state = const VoiceRecorderState(phase: VoiceRecPhase.starting);
    try {
      var permission = await _platform.micPermission();
      if (permission == VoiceMicPermission.undetermined) permission = await _platform.requestMicPermission();
      if (!_alive(gen)) return VoiceStartResult.failed;
      if (permission != VoiceMicPermission.granted) {
        state = const VoiceRecorderState();
        return VoiceStartResult.denied;
      }
      // Ruxsat oynasi turganda qo'ng'iroq boshlangan bo'lishi mumkin.
      if (ref.read(activeCallProvider) != null) {
        state = const VoiceRecorderState();
        return VoiceStartResult.inCall;
      }
      final dir = await ref.read(voiceNoteDirProvider)();
      if (!_swept) {
        _swept = true;
        unawaited(sweepVoiceNotes(dir));
      }
      final path = '${dir.path}${Platform.pathSeparator}voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _platform.startRecording(path);
      if (!_alive(gen)) {
        unawaited(_platform.cancelRecording().catchError((Object _) {}));
        return VoiceStartResult.failed;
      }
      _path = path;
      _samples.clear();
      state = const VoiceRecorderState(phase: VoiceRecPhase.recording);
      _startTimer();
      return VoiceStartResult.started;
    } on VoiceNoteException catch (e) {
      if (_alive(gen)) state = const VoiceRecorderState();
      if (e.permission) return VoiceStartResult.denied;
      if (e.inCall) return VoiceStartResult.inCall;
      return VoiceStartResult.failed;
    } catch (_) {
      if (_alive(gen)) state = const VoiceRecorderState();
      return VoiceStartResult.failed;
    }
  }

  /// Pauza (taymer to'xtaydi — tinch turganda hisob ham, kadr ham yo'q).
  Future<void> pause() async {
    if (state.phase != VoiceRecPhase.recording) return;
    _stopTimer();
    state = state.copyWith(phase: VoiceRecPhase.paused);
    try {
      await _platform.pauseRecording();
    } on VoiceNoteException {
      // Yozuv baribir to'xtagan bo'lishi mumkin — panel pauzada qoladi.
    }
  }

  Future<void> resume() async {
    if (state.phase != VoiceRecPhase.paused) return;
    if (ref.read(activeCallProvider) != null) return;
    try {
      await _platform.resumeRecording();
    } on VoiceNoteException {
      return;
    }
    if (state.phase != VoiceRecPhase.paused) return;
    state = state.copyWith(phase: VoiceRecPhase.recording);
    _startTimer();
  }

  /// Yozuvni yakunlab, eshitib ko'rishga o'tadi. Juda qisqa bo'lsa — tashlanadi
  /// (false qaytadi, panel yopiladi).
  Future<bool> stop({bool limitReached = false}) async {
    if (!state.live) return state.phase == VoiceRecPhase.review;
    final gen = ++_gen;
    _stopTimer();
    state = state.copyWith(phase: VoiceRecPhase.stopping, limitReached: limitReached);
    VoiceRecResult? r;
    try {
      r = await _platform.stopRecording();
    } on VoiceNoteException {
      r = null;
    }
    if (!_alive(gen)) {
      if (r != null) unawaited(deleteVoiceNoteFile(r.path));
      return false;
    }
    final path = r?.path ?? _path;
    _path = null;
    final duration = r == null ? Duration.zero : (r.duration > Duration.zero ? r.duration : state.elapsed);
    if (r == null || path == null || duration < minLength) {
      if (path != null) unawaited(deleteVoiceNoteFile(path));
      state = const VoiceRecorderState();
      return false;
    }
    var size = 0;
    try {
      size = File(path).lengthSync();
    } catch (_) {}
    final name = path.split(Platform.pathSeparator).last;
    final note = VoiceNoteFile(
      path: path,
      name: name,
      size: size,
      duration: duration,
      levels: VoiceLevels.bucket(_samples),
    );
    state = VoiceRecorderState(
      phase: VoiceRecPhase.review,
      elapsed: duration,
      levels: state.levels,
      note: note,
      limitReached: limitReached,
    );
    return true;
  }

  /// Yozuvni (yoki tayyor faylni) tashlaydi.
  Future<void> discard() async {
    final s = state;
    _gen++;
    _stopTimer();
    state = const VoiceRecorderState();
    final path = _path;
    _path = null;
    if (s.live || s.phase == VoiceRecPhase.stopping || s.phase == VoiceRecPhase.starting) {
      try {
        await _platform.cancelRecording();
      } on VoiceNoteException {
        // Ko'prik javob bermadi — fayl baribir o'chiriladi.
      }
      if (path != null) await deleteVoiceNoteFile(path);
    }
    final note = s.note;
    if (note != null) await deleteVoiceNoteFile(note.path);
  }

  /// Tayyor yozuvni yuborish uchun oladi (panel yopiladi). Fayl endi
  /// chaqiruvchiniki: yuborilgach o'zi o'chiradi.
  VoiceNoteFile? take() {
    final note = state.note;
    if (state.phase != VoiceRecPhase.review || note == null) return null;
    state = const VoiceRecorderState();
    return note;
  }

  /// Yozilayotgan joyidan to'g'ridan-to'g'ri yuborish: to'xtatadi va oladi.
  Future<VoiceNoteFile?> finish() async {
    if (state.live && !await stop()) return null;
    return take();
  }

  // ── Ichki ishlar ──────────────────────────────────────────────────

  bool _alive(int gen) => gen == _gen && ref.mounted;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(_poll()));
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _poll() async {
    if (_polling || state.phase != VoiceRecPhase.recording) return;
    _polling = true;
    final gen = _gen;
    try {
      final s = await _platform.recordingStatus();
      if (!_alive(gen) || state.phase != VoiceRecPhase.recording) return;
      if (s.elapsed >= limit) {
        state = state.copyWith(elapsed: limit);
        unawaited(stop(limitReached: true));
        return;
      }
      if (!s.recording) {
        // Tizim yozuvni to'xtatdi (GSM qo'ng'iroq, boshqa ilova) — pauzada qoladi.
        _stopTimer();
        state = state.copyWith(phase: VoiceRecPhase.paused, elapsed: s.elapsed);
        return;
      }
      _samples.add(s.level);
      final levels = [...state.levels, s.level];
      state = state.copyWith(
        elapsed: s.elapsed,
        levels: levels.length > liveLevels ? levels.sublist(levels.length - liveLevels) : levels,
      );
    } on VoiceNoteException {
      // Bir o'lchov o'tkazib yuboriladi.
    } finally {
      _polling = false;
    }
  }
}

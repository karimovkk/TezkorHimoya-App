import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/utils/mrz.dart';

/// Kamera oynasidagi matnlar (ilova tilida).
class PassportScanTexts {
  const PassportScanTexts({
    required this.title,
    required this.hint,
    required this.reading,
    required this.done,
    required this.close,
    required this.torch,
  });

  final String title;
  final String hint;
  final String reading;
  final String done;
  final String close;
  final String torch;

  Map<String, String> toMap() => {
    'title': title,
    'hint': hint,
    'reading': reading,
    'done': done,
    'close': close,
    'torch': torch,
  };
}

/// O'qish natijasi.
sealed class PassportScanResult {
  const PassportScanResult();
}

class PassportRead extends PassportScanResult {
  const PassportRead(this.data);

  final MrzData data;
}

class PassportScanCancelled extends PassportScanResult {
  const PassportScanCancelled();
}

/// `camera_denied`, `camera_restricted`, `unavailable`, `busy`, `no_window`, `error`.
class PassportScanFailed extends PassportScanResult {
  const PassportScanFailed(this.code);

  final String code;

  bool get cameraDenied => code == 'camera_denied' || code == 'camera_restricted';
}

/// Pasport / ID-karta pastki qatorlarini (MRZ) jonli o'qish — kanal `tezkor/mrz_scanner`
/// (iOS 16+ VisionKit, `ios/Runner/DocScannerBridge.swift` → `MrzScannerBridge`). Android'da
/// kanal yo'q — [isAvailable] false va kirish nuqtasi chizilmaydi.
///
/// Kamera topgan satrlar [Mrz.parse] bilan tekshiriladi; nazorat raqamlari mos kelgan bir xil
/// natija ketma-ket [stableReads] marta chiqsagina qabul qilinadi (bitta noto'g'ri kadr formaga
/// tushmasin). Ma'lumot faqat xotirada, log qilinmaydi.
class PassportReader {
  PassportReader({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('tezkor/mrz_scanner') {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  MrzData? _candidate;
  int _hits = 0;
  MrzData? _accepted;
  bool _scanning = false;

  static const stableReads = 2;

  Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<PassportScanResult> scan(PassportScanTexts texts) async {
    if (_scanning) return const PassportScanFailed('busy');
    _scanning = true;
    _candidate = null;
    _hits = 0;
    _accepted = null;
    try {
      final ok = await _channel.invokeMethod<bool>('scan', texts.toMap());
      final data = _accepted;
      if (ok == true && data != null) return PassportRead(data);
      return const PassportScanCancelled();
    } on PlatformException catch (e) {
      return PassportScanFailed(e.code);
    } on MissingPluginException {
      return const PassportScanFailed('unavailable');
    } finally {
      _scanning = false;
      _candidate = null;
      _accepted = null;
    }
  }

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method != 'mrzText' || !_scanning || _accepted != null) return null;
    final raw = (call.arguments as Map?)?['lines'];
    final lines = raw is List ? raw.whereType<String>().toList() : const <String>[];
    if (offer(lines)) {
      try {
        await _channel.invokeMethod<bool>('accept');
      } on PlatformException {
        // Oyna allaqachon yopilgan.
      }
    }
    return null;
  }

  /// Bir kadr satrlari: barqaror natija topilsa true (va u [_accepted] ga yoziladi).
  @visibleForTesting
  bool offer(List<String> lines) {
    final r = Mrz.parse(lines);
    if (r == null) return false;
    if (r == _candidate) {
      _hits++;
    } else {
      _candidate = r;
      _hits = 1;
    }
    if (_hits < stableReads) return false;
    _accepted = r;
    return true;
  }

  @visibleForTesting
  MrzData? get accepted => _accepted;

  @visibleForTesting
  set scanningForTest(bool v) => _scanning = v;
}

final passportReaderProvider = Provider<PassportReader>((ref) => PassportReader());

/// Pasportdan o'qish shu telefonda bormi (iPhone, iOS 16+, kamerali). Xato — yo'q.
final passportReaderAvailableProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.read(passportReaderProvider).isAvailable();
  } catch (_) {
    return false;
  }
});

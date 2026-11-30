// Ovozli xabar → matn testlari uchun soxtalar (faqat test/ va test_preview/):
// nutqni tanish dvigateli, faqat fayl yuklab olishni biladigan ApiClient
// (boshqa har qanday so'rov — xato) va xotiradagi vaqtinchalik fayllar.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show CancelToken, FormData;
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/voice_text/audio_sniff.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';

/// iOS 26 telefoni kabi: o'zbekcha yo'q, ruscha tayyor, inglizcha bir marta yuklanadi.
VoiceTextCaps fakeCaps({
  VoiceLangStatus uz = VoiceLangStatus.unsupported,
  VoiceLangStatus ru = VoiceLangStatus.ready,
  VoiceLangStatus en = VoiceLangStatus.download,
}) =>
    VoiceTextCaps(engine: VoiceTextEngineKind.analyzer, langs: {VoiceLang.uz: uz, VoiceLang.ru: ru, VoiceLang.en: en});

/// Bitta `transcribe` chaqiruvi.
class FakeVoiceCall {
  FakeVoiceCall({required this.id, required this.path, required this.lang, required this.bytes});

  final int id;
  final String path;
  final VoiceLang lang;

  /// Chaqiruv paytida fayldagi baytlar (null — fayl yo'q edi).
  final Uint8List? bytes;

  AudioContainer get container => bytes == null ? AudioContainer.unknown : sniffAudio(bytes!);
}

/// Bitta ishning ssenariysi: [events] ketma-ket, keyin [failure] yoki tayyor matn.
/// [hold] — oxirgi qadamdan oldin [FakeVoiceEngine.release] yoki bekor qilishgacha kutadi.
class FakeVoiceScript {
  const FakeVoiceScript({
    this.events = const [],
    this.text = 'Здравствуйте мне нужна помощь с договором аренды',
    this.confidence = 0.86,
    this.seconds = 10.6,
    this.failure,
    this.hold = false,
  });

  final List<VoiceTextEvent> events;
  final String text;
  final double confidence;
  final double seconds;
  final VoiceTextFailure? failure;
  final bool hold;
}

class FakeVoiceEngine implements VoiceTextEngine {
  FakeVoiceEngine({this.supported = true, VoiceTextCaps? caps, this.script, this.readFile}) : caps = caps ?? fakeCaps();

  @override
  bool supported;

  VoiceTextCaps caps;

  /// Har chaqiruv uchun ssenariy (yo'q — darhol tayyor matn).
  FakeVoiceScript Function(FakeVoiceCall call)? script;

  /// Fayl baytlarini o'qish (standart — haqiqiy fayl; xotiradagi saqlovchida — undan).
  Uint8List? Function(String path)? readFile;

  int capsReads = 0;
  final calls = <FakeVoiceCall>[];
  final cancelled = <int>[];
  int settingsOpened = 0;
  final _running = <int, (StreamController<VoiceTextEvent>, Completer<void>)>{};

  /// Ushlab turilgan ishlar (eng eskisi birinchi).
  List<int> get holding => _running.keys.toList();

  @override
  Future<VoiceTextCaps> capabilities() async {
    capsReads++;
    return caps;
  }

  @override
  Stream<VoiceTextEvent> transcribe({required int id, required String path, required VoiceLang lang}) {
    final read = readFile ?? (p) => File(p).existsSync() ? File(p).readAsBytesSync() : null;
    final call = FakeVoiceCall(id: id, path: path, lang: lang, bytes: read(path));
    calls.add(call);
    final s = script?.call(call) ?? const FakeVoiceScript();
    final controller = StreamController<VoiceTextEvent>();
    final gate = Completer<void>();
    _running[id] = (controller, gate);
    unawaited(() async {
      for (final e in s.events) {
        await Future<void>.delayed(Duration.zero);
        if (controller.isClosed) return;
        controller.add(e);
      }
      if (s.hold) await gate.future;
      await Future<void>.delayed(Duration.zero);
      if (controller.isClosed) return;
      _running.remove(id);
      if (s.failure != null) {
        controller.addError(VoiceTextException(s.failure!));
      } else {
        controller.add(VoiceTextFinished(text: s.text, confidence: s.confidence, seconds: s.seconds));
      }
      await controller.close();
    }());
    return controller.stream;
  }

  /// Ushlab turilgan ishni yakunlaydi.
  void release(int id) {
    final gate = _running[id]?.$2;
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    final job = _running.remove(id);
    if (job == null) return;
    final (controller, gate) = job;
    if (!controller.isClosed) {
      controller.addError(const VoiceTextException(VoiceTextFailure.cancelled));
      await controller.close();
    }
    if (!gate.isCompleted) gate.complete();
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

/// Faqat ovozli xabar faylini beradigan ApiClient: boshqa har qanday so'rov
/// (GET, POST, yuklash) yoziladi va xato tashlaydi — production'ga hech narsa ketmaydi.
class VoiceRecordingApi extends ApiClient {
  VoiceRecordingApi(this.files) : super(tokens: SecureStore());

  /// Yo'l → fayl (yoki xato).
  final Map<String, FutureOr<DownloadedFile> Function()> files;
  final requests = <String>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    requests.add('$method $path');
    throw StateError('unexpected request: $method $path');
  }

  @override
  Future<dynamic> upload(
    String path,
    FormData Function() form, {
    String method = 'POST',
    Map<String, String>? fields,
    void Function(double fraction)? onProgress,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
  }) async {
    requests.add('UPLOAD $path');
    throw StateError('unexpected upload: $path');
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    requests.add('GET $path');
    final f = files[path];
    if (f == null) throw ApiError(404);
    return f();
  }
}

/// Xotiradagi vaqtinchalik fayllar (widget testlari: haqiqiy fayl tizimi kerak emas).
class MemoryVoiceTempStore extends VoiceTextTempStore {
  MemoryVoiceTempStore() : super(() async => Directory.systemTemp);

  final files = <String, Uint8List>{};
  int _seq = 0;

  @override
  Future<VoiceTempFile> write(Uint8List bytes, String extension) async {
    final path = '/memory/voice_text/${++_seq}/voice.$extension';
    files[path] = bytes;
    return VoiceTempFile(path, () async => files.remove(path));
  }

  Uint8List? read(String path) => files[path];
}

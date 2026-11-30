import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_events.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_poller.dart';

import 'audio_sniff.dart';
import 'opus_caf_remux.dart';
import 'voice_lang.dart';
import 'voice_text_engine.dart';
import 'voice_text_failure.dart';
import 'voice_text_state.dart';

/// Ovozli xabar → matn: holatlar, navbat va xotira (2026-11-21, 9-band).
///
/// Qoidalar:
/// - faqat foydalanuvchi bosganda ishlaydi; ovoz faqat mavjud Bearer
///   yuklab olish orqali keladi va telefondan chiqmaydi;
/// - WebM/Ogg — avval CAF'ga ko'chiriladi ([remuxOpusToCafInBackground]);
/// - bir vaqtda bitta ish, navbatda ko'pi bilan 3 ta ([VoiceTextQueue]);
/// - vaqtinchalik fayl `…/voice_text/<16 hex>/` da, ish tugashi bilan
///   (muvaffaqiyat, xato yoki to'xtatish) o'chiriladi; ilova ochilgach
///   birinchi ishda qolib ketganlari tozalanadi;
/// - matn faqat xotirada ([voiceTextResultsProvider], 100 ta), ovoz baytlari
///   ham (3 fayl / 30 MB — til almashtirilsa internetsiz qayta o'giriladi);
///   hisobdan chiqilganda hammasi tozalanadi. Hech narsa `Prefs` ga, logga
///   yoki tashqariga yozilmaydi;
/// - o'zbekcha (lotin yoki kirill) va ruscha matnni Tezkor Himoya
///   tayyorlaydi ([VoiceTextServer], backend STT 2026-11-23, §4.6): ovoz
///   yuklanmaydi va telefon dvigateli ishlamaydi. Ovozli xabar allaqachon
///   suhbatda saqlangan, so'rovda faqat xabar ID va til ketadi. Uzun xabar
///   navbatga tushadi (202): matn realtime hodisa yoki umumiy so'rovchi
///   ([transcriptPollerProvider], faqat panel ko'rinib turganda) bilan keladi;
///   ish id'lari `Prefs` da — ilova qayta ochilsa panel davom ettiradi.

/// Dvigatel (testlarda — soxtasi).
final voiceTextEngineProvider = Provider<VoiceTextEngine>((ref) => VoiceTextEngine.instance);

/// Tillar holati. Ilova qaytganda qayta o'qiladi (foydalanuvchi sozlamada til
/// o'rnatib qaytishi mumkin). Dvigatel yo'q yoki xato — [VoiceTextCaps.none].
final voiceTextCapsProvider = FutureProvider<VoiceTextCaps>((ref) async {
  final engine = ref.watch(voiceTextEngineProvider);
  if (!engine.supported) return VoiceTextCaps.none;
  final life = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(life.dispose);
  try {
    return await engine.capabilities();
  } catch (_) {
    return VoiceTextCaps.none;
  }
});

/// "Matnga o'girish" ko'rsatiladimi: dvigatel bor (iOS 26+) va telefon
/// kamida bitta tilni taniydi. Tillar o'qilguncha — dvigatel taxmini.
final voiceTextVisibleProvider = Provider<bool>((ref) {
  if (!ref.watch(voiceTextEngineProvider).supported) return false;
  return ref.watch(voiceTextCapsProvider).value?.available ?? true;
});

/// Joriy hisob (chiqishda — null): xotiradagi matn, ovoz va tanlangan til shu hisobniki.
final voiceTextOwnerProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null)),
);

/// Vaqtinchalik ovoz fayllari (testlarda — o'z papkasi yoki xotira).
final voiceTextTempStoreProvider = Provider<VoiceTextTempStore>((ref) => VoiceTextTempStore(getTemporaryDirectory));

/// WebM/Ogg → CAF (testlarda — sinxron variant).
final voiceTextRemuxProvider = Provider<Future<Uint8List> Function(Uint8List)>((ref) => remuxOpusToCafInBackground);

/// Hozirgi vaqt (testlarda — soxta soat): 429 dan keyin qayta urinish sanog'i.
final voiceTextClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Tezkor Himoya'dagi o'girish (ovozli xabar allaqachon suhbatda saqlangan):
/// `POST` va `GET …/messages/{id}/transcript` (backend STT 2026-11-23,
/// §4.6). Chat yasaydi (`ChatTranscriber.serverFor`).
@immutable
class VoiceTextServer {
  const VoiceTextServer({required this.roomId, required this.messageId, required this.request, required this.fetch});

  final String roomId;
  final String messageId;

  /// `POST` [VoiceLang.serverCode] bilan (server 20 s gacha kutadi): tayyor
  /// yoki navbatdagi ish. Xato — [ApiError] (409, 413, 429, 503 …).
  final Future<Transcript> Function(VoiceLang lang) request;

  /// `GET`: hozirgi holat.
  final Future<Transcript> Function() fetch;

  /// Tezkor Himoya o'giradigan tillar.
  static const langs = {VoiceLang.uz, VoiceLang.uzCyrl, VoiceLang.ru};
}

/// 429 da `Retry-After` bo'lmasa — shuncha soniya.
const voiceTextRetryFallbackSec = 60;

// ---------------------------------------------------------------- Tanlangan til

/// Tanlangan til: oxirgisi va har suhbat ([scope]) uchun — faqat xotirada.
class VoiceLangMemory {
  const VoiceLangMemory({this.last, this.byScope = const {}});

  final VoiceLang? last;
  final Map<String, VoiceLang> byScope;

  /// Shu suhbatda oxirgi tanlangan, bo'lmasa — umuman oxirgisi.
  VoiceLang? preferred(String scope) => byScope[scope] ?? last;
}

final voiceTextLangMemoryProvider = NotifierProvider<VoiceLangMemoryController, VoiceLangMemory>(
  VoiceLangMemoryController.new,
);

class VoiceLangMemoryController extends Notifier<VoiceLangMemory> {
  static const maxScopes = 200;

  @override
  VoiceLangMemory build() {
    ref.watch(voiceTextOwnerProvider); // boshqa hisob — yangi xotira
    return const VoiceLangMemory();
  }

  void remember(String scope, VoiceLang lang) {
    final byScope = LinkedHashMap<String, VoiceLang>.of(state.byScope)
      ..remove(scope)
      ..[scope] = lang;
    while (byScope.length > maxScopes) {
      byScope.remove(byScope.keys.first);
    }
    state = VoiceLangMemory(last: lang, byScope: byScope);
  }
}

// ---------------------------------------------------------------- Tayyor matnlar

/// Tayyor matnlar: xabar kaliti → natija, ko'pi bilan [maxEntries] (eng
/// eskisi chiqadi). Har xabarga BITTA yozuv: til almashtirilsa doim qayta
/// o'giriladi (internetsiz — ovoz baytlari xotirada).
final voiceTextResultsProvider = NotifierProvider<VoiceTextResults, Map<String, VoiceTextResult>>(VoiceTextResults.new);

class VoiceTextResults extends Notifier<Map<String, VoiceTextResult>> {
  static const maxEntries = 100;

  @override
  Map<String, VoiceTextResult> build() {
    ref.watch(voiceTextOwnerProvider);
    return const {};
  }

  VoiceTextResult? of(String key) => state[key];

  void put(String key, VoiceTextResult result) {
    final next = LinkedHashMap<String, VoiceTextResult>.of(state)
      ..remove(key)
      ..[key] = result;
    while (next.length > maxEntries) {
      next.remove(next.keys.first);
    }
    state = next;
  }

  void setHidden(String key, bool hidden) {
    final r = state[key];
    if (r == null || r.hidden == hidden) return;
    state = {...state, key: r.copyWith(hidden: hidden)};
  }
}

// ---------------------------------------------------------------- Ovoz baytlari

/// Tayyor (kerak bo'lsa CAF'ga ko'chirilgan) ovoz.
class VoiceAudio {
  const VoiceAudio(this.bytes, this.extension);

  final Uint8List bytes;

  /// Vaqtinchalik fayl kengaytmasi (`caf`, `m4a` …).
  final String extension;
}

/// Ovoz baytlari: ko'pi bilan [maxFiles] ta va [maxBytes] gacha (faqat xotirada).
class VoiceAudioCache {
  static const maxFiles = 3;
  static const maxBytes = 30 * 1024 * 1024;

  // ignore: prefer_collection_literals — tartib (eng eskisi birinchi) muhim.
  final _items = LinkedHashMap<String, VoiceAudio>();

  VoiceAudio? get(String key) {
    final v = _items.remove(key);
    if (v != null) _items[key] = v;
    return v;
  }

  void put(String key, VoiceAudio audio) {
    _items.remove(key);
    if (audio.bytes.length > maxBytes) return;
    _items[key] = audio;
    var total = _items.values.fold<int>(0, (a, v) => a + v.bytes.length);
    while (_items.length > maxFiles || total > maxBytes) {
      total -= _items.remove(_items.keys.first)!.bytes.length;
    }
  }

  int get length => _items.length;
}

final voiceTextAudioCacheProvider = Provider<VoiceAudioCache>((ref) {
  ref.watch(voiceTextOwnerProvider);
  return VoiceAudioCache();
});

// ---------------------------------------------------------------- Navbat

/// Bir vaqtda bitta ish; qolganlari kelish tartibida, ko'pi bilan [maxWaiting].
class VoiceTextQueue {
  static const maxWaiting = 3;

  Object? _active;
  final _waiting = <(Object, Completer<void>)>[];

  bool get idle => _active == null;

  int get waiting => _waiting.length;

  /// Navbat kelganda tugaydi; navbat to'la — [VoiceTextFailure.busy].
  Future<void> enter(Object ticket) {
    if (_active == null) {
      _active = ticket;
      return Future<void>.value();
    }
    if (_waiting.length >= maxWaiting) return Future.error(const VoiceTextException(VoiceTextFailure.busy));
    final c = Completer<void>();
    _waiting.add((ticket, c));
    return c.future;
  }

  /// Ishni yakunlaydi yoki navbatdan chiqaradi (necha marta chaqirilsa ham bir marta).
  void leave(Object ticket) {
    if (identical(_active, ticket)) {
      _active = null;
      if (_waiting.isNotEmpty) {
        final (next, c) = _waiting.removeAt(0);
        _active = next;
        c.complete();
      }
      return;
    }
    final i = _waiting.indexWhere((w) => identical(w.$1, ticket));
    if (i >= 0) _waiting.removeAt(i).$2.completeError(const VoiceTextException(VoiceTextFailure.cancelled));
  }
}

final voiceTextQueueProvider = Provider<VoiceTextQueue>((ref) => VoiceTextQueue());

// ---------------------------------------------------------------- Vaqtinchalik fayllar

final _random = math.Random.secure();

String _hex16() => List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

/// `<temp>/voice_text/` dagi qolib ketgan papkalarni o'chiradi (ilova
/// ochilganda; hozir ishlayotgan ish bo'lmasa chaqiriladi). Xato — e'tiborsiz.
Future<void> sweepVoiceTextTemp(Directory tempRoot) async {
  final dir = Directory('${tempRoot.path}/voice_text');
  try {
    if (!dir.existsSync()) return;
    await for (final e in dir.list()) {
      await e.delete(recursive: true);
    }
  } catch (_) {}
}

/// Vaqtinchalik ovoz fayli: har ish o'z papkasida (`<temp>/voice_text/<16 hex>/voice.<ext>`).
class VoiceTempFile {
  const VoiceTempFile(this.path, this._delete);

  final String path;
  final Future<void> Function() _delete;

  /// Papkasi bilan o'chiradi (xato — e'tiborsiz).
  Future<void> delete() => _delete();
}

/// Native qismga faqat fayl yo'li beriladi — baytlar vaqtinchalik papkaga
/// yoziladi va ish tugashi bilan o'chiriladi. Birinchi yozishda avvalgi
/// ochilishdan qolib ketganlari tozalanadi ([sweepVoiceTextTemp]).
class VoiceTextTempStore {
  VoiceTextTempStore(this._root);

  final Future<Directory> Function() _root;
  bool _swept = false;

  Future<VoiceTempFile> write(Uint8List bytes, String extension) async {
    final root = await _root();
    if (!_swept) {
      _swept = true;
      await sweepVoiceTextTemp(root);
    }
    final dir = Directory('${root.path}/voice_text/${_hex16()}');
    await dir.create(recursive: true);
    final file = File('${dir.path}/voice.$extension');
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      await _deleteDir(dir);
      rethrow;
    }
    return VoiceTempFile(file.path, () => _deleteDir(dir));
  }

  static Future<void> _deleteDir(Directory dir) async {
    try {
      if (dir.existsSync()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}

// ---------------------------------------------------------------- Bitta xabar

/// Bitta ovozli xabarning ishi. Kalit — `xona/xabar` (masalan
/// `'$roomId/${m.id}'`). Ish ketayotganda provayder yopilmaydi
/// (`keepAlive`), tugagach — oddiy autoDispose.
final voiceTextJobProvider = NotifierProvider.autoDispose.family<VoiceTextJob, VoiceTextState, String>(
  VoiceTextJob.new,
);

class VoiceTextJob extends Notifier<VoiceTextState> {
  VoiceTextJob(this.key);

  final String key;

  static int _nextId = 1;

  /// Har [start]/[cancel] da oshadi: eski ishning kech kelgan natijasi yozilmaydi.
  int _gen = 0;
  int? _engineId;
  Object? _ticket;
  KeepAliveLink? _alive;
  StreamSubscription<VoiceTextEvent>? _sub;
  Completer<VoiceTextResult?>? _done;
  Future<DownloadedFile> Function()? _load;
  VoiceTextServer? _server;
  VoiceLang? _lang;

  /// Tezkor Himoya'dagi ish kutilmoqda (202 / 409): natija, hodisalar, so'rovchi.
  Completer<Transcript?>? _wait;
  StreamSubscription<Map<String, dynamic>>? _frames;
  StreamSubscription<void>? _reconnects;
  Future<void> Function()? _pollTick;
  TranscriptPoller? _poller;

  /// Panel ko'rinib turibdi (provayderni kimdir tinglayapti): faqat shunda so'rovchi.
  bool _listened = true;

  /// `onDispose` ichida `ref` ishlatilmaydi — kerakli obyektlar oldindan olinadi.
  late VoiceTextEngine _engine;
  late VoiceTextQueue _queue;

  @override
  VoiceTextState build() {
    _engine = ref.read(voiceTextEngineProvider);
    _queue = ref.read(voiceTextQueueProvider);
    ref.listen(voiceTextOwnerProvider, (_, _) {
      // Boshqa hisob (yoki chiqish): ish to'xtaydi, matn ko'rsatilmaydi.
      _stopRunning();
      state = const VoiceTextIdle();
    });
    ref.onDispose(_stopRunning);
    ref.onCancel(() {
      _listened = false;
      _syncPoll();
    });
    ref.onResume(() {
      _listened = true;
      _syncPoll();
    });
    final cached = ref.read(voiceTextResultsProvider.notifier).of(key);
    return cached == null ? const VoiceTextIdle() : VoiceTextDone(cached);
  }

  /// [lang] tilida o'giradi. [load] — ovozli xabarni Bearer bilan yuklaydi
  /// (bayt xotirada bo'lsa chaqirilmaydi). Shu tildagi matn tayyor bo'lsa —
  /// qayta o'girilmaydi (yashirilgan bo'lsa ko'rsatiladi). [server] berilsa —
  /// matn Tezkor Himoya'dan olinadi (ovoz yuklanmaydi, dvigatel ishlamaydi);
  /// [lang] uning [VoiceTextServer.langs] ida bo'lishi kerak.
  Future<void> start(VoiceLang lang, Future<DownloadedFile> Function() load, {VoiceTextServer? server}) async {
    if (state.busy) return;
    final current = state;
    if (current is VoiceTextDone && current.result.lang == lang) {
      setHidden(false);
      return;
    }
    _load = load;
    _lang = lang;
    _server = server;
    if (server != null) return _startServer(lang, server);
    final gen = ++_gen;
    bool live() => ref.mounted && gen == _gen;
    _alive ??= ref.keepAlive();
    final queue = _queue;
    final ticket = Object();
    _ticket = ticket;
    VoiceTempFile? temp;
    try {
      if (!queue.idle) state = VoiceTextQueued(lang);
      await queue.enter(ticket);
      if (!live()) return;
      state = VoiceTextFetching(lang);
      final cache = ref.read(voiceTextAudioCacheProvider);
      var audio = cache.get(key);
      if (audio == null) {
        final file = await load();
        if (!live()) return;
        audio = await _prepare(file);
        if (!live()) return;
        cache.put(key, audio);
      }
      temp = await ref.read(voiceTextTempStoreProvider).write(audio.bytes, audio.extension);
      if (!live()) return;
      state = VoiceTextRunning(lang);
      final result = await _run(temp.path, lang, live);
      if (result == null || !live()) return;
      ref.read(voiceTextResultsProvider.notifier).put(key, result);
      state = VoiceTextDone(result);
    } on VoiceTextException catch (e) {
      if (live()) state = e.failure == VoiceTextFailure.cancelled ? _restState() : VoiceTextFailed(e.failure, lang);
    } on VoiceFormatException catch (e) {
      if (live()) state = VoiceTextFailed(e.tooLong ? VoiceTextFailure.tooLong : VoiceTextFailure.format, lang);
    } on ApiError catch (e) {
      if (live()) state = e.isAborted ? _restState() : VoiceTextFailed(VoiceTextFailure.download, lang, error: e);
    } catch (_) {
      if (live()) state = VoiceTextFailed(VoiceTextFailure.failed, lang);
    } finally {
      if (identical(_ticket, ticket)) {
        _ticket = null;
        _engineId = null;
        _sub = null;
        _done = null;
      }
      queue.leave(ticket);
      await temp?.delete();
      if (gen == _gen) {
        _alive?.close();
        _alive = null;
      }
    }
  }

  /// Tezkor Himoya'dagi o'girish (§6 "Voice messages"): `POST` va aylana
  /// (server 20 s gacha kutadi). 200 — matn; 202 — navbatda, kutiladi
  /// ([_awaitServer]); 409 `transcript_in_progress` — jim kutiladi; 503 va
  /// boshqalar — sababi bilan xato. To'xtatilsa ([cancel]) kech kelgan javob
  /// tashlanadi. Matn log qilinmaydi.
  Future<void> _startServer(VoiceLang lang, VoiceTextServer server) async {
    final gen = ++_gen;
    bool live() => ref.mounted && gen == _gen;
    _alive ??= ref.keepAlive();
    state = VoiceTextRunning(lang);
    try {
      final t = await server.request(lang);
      if (!live()) return;
      if (t.active) {
        await _awaitServer(server, lang, gen, jobId: t.jobId, queued: t.status == TranscriptStatus.queued);
      } else {
        _finishServer(t, lang);
      }
    } on ApiError catch (e) {
      if (!live()) return;
      if (e.isAborted) {
        state = _restState();
      } else if (e.isConflict) {
        // Shu xabar allaqachon o'girilmoqda (ikki marta bosildi yoki boshqa qurilmada).
        await _awaitServer(server, lang, gen, fetchNow: true);
      } else {
        state = _serverFailure(e, lang);
      }
    } catch (_) {
      if (live()) state = VoiceTextFailed(VoiceTextFailure.failed, lang);
    } finally {
      if (gen == _gen) {
        _alive?.close();
        _alive = null;
      }
    }
  }

  /// Panel ochilganda: shu xabar uchun saqlangan ish bo'lsa (ilova qayta
  /// ochilgan yoki chatga qaytilgan) — kutish davom etadi, darhol `GET`.
  void resume(VoiceTextServer server, Future<DownloadedFile> Function() load) {
    if (state.busy || state is VoiceTextDone) return;
    final TranscriptJobRecord? record;
    try {
      record = ref
          .read(transcriptJobsProvider.notifier)
          .of(TranscriptSource.voiceMessage, server.roomId, server.messageId);
    } catch (_) {
      return; // Hisob yoki xotira hali tayyor emas — saqlangan ish yo'q deb hisoblanadi.
    }
    if (record == null) return;
    final lang = VoiceLang.fromServer(record.lang) ?? VoiceLang.uz;
    _load = load;
    _lang = lang;
    _server = server;
    final gen = ++_gen;
    _alive ??= ref.keepAlive();
    unawaited(
      _awaitServer(server, lang, gen, jobId: record.jobId, fetchNow: true, persist: false).whenComplete(() {
        if (gen == _gen) {
          _alive?.close();
          _alive = null;
        }
      }),
    );
  }

  /// 202 yoki 409 dan keyin: natija `secure_chat.message.transcript`
  /// hodisasi, `GET` (panel ko'rinib tursa — umumiy so'rovchi har 5 s) yoki
  /// socket qayta ulanganda `GET` bilan keladi. Ish id'lari `Prefs` da
  /// ([persist]); natija kelgach yoki to'xtatilgach — o'chiriladi.
  Future<void> _awaitServer(
    VoiceTextServer server,
    VoiceLang lang,
    int gen, {
    String jobId = '',
    bool queued = false,
    bool fetchNow = false,
    bool persist = true,
  }) async {
    bool live() => ref.mounted && gen == _gen;
    final jobs = ref.read(transcriptJobsProvider.notifier);
    final recordKey = TranscriptJobRecord.keyOf(TranscriptSource.voiceMessage, server.roomId, server.messageId);
    if (persist) {
      jobs.put(
        TranscriptJobRecord(
          source: TranscriptSource.voiceMessage,
          roomId: server.roomId,
          itemId: server.messageId,
          jobId: jobId,
          lang: lang.serverCode,
          requestedAt: ref.read(transcriptClockProvider)(),
        ),
      );
    }
    state = VoiceTextServerWait(lang, queued: queued);
    _stopWaiting();
    final done = _wait = Completer<Transcript?>();
    void finish(Transcript t) {
      if (!done.isCompleted) done.complete(t);
    }

    // `GET` ikki marta ketma-ket "so'ralmagan" desa — ish yo'qolgan.
    var lost = 0;
    Future<void> tick() async {
      try {
        final t = await server.fetch();
        if (!live() || done.isCompleted) return;
        if (t.active) {
          lost = 0;
          state = VoiceTextServerWait(lang, queued: t.status == TranscriptStatus.queued);
        } else if (t.status != TranscriptStatus.notRequested) {
          finish(t);
        } else if (++lost >= 2) {
          finish(const Transcript(status: TranscriptStatus.failed));
        }
      } on ApiError catch (e) {
        if ((e.isForbidden || e.isNotFound) && !done.isCompleted) done.completeError(e);
      }
    }

    _pollTick = tick;
    _poller = ref.read(transcriptPollerProvider);
    _frames = ref.read(transcriptFramesProvider).listen((frame) {
      final e = TranscriptEvent.parse(frame);
      if (e is VoiceTranscriptEvent &&
          e.roomId == server.roomId &&
          e.messageId == server.messageId &&
          !e.transcript.active) {
        finish(e.transcript);
      }
    }, onError: (Object _) {});
    _reconnects = ref.read(transcriptReconnectsProvider).listen((_) => unawaited(tick()), onError: (Object _) {});
    _syncPoll();
    if (fetchNow) unawaited(tick());
    try {
      final t = await done.future;
      if (t == null || !live()) return;
      _finishServer(t, lang);
    } on ApiError catch (e) {
      if (live()) state = _serverFailure(e, lang);
    } finally {
      if (identical(_wait, done)) _stopWaiting();
      // Natija keldi yoki foydalanuvchi to'xtatdi — yozuv kerak emas (provayder
      // yopilgan bo'lsa — ilova yopilmoqda: yozuv keyingi ochilish uchun qoladi).
      if (ref.mounted) jobs.drop(recordKey);
    }
  }

  /// Tayyor yoki yiqilgan ish → holat. Tayyor, lekin matnsiz — "Nutq topilmadi".
  void _finishServer(Transcript t, VoiceLang lang) {
    if (!t.ready) {
      state = VoiceTextFailed(_sttFailure(t.errorCode), lang);
      return;
    }
    if (t.noSpeech) {
      state = VoiceTextFailed(VoiceTextFailure.empty, lang);
      return;
    }
    final result = VoiceTextResult(
      text: t.text,
      lang: VoiceLang.fromServer(t.lang) ?? lang,
      confidence: t.confidence ?? -1,
      seconds: t.durationSeconds ?? 0,
      source: VoiceTextSource.server,
      segments: t.segments,
    );
    ref.read(voiceTextResultsProvider.notifier).put(key, result);
    state = VoiceTextDone(result);
  }

  /// Kutishni to'xtatadi (hodisalar, so'rovchi). `onDispose` dan ham — `ref` siz.
  void _stopWaiting() {
    final w = _wait;
    _wait = null;
    if (w != null && !w.isCompleted) w.complete(null);
    unawaited(_frames?.cancel());
    _frames = null;
    unawaited(_reconnects?.cancel());
    _reconnects = null;
    _pollTick = null;
    _poller?.unwatch(this);
  }

  /// Ish kutilayotgan va panel ko'rinib turgan bo'lsa — umumiy so'rovchida.
  void _syncPoll() {
    final poller = _poller;
    if (poller == null) return;
    final tick = _pollTick;
    if (tick != null && _listened) {
      poller.watch(this, tick);
    } else {
      poller.unwatch(this);
    }
  }

  /// `failed` sababi (§4.7) → panel xatosi.
  static VoiceTextFailure _sttFailure(String code) {
    if (code == VoiceTextFailure.sttUnavailable.code) return VoiceTextFailure.sttUnavailable;
    return switch (TranscriptFailure.of(code)) {
      TranscriptFailure.unreadable => VoiceTextFailure.sttUnreadable,
      TranscriptFailure.tooLong => VoiceTextFailure.sttTooLong,
      TranscriptFailure.missing => VoiceTextFailure.sttMissing,
      TranscriptFailure.stale => VoiceTextFailure.sttStale,
      TranscriptFailure.busy => VoiceTextFailure.sttBusy,
      TranscriptFailure.failed => VoiceTextFailure.failed,
    };
  }

  /// Backend xatosi → holat (kod `errorCode` dan, bo'lmasa tepadagi `code`).
  VoiceTextFailed _serverFailure(ApiError e, VoiceLang lang) {
    final code = e.errorCode.isNotEmpty ? e.errorCode : str(e.data['code']).trim();
    if (e.isNetwork) return VoiceTextFailed(VoiceTextFailure.download, lang, error: e);
    if (e.isForbidden || code == VoiceTextFailure.notParticipant.code) {
      return VoiceTextFailed(VoiceTextFailure.notParticipant, lang);
    }
    if (e.isRateLimited || code == VoiceTextFailure.rateLimited.code) {
      final wait = Duration(seconds: e.retryAfterSec(voiceTextRetryFallbackSec));
      return VoiceTextFailed(VoiceTextFailure.rateLimited, lang, retryAt: ref.read(voiceTextClockProvider)().add(wait));
    }
    if (e.status == 413 || code == VoiceTextFailure.voiceTooLong.code) {
      return VoiceTextFailed(VoiceTextFailure.voiceTooLong, lang, error: e);
    }
    if (e.isNotFound) return VoiceTextFailed(VoiceTextFailure.notFound, lang);
    if (e.status == 415) return VoiceTextFailed(VoiceTextFailure.format, lang);
    if (e.isValidation || code == 'unsupported_language') return VoiceTextFailed(VoiceTextFailure.langRejected, lang);
    if (e.isProviderUnavailable) return VoiceTextFailed(_sttFailure(code), lang);
    return VoiceTextFailed(VoiceTextFailure.failed, lang);
  }

  /// Dvigatel oqimi → holatlar; natija yoki null (to'xtatildi).
  Future<VoiceTextResult?> _run(String path, VoiceLang lang, bool Function() live) {
    final id = _nextId++;
    _engineId = id;
    final done = _done = Completer<VoiceTextResult?>();
    var partial = '';
    double? fraction;
    _sub = _engine
        .transcribe(id: id, path: path, lang: lang)
        .listen(
          (event) {
            if (!live()) return;
            switch (event) {
              case VoiceTextProgress(phase: VoiceTextPhase.model, fraction: final f):
                state = VoiceTextModel(lang, f);
              case VoiceTextProgress(fraction: final f):
                fraction = f;
                state = VoiceTextRunning(lang, partial: partial, fraction: f);
              case VoiceTextPartial(:final text):
                partial = text;
                state = VoiceTextRunning(lang, partial: partial, fraction: fraction);
              case VoiceTextFinished(:final text, :final confidence, :final seconds):
                if (!done.isCompleted) {
                  done.complete(VoiceTextResult(text: text, lang: lang, confidence: confidence, seconds: seconds));
                }
            }
          },
          onError: (Object e) {
            if (!done.isCompleted) {
              done.completeError(e is VoiceTextException ? e : const VoiceTextException(VoiceTextFailure.failed));
            }
          },
          onDone: () {
            if (!done.isCompleted) done.completeError(const VoiceTextException(VoiceTextFailure.failed));
          },
          cancelOnError: true,
        );
    return done.future;
  }

  /// To'xtatish ("×"): oldingi tayyor matn bo'lsa — o'sha, aks holda boshlang'ich holat.
  void cancel() {
    if (!state.busy) return;
    _stopRunning();
    state = _restState();
  }

  /// Qayta urinib bo'lmaydigan xatolar: ishtirokchi emas, juda uzun, topilmadi.
  static const _noRetry = {VoiceTextFailure.notParticipant, VoiceTextFailure.voiceTooLong, VoiceTextFailure.notFound};

  /// Xatodan keyin xuddi shu til (va o'sha usul) bilan qayta urinish. 429
  /// dan keyin — sanoq tugaguncha hech narsa; ishtirokchi emas (403), juda
  /// uzun (413) va topilmadi (404) — yo'q.
  Future<void> retry() async {
    final load = _load;
    final current = state;
    final lang = _lang ?? (current is VoiceTextFailed ? current.lang : null);
    if (load == null || lang == null) return;
    if (current is VoiceTextFailed) {
      if (_noRetry.contains(current.failure)) return;
      final at = current.retryAt;
      if (at != null && ref.read(voiceTextClockProvider)().isBefore(at)) return;
    }
    state = const VoiceTextIdle();
    await start(lang, load, server: _server);
  }

  /// Xato yoki to'xtatishdan keyin — boshlang'ich holat.
  void reset() {
    if (state.busy) return;
    state = _restState();
  }

  void setHidden(bool hidden) {
    final s = state;
    if (s is! VoiceTextDone || s.result.hidden == hidden) return;
    ref.read(voiceTextResultsProvider.notifier).setHidden(key, hidden);
    state = VoiceTextDone(s.result.copyWith(hidden: hidden));
  }

  VoiceTextState _restState() {
    final cached = ref.read(voiceTextResultsProvider.notifier).of(key);
    return cached == null ? const VoiceTextIdle() : VoiceTextDone(cached);
  }

  /// Ketayotgan ishni to'xtatadi: navbatdan chiqaradi, native ishni bekor
  /// qiladi, kutayotgan [start] ni yakunlaydi (vaqtinchalik fayl o'chadi).
  /// `onDispose` dan ham chaqiriladi — `ref` ishlatilmaydi.
  void _stopRunning() {
    _gen++;
    _stopWaiting();
    final id = _engineId;
    final ticket = _ticket;
    final done = _done;
    _engineId = null;
    _ticket = null;
    _done = null;
    unawaited(_sub?.cancel());
    _sub = null;
    if (done != null && !done.isCompleted) done.complete(null);
    if (id != null) unawaited(_engine.cancel(id));
    if (ticket != null) _queue.leave(ticket);
    _alive?.close();
    _alive = null;
  }

  Future<VoiceAudio> _prepare(DownloadedFile file) async {
    final bytes = file.bytes is Uint8List ? file.bytes as Uint8List : Uint8List.fromList(file.bytes);
    if (bytes.isEmpty) throw const VoiceTextException(VoiceTextFailure.format);
    final kind = sniffAudio(bytes);
    if (kind.needsRemux) return VoiceAudio(await ref.read(voiceTextRemuxProvider)(bytes), 'caf');
    if (kind != AudioContainer.unknown) return VoiceAudio(bytes, kind.extension);
    // Tanilmadi — asl kengaytma bilan (telefon o'qiy olmasa — `format`).
    final ext = RegExp(r'\.([a-zA-Z0-9]{1,5})$').firstMatch(file.fileName)?.group(1)?.toLowerCase() ?? 'audio';
    return VoiceAudio(bytes, ext);
  }
}

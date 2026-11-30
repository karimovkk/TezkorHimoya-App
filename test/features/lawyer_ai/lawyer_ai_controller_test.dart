import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_api.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';

import 'lawyer_ai_fakes.dart';

void main() {
  late FakeLawyerAiRepository repo;
  late DateTime now;

  ProviderContainer make({
    LawyerAiAccess access = const LawyerAiAccess(LawyerAiStatus.available),
    String role = 'advokat',
    String lang = 'uz',
  }) {
    final c = ProviderContainer(
      overrides: lawyerAiOverrides(repo: repo, access: access, role: role, lang: lang, clock: () => now),
    );
    addTearDown(c.dispose);
    // autoDispose: tinglovchi bo'lmasa holat tashlanadi.
    final sub = c.listen(lawyerAiProvider('none'), (_, _) {});
    addTearDown(sub.close);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    repo = FakeLawyerAiRepository();
    now = DateTime(2026, 11, 21, 14);
  });

  test('a question: trimmed, one turn waiting, then the answer; session id kept, request id new', () async {
    final c = make(role: 'yurist', lang: 'ru');
    final ai = c.read(lawyerAiProvider('none').notifier);
    expect(ai.send('   '), isFalse);
    expect(ai.send('  Yaqin muddatlar?  '), isTrue);
    var s = c.read(lawyerAiProvider('none'));
    expect(s.turns.single.ask, 'Yaqin muddatlar?');
    expect(s.turns.single.status, LawyerAiTurnStatus.sending);
    expect(s.sending, isTrue);
    await settle();
    s = c.read(lawyerAiProvider('none'));
    expect(s.turns.single.status, LawyerAiTurnStatus.done);
    expect(s.turns.single.reply!.answer, 'Javob: Yaqin muddatlar?');
    expect(s.sending, isFalse);

    ai.send('Yana');
    await settle();
    expect(repo.asked, hasLength(2));
    expect(repo.asked.map((q) => q.sessionId).toSet(), {s.sessionId}, reason: 'one conversation');
    expect(repo.asked[0].requestId, isNot(repo.asked[1].requestId));
    expect(repo.asked[0].locale, 'ru');
    expect(repo.asked[0].role, 'yurist');
    expect(repo.asked[0].time, now);
  });

  test('one question at a time; long questions are cut at 4000; a closed TH AI sends nothing', () async {
    repo.hold = Completer<void>();
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    expect(ai.send('Birinchi'), isTrue);
    expect(ai.send('Ikkinchi'), isFalse, reason: 'an answer is still on its way');
    repo.hold!.complete();
    await settle();
    repo.hold = null;
    ai.send('x' * 5000);
    expect(c.read(lawyerAiProvider('none')).turns.last.ask.length, LawyerAiController.maxLength);

    final closed = make(access: LawyerAiAccess.denied);
    expect(closed.read(lawyerAiProvider('none').notifier).send('Savol'), isFalse);
    expect(closed.read(lawyerAiProvider('none')).turns, isEmpty);
  });

  test('no internet → offline; a network error after a long wait → timeout ("too long")', () async {
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    repo.error = ApiError.network();
    ai.send('Bir');
    await settle();
    expect(c.read(lawyerAiProvider('none')).turns.last.failure!.kind, LawyerAiFailureKind.offline);
    expect(c.read(lawyerAiProvider('none')).turns.last.status, LawyerAiTurnStatus.failed);

    repo.hold = Completer<void>();
    repo.error = ApiError.network();
    ai.send('Ikki');
    now = now.add(const Duration(seconds: 76));
    repo.hold!.complete();
    await settle();
    expect(c.read(lawyerAiProvider('none')).turns.last.failure!.kind, LawyerAiFailureKind.timeout);
  });

  test('retry: the same question again with a new request id; the answer replaces the error', () async {
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    repo.error = ApiError(503);
    ai.send('Savol');
    await settle();
    final failed = c.read(lawyerAiProvider('none')).turns.single;
    expect(failed.failure!.kind, LawyerAiFailureKind.failed);
    ai.retry(failed.id);
    expect(c.read(lawyerAiProvider('none')).turns.single.status, LawyerAiTurnStatus.sending);
    expect(c.read(lawyerAiProvider('none')).turns.single.failure, isNull);
    await settle();
    final done = c.read(lawyerAiProvider('none')).turns.single;
    expect(done.status, LawyerAiTurnStatus.done);
    expect(repo.asked, hasLength(2));
    expect(repo.asked[1].message, 'Savol');
    expect(repo.asked[1].requestId, isNot(repo.asked[0].requestId));
    expect(repo.asked[1].sessionId, repo.asked[0].sessionId);
    ai.retry(done.id);
    expect(repo.asked, hasLength(2), reason: 'an answered question is not sent again');
  });

  test('402: a neutral line, no retry; 403 role: TH AI is marked closed for this account', () async {
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    repo.error = ApiError(
      402,
      data: const {
        'detail': {'code': 'feature_not_enabled'},
      },
    );
    ai.send('Bir');
    await settle();
    final off = c.read(lawyerAiProvider('none')).turns.single;
    expect(off.failure!.kind, LawyerAiFailureKind.notEnabled);
    ai.retry(off.id);
    expect(repo.asked, hasLength(1));

    repo.error = ApiError(403, code: 'lawyer_copilot_role_required');
    ai.send('Ikki');
    await settle();
    expect(c.read(lawyerAiProvider('none')).turns.last.failure!.kind, LawyerAiFailureKind.role);
    expect((c.read(lawyerAiAccessProvider.notifier) as FakeLawyerAiAccess).denied, 1);
    expect(c.read(lawyerAiAccessProvider).isDenied, isTrue);
    expect(ai.send('Uch'), isFalse);
  });

  test('stop: the request is cancelled and the question is kept as "stopped" (can be sent again)', () async {
    repo.hold = Completer<void>();
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    ai.send('Uzoq savol');
    await settle();
    ai.stop();
    await settle();
    final t = c.read(lawyerAiProvider('none')).turns.single;
    expect(t.status, LawyerAiTurnStatus.stopped);
    expect(t.failure!.kind, LawyerAiFailureKind.stopped);
    expect(repo.cancelled, hasLength(1));
    expect(c.read(lawyerAiProvider('none')).sending, isFalse);
  });

  test('new chat: turns cleared, new session; a late answer of the old one is dropped', () async {
    repo.hold = Completer<void>();
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    final first = c.read(lawyerAiProvider('none')).sessionId;
    ai.send('Eski');
    await settle();
    ai.newChat();
    final s = c.read(lawyerAiProvider('none'));
    expect(s.turns, isEmpty);
    expect(s.sessionId, isNot(first));
    repo.hold!.complete();
    await settle();
    expect(c.read(lawyerAiProvider('none')).turns, isEmpty);
    expect(repo.cancelled, hasLength(1));
  });

  test('at most 60 turns are kept (the oldest drop)', () async {
    final c = make();
    final ai = c.read(lawyerAiProvider('none').notifier);
    for (var i = 0; i < LawyerAiController.maxTurns + 5; i++) {
      ai.send('Savol $i');
      await settle();
    }
    final turns = c.read(lawyerAiProvider('none')).turns;
    expect(turns, hasLength(LawyerAiController.maxTurns));
    expect(turns.first.ask, 'Savol 5');
  });

  test('leaving the page (no listener) cancels the request silently', () async {
    repo.hold = Completer<void>();
    final c = ProviderContainer(overrides: lawyerAiOverrides(repo: repo));
    addTearDown(c.dispose);
    final sub = c.listen(lawyerAiProvider('none'), (_, _) {});
    c.read(lawyerAiProvider('none').notifier).send('Savol');
    await settle();
    sub.close();
    await settle();
    await settle();
    expect(repo.cancelled, hasLength(1));
  });

  test('the real API posts only to /api/ai/assistant (POST, 75 s wait) — no actions or artifacts', () async {
    final http = _RecordingClient();
    final c = ProviderContainer(
      overrides: [
        ...lawyerAiOverrides(repo: null),
        lawyerAiRepositoryProvider.overrideWith((ref) => LawyerAiRepository(LawyerAiApi(http))),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(lawyerAiProvider('none'), (_, _) {});
    addTearDown(sub.close);
    c.read(lawyerAiProvider('none').notifier).send('Savol');
    await settle();
    await settle();
    expect(http.calls, [('POST', '/api/ai/assistant', const Duration(seconds: 75))]);
    expect((http.bodies.single as Map)['mode'], 'lawyer_copilot');
    expect(c.read(lawyerAiProvider('none')).turns.single.reply!.answer, 'ok');
  });
}

/// Tarmoqsiz `ApiClient`: so'rovlarni yozib oladi.
class _RecordingClient extends ApiClient {
  _RecordingClient() : super(tokens: SecureStore());

  final calls = <(String, String, Duration?)>[];
  final bodies = <Object?>[];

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
    calls.add((method, path, receiveTimeout));
    bodies.add(body);
    return {'answer': 'ok'};
  }
}

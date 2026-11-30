import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';

void main() {
  group('LaunchKey.parse', () {
    test('every wire value is the enum name; anything else opens Home', () {
      for (final k in LaunchKey.values) {
        expect(LaunchKey.parse(k.name), k);
      }
      for (final raw in [null, '', 'SOS', 'sos ', 'bogus', '../c/sos', 'qa_sos']) {
        expect(LaunchKey.parse(raw), LaunchKey.home, reason: '$raw');
      }
    });
  });

  group('fromUri', () {
    test('open: the key from `to`, a question in the link is never taken', () {
      final r = LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open?to=ai&q=salom&source=intent'))!;
      expect(r.key, LaunchKey.ai);
      expect(r.question, isNull);
      expect(r.source, LaunchSource.widget);
      expect(r.isLive, isFalse);
      // Hatto "intent" deb so'ralsa ham havoladan savol kelmaydi.
      final asIntent = LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open?to=ai&q=x'), source: LaunchSource.intent)!;
      expect(asIntent.question, isNull);
      expect(asIntent.source, LaunchSource.widget);
    });

    test('open: an unknown or missing key opens Home', () {
      expect(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open?to=bogus'))!.key, LaunchKey.home);
      expect(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://open'))!.key, LaunchKey.home);
    });

    test('live: the route parameter', () {
      final r = LaunchRequest.fromUri(Uri.parse('tezkorhimoya://live?kind=support&id=t1&route=/support/t1'))!;
      expect(r.isLive, isTrue);
      expect(r.route, '/support/t1');
      expect(r.source, LaunchSource.liveActivity);
      expect(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://live?kind=support')), isNull);
    });

    test('a different scheme or host is not ours', () {
      expect(LaunchRequest.fromUri(Uri.parse('https://open?to=sos')), isNull);
      expect(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://pay?to=sos')), isNull);
      expect(LaunchRequest.fromUri(Uri.parse('tg://open?to=sos')), isNull);
    });
  });

  group('fromNative', () {
    test('the question is kept only from an App Intent and only for AI', () {
      final ask = LaunchRequest.fromNative({'to': 'ai', 'source': 'intent', 'q': '  Ishdan bo\'shatishdi  '})!;
      expect(ask.key, LaunchKey.ai);
      expect(ask.source, LaunchSource.intent);
      expect(ask.question, "Ishdan bo'shatishdi");

      // Vidjet yoki Android Intent savol keltira olmaydi.
      for (final source in ['widget', 'shortcut', 'bogus', null]) {
        final r = LaunchRequest.fromNative({'to': 'ai', 'source': source, 'q': 'x'})!;
        expect(r.question, isNull, reason: '$source');
      }
      // Boshqa sahifaga savol yo'q.
      expect(LaunchRequest.fromNative({'to': 'sos', 'source': 'intent', 'q': 'x'})!.question, isNull);
    });

    test('the question is trimmed, capped at 2000 characters, empty means none', () {
      final long = LaunchRequest.fromNative({'to': 'ai', 'source': 'intent', 'q': 'a' * 2500})!;
      expect(long.question, hasLength(LaunchRequest.maxQuestion));
      // Kesish surrogat juftlikni buzmaydi (emoji).
      final emoji = LaunchRequest.fromNative({'to': 'ai', 'source': 'intent', 'q': '😀' * 2100})!;
      expect(emoji.question!.runes, hasLength(LaunchRequest.maxQuestion));
      expect(LaunchRequest.fromNative({'to': 'ai', 'source': 'intent', 'q': '   '})!.question, isNull);
    });

    test('sources and keys; a broken payload', () {
      expect(LaunchRequest.fromNative({'to': 'sos', 'source': 'widget'})!.source, LaunchSource.widget);
      expect(LaunchRequest.fromNative({'to': 'orders', 'source': 'shortcut'})!.source, LaunchSource.shortcut);
      expect(LaunchRequest.fromNative({'to': 'nope', 'source': 'shortcut'})!.key, LaunchKey.home);
      expect(LaunchRequest.fromNative(const <String, Object?>{})!.key, LaunchKey.home);
      expect(LaunchRequest.fromNative(null), isNull);
      expect(LaunchRequest.fromNative('sos'), isNull);
    });
  });

  test('quick action types: qa_<key>; foreign types are ignored', () {
    final r = LaunchRequest.fromQuickAction('qa_sos')!;
    expect(r.key, LaunchKey.sos);
    expect(r.source, LaunchSource.quickAction);
    expect(LaunchRequest.fromQuickAction('qa_bogus')!.key, LaunchKey.home);
    expect(LaunchRequest.fromQuickAction('sos'), isNull);
    expect(LaunchRequest.fromQuickAction(''), isNull);
  });

  test('value equality (used to drop duplicate deliveries); toString never shows the question', () {
    expect(LaunchRequest.fromQuickAction('qa_sos'), LaunchRequest.fromQuickAction('qa_sos'));
    expect(
      const LaunchRequest.open(LaunchKey.sos, source: LaunchSource.widget),
      isNot(const LaunchRequest.open(LaunchKey.sos, source: LaunchSource.quickAction)),
    );
    expect(const LaunchRequest.live('/support/1'), const LaunchRequest.live('/support/1'));
    const ask = LaunchRequest.open(LaunchKey.ai, source: LaunchSource.intent, question: 'maxfiy savol');
    expect(ask.toString(), isNot(contains('maxfiy')));
    expect(ask.withoutQuestion().question, isNull);
    expect(ask.withoutQuestion().key, LaunchKey.ai);
  });

  test('a register link is not an app link any more (nothing opens, nothing is taken)', () {
    expect(LaunchRequest.fromUri(Uri.parse('tezkorhimoya://register?ref=THREF001&to=sos&q=x')), isNull);
    expect(LaunchRequest.fromUri(Uri.parse('https://tezkorhimoya.uz/uz/register?ref=THREF001')), isNull);
  });
}

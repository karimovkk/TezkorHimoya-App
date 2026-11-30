import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';

/// Yangi ish signali turi.
enum NewOrderCueKind {
  /// Yangi buyurtma keldi (oyna ochildi) — eng kuchli.
  arrived,

  /// Javob muddati yaqin (`assignment_deadline_soon`).
  reminder,

  /// Engil xabar (Tezkor so'rov, hujjat so'rovi).
  notice,
}

/// Yangi buyurtma ovozi va tebranishi — "ulanish joyi" (seam): ilovada
/// [ToneNewOrderCue] (`call_tones` ohangi va tebranishi), testlarda —
/// soxtasi.
abstract interface class NewOrderCue {
  Future<void> play(NewOrderCueKind kind);
}

/// Faqat tebranish: yangi buyurtma — ikki kuchli zarba, eslatma — bitta
/// o'rtacha, xabar — engil. Testlarda (`FLUTTER_TEST`) jim.
class HapticNewOrderCue implements NewOrderCue {
  const HapticNewOrderCue();

  static final bool _testing = Platform.environment.containsKey('FLUTTER_TEST');

  @override
  Future<void> play(NewOrderCueKind kind) async {
    if (_testing) return;
    try {
      switch (kind) {
        case NewOrderCueKind.arrived:
          await HapticFeedback.heavyImpact();
          await Future<void>.delayed(const Duration(milliseconds: 160));
          await HapticFeedback.heavyImpact();
        case NewOrderCueKind.reminder:
          await HapticFeedback.mediumImpact();
        case NewOrderCueKind.notice:
          await HapticFeedback.lightImpact();
      }
    } catch (_) {
      // Tebranish bo'lmasa ham oyna ko'rinadi.
    }
  }
}

/// Ovoz bilan (2026-11-21): yangi buyurtma — yorqin ikki notali ohang
/// ([CallTone.newOrder]), eslatma — ogohlantirish ohangi ([CallTone.warning]),
/// ikkalasida qisqa ikki marta tebranish ([CallVibration.alert]); engil xabar
/// (Tezkor, hujjat so'rovi) — faqat engil tebranish. Ohang telefonning jim
/// rejimiga bo'ysunadi (native qism). Native qism ishlamasa (kanal yo'q,
/// boshqa platforma) — [HapticNewOrderCue]. Testlarda (`FLUTTER_TEST`) jim:
/// [CallTones.enabled] o'chiq, tebranish ham.
class ToneNewOrderCue implements NewOrderCue {
  const ToneNewOrderCue(this._tones);

  final CallTones _tones;

  @override
  Future<void> play(NewOrderCueKind kind) async {
    final tone = switch (kind) {
      NewOrderCueKind.arrived => CallTone.newOrder,
      NewOrderCueKind.reminder => CallTone.warning,
      NewOrderCueKind.notice => null,
    };
    if (tone == null) return const HapticNewOrderCue().play(kind);
    final played = await _tones.tone(tone);
    final buzzed = await _tones.vibrate(CallVibration.alert);
    if (!played && !buzzed) await const HapticNewOrderCue().play(kind);
  }
}

/// Yangi buyurtma signali (ovoz va tebranish).
final newOrderCueProvider = Provider<NewOrderCue>((ref) => ToneNewOrderCue(ref.watch(callTonesProvider)));

/// Hozir faol qo'ng'iroq bormi ([activeCallProvider]; ekrani kichraytirilgan
/// bo'lsa ham) — bo'lsa yangi buyurtma oynasi o'rniga ovozsiz kichik banner
/// chiqadi (kiruvchi qo'ng'iroq sahifasini host o'zi ko'radi).
final newOrderCallBusyProvider = Provider<bool>((ref) => ref.watch(activeCallProvider.select((c) => c != null)));

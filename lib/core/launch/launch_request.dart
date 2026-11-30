import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';

/// Ochish so'rovi qayerdan keldi.
enum LaunchSource {
  /// Live Activity (Dynamic Island, ekran qulfi): `tezkorhimoya://live`.
  liveActivity,

  /// Bosh ekran yoki ekran qulfi vidjeti: `tezkorhimoya://open`.
  widget,

  /// Ilova belgisini bosib turganda chiqadigan tezkor menyu (`qa_<kalit>`).
  quickAction,

  /// iOS App Intent: Siri, Shortcuts, Spotlight, Action tugmasi.
  intent,

  /// Android: Google Assistant (`shortcuts.xml`) va boshqa aniq Intent'lar.
  shortcut,
}

/// Ilovani tashqaridan ochish so'rovi — hamma manba uchun bitta ko'rinish.
///
/// Ikki xil bo'ladi:
/// - [LaunchRequest.live] — Live Activity sahifasi ([route], ruxsat etilgan
///   prefikslar — `liveRoutePrefixes`);
/// - [LaunchRequest.open] — qat'iy manzil ([key]); sahifani rol hal qiladi.
///
/// Xavfsizlik: [question] (AI'ga savol — sahifa uni o'zi yuboradi) faqat
/// iOS App Intent'dan (ilova ichidagi chaqiruv, foydalanuvchining o'zi
/// aytgan yoki yozgan) qabul qilinadi. Havola (`tezkorhimoya://...`) va
/// Android Intent'ini istalgan ilova yoki sayt ochishi mumkin — ular faqat
/// sahifa tanlaydi, hech narsa yubormaydi. Savol log qilinmaydi ([toString]).
@immutable
class LaunchRequest {
  const LaunchRequest.live(String this.route)
    : key = null,
      source = LaunchSource.liveActivity,
      question = null;

  const LaunchRequest.open(LaunchKey this.key, {this.source = LaunchSource.widget, this.question}) : route = null;

  /// Live Activity sahifasi (faqat [LaunchRequest.live]).
  final String? route;

  /// Manzil (faqat [LaunchRequest.open]).
  final LaunchKey? key;
  final LaunchSource source;

  /// AI'ga beriladigan savol (faqat [LaunchKey.ai] va [LaunchSource.intent]).
  final String? question;

  /// Savolning eng ko'p uzunligi (native tomonda ham shunday kesiladi).
  static const maxQuestion = 2000;

  bool get isLive => route != null;

  /// Native kanal (`tezkor/launch` → `take`) javobidan:
  /// `{to, source: widget|intent|shortcut, q?}`. Noma'lum manzil — bosh
  /// sahifa; savol faqat `intent` dan va faqat AI uchun (bo'sh — yo'q).
  static LaunchRequest? fromNative(Object? raw) {
    if (raw is! Map) return null;
    final to = raw['to'];
    final key = LaunchKey.parse(to is String ? to : null);
    final source = switch (raw['source']) {
      'intent' => LaunchSource.intent,
      'shortcut' => LaunchSource.shortcut,
      _ => LaunchSource.widget,
    };
    final q = raw['q'];
    final question = source == LaunchSource.intent && key == LaunchKey.ai && q is String ? cleanQuestion(q) : null;
    return LaunchRequest.open(key, source: source, question: question);
  }

  /// Tezkor menyu bandi turidan (`qa_<kalit>`); boshqa tur — null.
  static LaunchRequest? fromQuickAction(String type) {
    const prefix = 'qa_';
    if (!type.startsWith(prefix)) return null;
    return LaunchRequest.open(LaunchKey.parse(type.substring(prefix.length)), source: LaunchSource.quickAction);
  }

  /// Ilova havolasidan: `tezkorhimoya://open?to=<kalit>` (savol hech qachon
  /// olinmaydi) yoki `tezkorhimoya://live?route=<yo'l>`. Boshqasi — null.
  static LaunchRequest? fromUri(Uri uri, {LaunchSource source = LaunchSource.widget}) {
    if (uri.scheme != 'tezkorhimoya') return null;
    switch (uri.host) {
      case 'open':
        final safe = source == LaunchSource.liveActivity || source == LaunchSource.intent
            ? LaunchSource.widget
            : source;
        return LaunchRequest.open(LaunchKey.parse(uri.queryParameters['to']), source: safe);
      case 'live':
        final route = uri.queryParameters['route'] ?? '';
        return route.isEmpty ? null : LaunchRequest.live(route);
    }
    return null;
  }

  /// Savol: chetidagi bo'shliqlarsiz, [maxQuestion] belgigacha; bo'sh — null.
  static String? cleanQuestion(String raw) {
    var q = raw.trim();
    if (q.runes.length > maxQuestion) q = String.fromCharCodes(q.runes.take(maxQuestion)).trimRight();
    return q.isEmpty ? null : q;
  }

  /// Shu so'rov, savolsiz (sahifa ochiladi, hech narsa yuborilmaydi).
  LaunchRequest withoutQuestion() => question == null ? this : LaunchRequest.open(key!, source: source);

  @override
  bool operator ==(Object other) =>
      other is LaunchRequest &&
      other.route == route &&
      other.key == key &&
      other.source == source &&
      other.question == question;

  @override
  int get hashCode => Object.hash(route, key, source, question);

  /// Savol chiqarilmaydi (log'ga tushmasin).
  @override
  String toString() => isLive
      ? 'LaunchRequest.live($route)'
      : 'LaunchRequest.open(${key!.name}, ${source.name}${question == null ? '' : ', savol bor'})';
}

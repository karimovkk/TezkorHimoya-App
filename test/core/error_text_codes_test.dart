import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

// 2026-11-21 backend hujjatlaridagi yangi xato kodlari — har tilda o'z matni, kod
// `detail` ichida ham, javob tepasida ham kelishi mumkin (backend savoli 18).

/// Ilovaning 5 tili: amaldagi lotin, yangi lotin, kirill, ruscha, inglizcha.
const _locales = [
  Locale('uz'),
  Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
  Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
  Locale('ru'),
  Locale('en'),
];

/// Ikkala shakl: `{"detail": {"code": …}}` va `{"code": …}`.
List<ApiError> _shapes(int status, String code, [Map<String, Object?> extra = const {}]) => [
  ApiError.fromResponse(status, {
    'detail': {'code': code, ...extra},
  }),
  ApiError.fromResponse(status, {'code': code, ...extra}),
];

void main() {
  final cases = <(int, String, String Function(AppLocalizations))>[
    (403, 'external_seller_search_forbidden', (l) => l.commonErrPeopleSearchClosed),
    (403, 'external_seller_call_requires_paid_order', (l) => l.commonErrCallNeedsActiveOrder),
    (403, 'external_seller_invite_forbidden', (l) => l.commonErrInviteOrderClientOnly),
    (422, 'region_invalid', (l) => l.commonErrRegionInvalid),
  ];

  for (final locale in _locales) {
    final l = lookupAppLocalizations(locale);
    final lang = locale.toString();

    test('$lang: every new code has its own text, in detail and at the top level', () {
      for (final (status, code, text) in cases) {
        for (final e in _shapes(status, code)) {
          final shown = errorTextFor(l, lang, e);
          expect(shown, text(l), reason: '$lang $code');
          expect(shown, isNot(contains(code)), reason: 'the raw code is never shown');
          expect(shown, isNot(contains('—')), reason: 'GM text rule: no dash constructions');
        }
      }
    });

    test('$lang: every 402 is the same calm line, whatever the code or the server text says', () {
      for (final code in ['feature_limit_exhausted', 'anything_else']) {
        for (final e in _shapes(402, code, {'feature_key': 'sos_call_minutes', 'remaining_seconds': 0})) {
          expect(errorTextFor(l, lang, e), l.commonFeatureUnavailable, reason: '$lang $code');
        }
      }
      expect(errorTextFor(l, lang, ApiError(402)), l.commonFeatureUnavailable);
      expect(
        errorTextFor(l, lang, ApiError.fromResponse(402, {'detail': 'Limit tugadi, keyinroq urinib ko\'ring'})),
        l.commonFeatureUnavailable,
      );
    });

    void neutral(List<String> texts) {
      for (final text in texts) {
        expect(
          errorTextFor(l, lang, ApiError.fromResponse(409, {'detail': text})),
          l.commonFeatureUnavailable,
          reason: '$lang: $text',
        );
      }
    }

    test('$lang: a server text about money is replaced by the neutral line', () {
      neutral(['Tarifni tanlang', 'Payment required']);
      expect(
        errorTextFor(l, lang, ApiError.fromResponse(409, {'detail': 'Ish allaqachon yopilgan'})),
        isNot(l.commonFeatureUnavailable),
      );
    });

    // Matn yozuvga o'girilishidan OLDIN tekshiriladi ("To'lov" → "Tölov"/"Тўлов"
    // bo'lib ro'yxatdan o'tib ketmasin).
    test(
      '$lang: a money text is caught whatever script the interface converts it to',
      () => neutral(["To'lov qiling", 'Оплатите заказ']),
    );

    test("$lang: a screen's own text still wins over the shared one", () {
      final e = _shapes(422, 'region_invalid').last;
      expect(errorTextFor(l, lang, e, codes: {'region_invalid': 'own'}), 'own');
    });
  }
}

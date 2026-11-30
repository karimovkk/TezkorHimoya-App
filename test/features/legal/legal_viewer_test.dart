import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_docs.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_items.dart';
import 'package:tezkor_himoya_app/features/legal/ui/consent_gate_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_document_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_documents_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_terms_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_row.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Huquqiy hujjatlar sahifalari (2026-11-20) haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 —
// ro'yxat, "Foydalanish shartlari", rozilik oynasi va hujjat ko'ruvchisi:
// hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi;
// qatorlar ≥ 48 pt. Tarmoq yo'q (soxta ombor, production tuzilishidagi matn).

const _widths = [320.0, 375.0, 430.0];
const _langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const _scales = [1.0, 1.3, 2.0];

/// Production'dagi joriy hujjatlar (eng uzun nomlar bilan).
const _titles = {
  'user_offer': ('Foydalanuvchi ofertasi', 'ПОЛЬЗОВАТЕЛЬСКОЕ СОГЛАШЕНИЕ (ПУБЛИЧНАЯ ОФЕРТА)'),
  'privacy': ('Maxfiylik siyosati', 'ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ'),
  'platform_rules': ('Platforma qoidalari', 'ПРАВИЛА ПЛАТФОРМЫ'),
  'cookie': ('Cookie siyosati', 'ПОЛИТИКА COOKIE'),
  'personal_data_consent': (
    "Shaxsiy ma'lumotlarni qayta ishlashga rozilik",
    'СОГЛАСИЕ НА ОБРАБОТКУ ПЕРСОНАЛЬНЫХ ДАННЫХ',
  ),
  // Ruscha tarjimasi yo'q — ruscha interfeysda o'zbekcha (izoh bilan).
  'remote_assistance_consent': ('Tezkor Himoya ichida masofaviy yordamga rozilik', ''),
};

const _body =
    'TEZKOR HIMOYA ICHIDA MASOFAVIY YORDAMGA ROZILIK\n'
    'Tezkor Himoya platformasi • Tahrir 1.0 • 14.09.2026\n'
    '1. UMUMIY QOIDALAR\n'
    "1.1. Ushbu rozilik Tezkor Himoya platformasida (keyingi o'rinlarda — Platforma) masofaviy yordam ko'rsatish "
    'tartibini belgilaydi.\n'
    "1.2. Foydalanuvchi rozilikni istalgan vaqtda qaytarib olishi mumkin.\n"
    '2. Tomonlarning majburiyatlari\n'
    "2.1. Foydalanuvchi:\n"
    "a) o'zi haqida to'g'ri ma'lumot beradi;\n"
    "b) hisobining xavfsizligi uchun javob beradi.\n"
    'OPERATOR REKVIZITLARI\n'
    'STIR: 305 117 842\n'
    'Manzil: Toshkent sh., Yunusobod tumani';

class _Repo implements LegalRepository {
  ConsentDoc _doc(String slug, String lang, {bool body = false}) {
    final (uz, ru) = _titles[slug]!;
    final russian = lang == 'ru' && ru.isNotEmpty;
    return ConsentDoc.fromJson({
      'id': slug,
      'slug': slug,
      'version': '1.0',
      'title': russian ? ru : uz,
      'language': russian ? 'ru' : 'uz',
      'requested_language': lang,
      'created_at': '2026-09-14T10:00:00Z',
      if (body) 'body': _body,
    });
  }

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => [for (final slug in _titles.keys) _doc(slug, lang)];

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async => _doc(slug, lang, body: true);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => getDocBySlug(id, lang);

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);
}

class _Session extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u1', 'role': 'client', 'phone': '+998901234567'}),
  );
}

class _Gate extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.required;
}

class _GateDocs extends ConsentGateDocsController {
  _GateDocs(this.preset);
  final ConsentGateDocs preset;

  @override
  ConsentGateDocs build() => preset;
}

/// Backendga til kodi (`uz_Cyrl` → `uz`).
String _code(String lang) => lang.split('_').first;

/// Joriy hujjatlar (ro'yxatdagidek) — sinxron.
List<ConsentDoc> _docs(String lang) =>
    ConsentRules.currentConsents([for (final slug in _titles.keys) _Repo()._doc(slug, _code(lang))]);

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  required double scale,
  List<Override> overrides = const [],
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda sana ham shu yozuvda.
  final locale = previewLocale(lang);
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        legalRepositoryProvider.overrideWithValue(_Repo()),
        langCodeProvider.overrideWithValue(_code(lang)),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Hujjat qatorlari — bosiladigan joy ≥ 48 pt.
void _expectRowsTall(WidgetTester tester, String where) {
  final rows = find.byType(LegalDocRow);
  expect(rows, findsWidgets, reason: where);
  for (final e in rows.evaluate()) {
    final box = e.renderObject! as RenderBox;
    expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: row height');
  }
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  Future<void> matrix(
    WidgetTester tester,
    String name,
    Future<Widget> Function(String lang) screen, {
    List<Override> Function(String lang)? overrides,
    void Function(WidgetTester tester, String where)? check,
  }) async {
    for (final width in _widths) {
      for (final lang in _langs) {
        for (final scale in _scales) {
          final where = '$name ${width.toInt()} $lang ×$scale';
          await _pump(
            tester,
            await screen(lang),
            width: width,
            lang: lang,
            scale: scale,
            overrides: overrides?.call(lang) ?? const [],
          );
          _expectWhole(tester, where);
          check?.call(tester, where);
          await _close(tester);
        }
      }
    }
  }

  testWidgets('documents list: 320–430 × uz/uz_Cyrl/ru/en × text ×1/1.3/2', (tester) async {
    await matrix(
      tester,
      'list',
      (_) async => const LegalDocumentsScreen(),
      check: _expectRowsTall,
      overrides: (lang) => [sessionProvider.overrideWith(_Session.new)],
    );
  });

  testWidgets('terms page: numbered rows fit everywhere (the number moves above the title when narrow)', (
    tester,
  ) async {
    await matrix(
      tester,
      'terms',
      (lang) async => LegalTermsScreen(docs: LegalItem.of(_docs(lang)).whereType<LegalTermsItem>().single.docs),
      check: _expectRowsTall,
    );
  });

  testWidgets('terms page: "01" beside the title normally, above it on 320 pt with text ×2', (tester) async {
    Future<Offset> number(double width, double scale) async {
      await _pump(
        tester,
        LegalTermsScreen(docs: LegalItem.of(_docs('uz')).whereType<LegalTermsItem>().single.docs),
        width: width,
        lang: 'uz',
        scale: scale,
      );
      final n = tester.getTopLeft(find.text('01'));
      final title = tester.getTopLeft(find.text('Foydalanuvchi ofertasi'));
      await _close(tester);
      return n - title;
    }

    final beside = await number(393, 1);
    expect(beside.dx, lessThan(0), reason: 'number left of the title');
    final above = await number(320, 2);
    expect(above.dy, lessThan(0), reason: 'number above the title');
    expect(above.dx.abs(), lessThan(1), reason: 'number and title share the left edge');
  });

  testWidgets('consent gate: rows, the tick and the buttons fit everywhere', (tester) async {
    await matrix(
      tester,
      'gate',
      (_) async => const ConsentGateScreen(),
      overrides: (lang) => [
        sessionProvider.overrideWith(_Session.new),
        consentGateProvider.overrideWith(_Gate.new),
        consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: _docs(lang), updated: true))),
      ],
    );
  });

  testWidgets('viewer ("Reading", with the Uzbek-text note in ru): header and switch fit everywhere', (tester) async {
    await matrix(
      tester,
      'viewer',
      (_) async => const LegalDocumentScreen(slug: 'remote_assistance_consent'),
      check: (tester, where) {
        expect(find.byType(DocReadingView), findsOneWidget, reason: where);
        final text = tester.renderObjectList<RenderDocText>(find.byType(DocText)).map((r) => r.span.toPlainText());
        expect(text.join('\n'), isNotEmpty, reason: where);
      },
    );
  });
}

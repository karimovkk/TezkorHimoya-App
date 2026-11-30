// Huquqiy hujjatlar (2026-11-20): sozlamalardagi ro'yxat, "Foydalanish
// shartlari" sahifasi, hujjat ko'ruvchisi ("O'qish" va "Varaq") va rozilik
// oynasi — flutter test test_preview/legal_preview_test.dart →
// build/previews/legal_*.png. Tarmoq yo'q: hujjatlar soxta (production
// tuzilishida — bosh harfli sarlavhalar, bandlar alohida qatorlarda).
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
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

import 'preview_harness.dart';

/// Production'dagi 11 hujjat (`GET /legal/consents`): slug, o'zbekcha va
/// ruscha sarlavha (ruschasi backenddagidek — bosh harflarda).
const _docs = [
  ('user_offer', 'Foydalanuvchi ofertasi', 'ПОЛЬЗОВАТЕЛЬСКОЕ СОГЛАШЕНИЕ (ПУБЛИЧНАЯ ОФЕРТА)'),
  ('privacy', 'Maxfiylik siyosati', 'ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ'),
  ('platform_rules', 'Platforma qoidalari', 'ПРАВИЛА ПЛАТФОРМЫ'),
  ('cookie', 'Cookie siyosati', 'ПОЛИТИКА COOKIE'),
  (
    'personal_data_consent',
    "Shaxsiy ma'lumotlarni qayta ishlashga rozilik",
    'СОГЛАСИЕ НА ОБРАБОТКУ ПЕРСОНАЛЬНЫХ ДАННЫХ',
  ),
  // Ruscha tarjimasi yo'q — ruscha interfeysda o'zbekcha (izoh bilan).
  ('remote_assistance_consent', 'Tezkor Himoya ichida masofaviy yordamga rozilik', ''),
  ('client_advocate_contract_template', 'Mijoz-advokat shartnoma shabloni', 'ДОГОВОР ОБ ОКАЗАНИИ ЮРИДИЧЕСКОЙ ПОМОЩИ'),
  ('lawyer_partnership_offer', 'Advokat/yurist hamkorlik ofertasi', 'ДОГОВОР О СОТРУДНИЧЕСТВЕ (ПУБЛИЧНАЯ ОФЕРТА)'),
  ('organization_agreement', 'Advokatlik tuzilmasi bilan shartnoma', 'ДОГОВОР С АДВОКАТСКИМ ФОРМИРОВАНИЕМ'),
  ('age_18', "18 yoshdan katta foydalanuvchi tasdig'i", 'ВОЗРАСТНОЕ ОГРАНИЧЕНИЕ (18+)'),
];

/// Production tuzilishidagi soxta matn (sarlavhalar bosh harflarda, bandlar
/// bitta `\n` bilan, ro'yxat, atamalar va rekvizitlar). Haqiqiy hujjat matni emas.
String _uzBody(String title) =>
    '${title.toUpperCase()}\n'
    'Tezkor Himoya platformasi • Tahrir 1.0 • 14.09.2026\n'
    '1. UMUMIY QOIDALAR\n'
    "1.1. Ushbu hujjat Tezkor Himoya platformasidan (keyingi o'rinlarda — Platforma) foydalanish shartlarini "
    "belgilaydi. Bu — ko'rinish uchun soxta matn: haqiqiy hujjat ilovaga alohida yuklanadi.\n"
    "1.2. Platformada ro'yxatdan o'tgan har bir foydalanuvchi ushbu shartlarni to'liq va so'zsiz qabul qilgan "
    'hisoblanadi.\n'
    '2. ATAMALAR\n'
    '2.1. Platforma — Tezkor Himoya veb-sayti va mobil ilovasi.\n'
    "2.2. Foydalanuvchi — Platformada ro'yxatdan o'tgan jismoniy yoki yuridik shaxs.\n"
    "2.3. Mutaxassis — Platforma orqali yuridik xizmat ko'rsatuvchi advokat yoki yurist.\n"
    '3. TOMONLARNING HUQUQ VA MAJBURIYATLARI\n'
    '3.1. Foydalanuvchi:\n'
    "a) o'zi haqida to'g'ri va to'liq ma'lumot beradi;\n"
    'b) hisobining xavfsizligi uchun javob beradi;\n'
    "c) xizmat haqini belgilangan muddatda to'laydi.\n"
    "3.2. Operator xizmatlarni ushbu hujjatda belgilangan tartibda ko'rsatadi va foydalanuvchi ma'lumotlarini "
    'qonunga muvofiq himoya qiladi.\n'
    '4. YAKUNIY QOIDALAR\n'
    "4.1. Ushbu hujjat e'lon qilingan kundan boshlab kuchga kiradi va Platformada doimiy joylashtiriladi.\n"
    'OPERATOR REKVIZITLARI\n'
    '"Tezkor Himoya" MChJ\n'
    'STIR: 305 117 842\n'
    'Manzil: Toshkent sh., Yunusobod tumani';

String _ruBody(String title) =>
    '$title\n'
    'Платформа Tezkor Himoya • Редакция 1.0 • 14.09.2026\n'
    '1. ОБЩИЕ ПОЛОЖЕНИЯ\n'
    '1.1. Настоящий документ определяет условия использования платформы Tezkor Himoya (далее — Платформа). '
    'Это демонстрационный текст для предпросмотра.\n'
    '1.2. Каждый зарегистрированный пользователь считается принявшим настоящие условия полностью и безоговорочно.\n'
    '2. ПРАВА И ОБЯЗАННОСТИ СТОРОН\n'
    '2.1. Пользователь:\n'
    'а) предоставляет достоверные сведения о себе;\n'
    'б) отвечает за безопасность своей учётной записи.\n'
    '2.2. Оператор оказывает услуги в порядке, установленном настоящим документом.';

class _Legal implements LegalRepository {
  ConsentDoc _doc(String slug, String lang, {bool body = false}) {
    final (_, uz, ru) = _docs.firstWhere((d) => d.$1 == slug);
    final russian = lang == 'ru' && ru.isNotEmpty;
    final title = russian ? ru : uz;
    return ConsentDoc.fromJson({
      'id': slug,
      'slug': slug,
      'version': '1.0',
      'title': title,
      'language': russian ? 'ru' : 'uz',
      'requested_language': lang,
      'created_at': '2026-09-14T10:00:00Z',
      if (body) 'body': russian ? _ruBody(title) : _uzBody(title),
    });
  }

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => [for (final d in _docs) _doc(d.$1, lang)];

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

void main() {
  setUpAll(loadPreviewFonts);

  /// Backendga tilning faqat kodi (`uz_Cyrl` → `uz`).
  List<Override> overrides(String lang) => [
    legalRepositoryProvider.overrideWithValue(_Legal()),
    langCodeProvider.overrideWithValue(lang.split('_').first),
    // Ro'yxat rolga qarab (hamkorlik hujjatlari — faqat advokat/yuristga).
    sessionProvider.overrideWith(_Session.new),
  ];

  /// Mijozning joriy hujjatlari (yosh tasdig'isiz) — ro'yxatdan o'tishdagidek.
  Future<List<ConsentDoc>> clientDocs(String lang) async => ConsentRules.consentsFor(
    ConsentRules.currentConsents(await _Legal().listDocs(lang.split('_').first)),
    ConsentAudience.client,
  );

  /// "Foydalanish shartlari" guruhi (ilovadagi tartibda).
  Future<List<ConsentDoc>> terms(String lang) async =>
      LegalItem.of(await clientDocs(lang)).whereType<LegalTermsItem>().single.docs;

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  group('documents list', () {
    for (final (name, lang, dark, size, scale) in [
      ('legal_list_uz', 'uz', false, const Size(393, 852), 1.0),
      ('legal_list_ru_dark', 'ru', true, const Size(393, 852), 1.0),
      ('legal_list_cyrl_320_x13', 'uz_Cyrl', false, const Size(320, 640), 1.3),
    ]) {
      testWidgets(name, (tester) async {
        await savePreview(
          tester,
          name,
          const LegalDocumentsScreen(),
          overrides: overrides(lang),
          lang: lang,
          dark: dark,
          size: size,
          textScale: scale,
        );
        await close(tester);
      });
    }
  });

  group('terms page', () {
    for (final (name, lang, dark, size, scale) in [
      ('legal_terms_uz', 'uz', false, const Size(393, 852), 1.0),
      ('legal_terms_ru_dark', 'ru', true, const Size(393, 852), 1.0),
      ('legal_terms_en_320_x2', 'en', false, const Size(320, 640), 2.0),
    ]) {
      testWidgets(name, (tester) async {
        await savePreview(
          tester,
          name,
          LegalTermsScreen(docs: await terms(lang)),
          overrides: overrides(lang),
          lang: lang,
          dark: dark,
          size: size,
          textScale: scale,
        );
        await close(tester);
      });
    }
  });

  group('viewer', () {
    for (final (name, slug, lang, dark, size, scale) in [
      ('legal_viewer_reading_uz', 'user_offer', 'uz', false, const Size(393, 852), 1.0),
      ('legal_viewer_reading_cyrl', 'user_offer', 'uz_Cyrl', false, const Size(393, 852), 1.0),
      ('legal_viewer_reading_ru_dark', 'user_offer', 'ru', true, const Size(393, 852), 1.0),
      ('legal_viewer_reading_fallback_ru', 'remote_assistance_consent', 'ru', false, const Size(393, 852), 1.0),
      ('legal_viewer_reading_320_x2', 'privacy', 'uz', false, const Size(320, 640), 2.0),
    ]) {
      testWidgets(name, (tester) async {
        final doc = (await _Legal().listDocs(lang.split('_').first)).firstWhere((d) => d.slug == slug);
        await savePreview(
          tester,
          name,
          LegalDocumentScreen(slug: slug, doc: doc),
          overrides: overrides(lang),
          lang: lang,
          dark: dark,
          size: size,
          textScale: scale,
        );
        await close(tester);
      });
    }

    for (final (name, lang, dark) in [
      ('legal_viewer_pages_uz', 'uz', false),
      ('legal_viewer_pages_dark', 'ru', true),
    ]) {
      testWidgets(name, (tester) async {
        final l = await AppLocalizations.delegate.load(previewLocale(lang));
        await savePreview(
          tester,
          '${name}_base',
          const LegalDocumentScreen(slug: 'user_offer'),
          overrides: overrides(lang),
          lang: lang,
          dark: dark,
        );
        // "Varaq" — asl ko'rinish: oq A4 varaqlar.
        await tester.tap(find.text(l.docViewerModePages));
        await captureCurrent(tester, name, frames: 6);
        await close(tester);
      });
    }
  });

  testWidgets('consent gate', (tester) async {
    final docs = await clientDocs('uz');
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await savePreview(
      tester,
      'legal_gate_uz',
      const ConsentGateScreen(),
      overrides: [
        ...overrides('uz'),
        consentGateProvider.overrideWith(_Gate.new),
        consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: docs))),
      ],
    );
    // "Foydalanish shartlari" — oyna emas, alohida sahifa; hujjat — ko'ruvchida.
    await tester.tap(find.text(l.legalDocTerms));
    await captureCurrent(tester, 'legal_gate_uz_terms');
    await tester.tap(find.text('Cookie siyosati'));
    await captureCurrent(tester, 'legal_gate_uz_terms_doc', frames: 6);
    await close(tester);
  });

  testWidgets('consent gate ru 320 x2', (tester) async {
    final docs = await clientDocs('ru');
    await savePreview(
      tester,
      'legal_gate_ru_320_x2',
      const ConsentGateScreen(),
      overrides: [
        ...overrides('ru'),
        consentGateProvider.overrideWith(_Gate.new),
        consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: docs, updated: true))),
      ],
      lang: 'ru',
      size: const Size(320, 640),
      textScale: 2,
    );
    await close(tester);
  });
}

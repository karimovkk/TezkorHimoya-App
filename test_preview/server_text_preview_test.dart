// Backend matnlari ilova yozuvida (2026-11-18, 2.2-B): kirill va yangi lotin
// alifbosida asosiy ekranlar — matn sig'ishi va kesilishini tekshirish uchun.
//   flutter test test_preview/server_text_preview_test.dart
//   → build/previews/st_*.png
// Tarmoq yo'q: hammasi soxta ma'lumot.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_chat_screen.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_home_screen.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_document_screen.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/notifications_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/orders_screen.dart';

import 'fakes/ai_fakes.dart';
import 'fakes/base_fakes.dart';
import 'fakes/home_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'fakes/notifications_fakes.dart';
import 'fakes/orders_fakes.dart';
import 'preview_harness.dart';

/// Ko'rinishlar: (yozuv, kenglik, qorong'i).
const _variants = [('uz_Cyrl', 393.0, false), ('uz_Latn', 320.0, true)];

String _name(String screen, String lang, double width, bool dark) =>
    'st_${screen}_${lang == 'uz_Cyrl' ? 'cyrl' : 'latn'}_${width.round()}${dark ? '_dark' : ''}';

Future<Prefs> _prefs() async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  return Prefs(await SharedPreferences.getInstance());
}

/// Joriy kadrni (bosishdan keyin) saqlaydi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Daraxt yopiladi: taymerlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Production tuzilishidagi soxta oferta (bosh harfli sarlavhalar, bandlar
/// alohida qatorlarda, havola va e-pochta bilan). Haqiqiy hujjat matni emas.
class _Legal implements LegalRepository {
  ConsentDoc _doc(String slug) => ConsentDoc.fromJson({
    'id': slug,
    'slug': slug,
    'version': '1.0',
    'title': 'Foydalanuvchi ofertasi',
    'language': 'uz',
    'requested_language': 'uz',
    'created_at': '2026-09-14T10:00:00Z',
    'body':
        'FOYDALANUVCHI OFERTASI\n'
        'Tezkor Himoya platformasi • Tahrir 1.0 • 14.09.2026\n'
        '1. UMUMIY QOIDALAR\n'
        "1.1. Bu — ko'rinish uchun soxta matn: haqiqiy hujjat backenddan yuklanadi.\n"
        "1.2. Shaxsiy ma'lumotlar O'zbekiston Respublikasi qonunchiligiga muvofiq qayta ishlanadi.\n"
        '2. TOMONLARNING HUQUQ VA MAJBURIYATLARI\n'
        "2.1. Foydalanuvchi o'zi haqida to'g'ri ma'lumot beradi va hisobining xavfsizligi uchun javob beradi.\n"
        "2.2. Savollar bo'yicha: https://tezkorhimoya.uz/help yoki support@tezkorhimoya.uz manziliga yozing.",
  });

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => [_doc('user_offer')];

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async => _doc(slug);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => getDocBySlug(id, lang);

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);
}

List<Override> _lawyers() => [...basePreviewOverrides(), ...lawyersPreviewOverrides()];

GoRouter _aiRouter(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: Routes.ai,
      builder: (_, _) => const AiHomeScreen(),
      routes: [
        GoRoute(
          path: ':chatId',
          builder: (_, s) => AiChatScreen(chatId: s.pathParameters['chatId']!),
        ),
      ],
    ),
  ],
);

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  for (final (lang, width, dark) in _variants) {
    testWidgets('home $lang', (tester) async {
      final prefs = await _prefs();
      await savePreview(
        tester,
        _name('home', lang, width, dark),
        const HomeScreen(),
        overrides: [...basePreviewOverrides(), ...homePreviewOverrides(), prefsProvider.overrideWithValue(prefs)],
        lang: lang,
        dark: dark,
        size: Size(width, 1500),
      );
      await _close(tester);
    });

    testWidgets('services (categories) $lang', (tester) async {
      await savePreview(
        tester,
        _name('services', lang, width, dark),
        const LawyersScreen(),
        overrides: _lawyers(),
        lang: lang,
        dark: dark,
        size: Size(width, 1900),
      );
      await _close(tester);
    });

    testWidgets('category services $lang', (tester) async {
      await savePreview(
        tester,
        _name('category', lang, width, dark),
        const LawyersScreen(),
        overrides: _lawyers(),
        lang: lang,
        dark: dark,
        size: Size(width, 1300),
      );
      final card = find.byKey(const ValueKey('category-uy_joy_va_kochmas_mulk'), skipOffstage: false);
      await tester.ensureVisible(card);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(card);
      await _capture(tester, _name('category', lang, width, dark));
      await _close(tester);
    });

    testWidgets('notifications $lang', (tester) async {
      await savePreview(
        tester,
        _name('notifications', lang, width, dark),
        const NotificationsScreen(),
        overrides: [...basePreviewOverrides(), ...notificationsPreviewOverrides()],
        lang: lang,
        dark: dark,
        size: Size(width, 1100),
      );
      await _close(tester);
    });

    testWidgets('legal document $lang', (tester) async {
      await savePreview(
        tester,
        _name('legal', lang, width, dark),
        const LegalDocumentScreen(slug: 'user_offer'),
        overrides: [legalRepositoryProvider.overrideWithValue(_Legal()), langCodeProvider.overrideWithValue('uz')],
        lang: lang,
        dark: dark,
        size: Size(width, 1100),
      );
      await _close(tester);
    });

    testWidgets('ai chat with an answer $lang', (tester) async {
      final router = _aiRouter(Routes.aiChat(aiPreviewChatId));
      addTearDown(router.dispose);
      await savePreview(
        tester,
        _name('ai_chat', lang, width, dark),
        const SizedBox(),
        router: router,
        overrides: [...basePreviewOverrides(), ...aiPreviewOverrides()],
        lang: lang,
        dark: dark,
        size: Size(width, 1900),
      );
      await _close(tester);
    });

    testWidgets('orders $lang', (tester) async {
      final prefs = await _prefs();
      await savePreview(
        tester,
        _name('orders', lang, width, dark),
        const OrdersScreen(),
        overrides: [...basePreviewOverrides(), prefsProvider.overrideWithValue(prefs), ...ordersPreviewOverrides()],
        lang: lang,
        dark: dark,
        size: Size(width, 1500),
      );
      await _close(tester);
    });
  }
}

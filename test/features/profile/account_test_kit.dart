// «Hisob va aloqa» (w3-account, 2026-11-23) sahifalari uchun umumiy test
// qobig'i: haqiqiy shriftlar bilan ekran eni, til (5 yozuv), tizim matni
// kattaligi, yorug'/qorong'i tema; "hech narsa kesilmagan" va "≥ 48 pt"
// tekshiruvlari. Tarmoqqa hech narsa ketmaydi — repozitoriylar soxta.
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
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../../test_preview/preview_harness.dart' show previewLocale;

/// Joylashuv matritsasi (paket talabi): 320/375/393/430 pt × 4 til × 3 matn.
const kitWidths = [320.0, 375.0, 393.0, 430.0];
const kitLangs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const kitScales = [1.0, 1.3, 2.0];

AppLocalizations kitL10n(String lang) => lookupAppLocalizations(previewLocale(lang));

/// Kirgan foydalanuvchi ([role]: `client`, `advokat`, `yurist`). [extra] —
/// `/auth/me` ning qo'shimcha maydonlari (masalan, `telegram_linked`).
class KitSession extends SessionController {
  KitSession({this.role = 'client', this.extra = const {}});

  final String role;
  final Map<String, dynamic> extra;

  /// `refreshUser` chaqiruvlari soni (soxta: tarmoqsiz).
  int refreshes = 0;

  /// Keyingi `refreshUser` javobi (berilsa — foydalanuvchi shu maydonlar bilan yangilanadi).
  Map<String, dynamic>? nextMe;

  /// Berilsa — keyingi `refreshUser` foydalanuvchini butunlay shu JSON bilan almashtiradi.
  Map<String, dynamic>? replaceMe;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'me', 'role': role, 'name': 'Aziz Karimov', ...extra}),
  );

  @override
  Future<void> refreshUser() async {
    refreshes++;
    final replace = replaceMe;
    if (replace != null) {
      state = state.copyWith(user: AppUser.fromJson(replace));
      return;
    }
    final next = nextMe;
    if (next != null) state = state.copyWith(user: AppUser.fromJson({...state.user!.raw, ...next}));
  }

  @override
  Future<void> patchUser(Map<String, dynamic> patch) async {
    state = state.copyWith(user: AppUser.fromJson({...state.user!.raw, ...patch}));
  }
}

/// [child] ilova temasi va tilida, [scale] matn kattaligida, [width] × [height]
/// ekranda. [settle] — animatsiyalar tugaguncha.
Future<void> pumpAccount(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  double width = 393,
  double height = 900,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool settle = true,
}) async {
  // Piksel zichligi 1 — matn joylashuvi bir xil, chizish tezroq (mashina band).
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: c!,
        ),
        home: child,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Daraxt yopiladi (taymerlar to'xtaydi).
Future<void> closeAccount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…" yoki qator chegarasi), so'z o'rtasidan
/// bo'linmagan va hech narsa toshmagan. Matn maydonlari (yo'riqnoma) — alohida.
void expectNothingCut(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Matn maydonlari (yo'riqnoma, yorliq) kesilmagan.
void expectFieldsWhole(WidgetTester tester, String where) {
  for (final e in find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: field text "${p.text.toPlainText()}" is cut');
  }
}

/// Bosiladigan tugmalar ≥ 48 pt (to'liq enli, oddiy va belgili tugmalar).
void expectTapTargets(WidgetTester tester, String where) {
  void check(Finder f, String kind) {
    for (final e in f.evaluate()) {
      final box = e.renderObject;
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(47.5), reason: '$where: a $kind is lower than 48 pt');
    }
  }

  check(find.byType(WideButton), 'wide button');
  check(find.byType(FilledButton), 'button');
  check(find.byType(OutlinedButton), 'button');
  check(find.byType(TextButton), 'text button');
  check(find.byType(IconButton), 'icon button');
}

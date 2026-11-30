// Dizayn ko'rinishi (preview): vidjetni haqiqiy shriftlar bilan iPhone
// o'lchamida chizib, PNG qilib saqlaydi — simulyatorsiz dizaynni ko'rish uchun.
//
//   await loadPreviewFonts();               // setUpAll ichida, bir marta
//   await savePreview(tester, 'home', widget, overrides: [...]);
//   → build/previews/home.png  (393×852 pt, 3x)
//
// Rasmlar (PNG/SVG) va shriftlar ilova assetlaridan olinadi; tarmoq yo'q.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

/// Ilovaning hamma shriftlarini (Onest, Inter, Phosphor ikonkalari) yuklaydi.
Future<void> loadPreviewFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final font in (f['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Ko'rinish tili: `uz`, `ru`, `en` yoki o'zbek yozuvi bilan — `uz_Cyrl`
/// (kirill), `uz_Latn` (yangi lotin alifbosi).
Locale previewLocale(String lang) {
  final parts = lang.split(RegExp('[-_]'));
  return parts.length > 1 ? Locale.fromSubtags(languageCode: parts.first, scriptCode: parts[1]) : Locale(parts.first);
}

/// [child] ni ilova temasi va tarjimalari bilan chizib,
/// `build/previews/<name>.png` ga saqlaydi. [router] berilsa (GoRouter va h.k.),
/// `MaterialApp.router` ishlatiladi, aks holda [child] `home` bo'ladi.
/// [lang] — [previewLocale] ko'rinishida. [textScale] — tizimdagi matn
/// kattaligi (1 — oddiy).
Future<File> savePreview(
  WidgetTester tester,
  String name,
  Widget child, {
  List<Override> overrides = const [],
  RouterConfig<Object>? router,
  String lang = 'uz',
  bool dark = false,
  Size size = const Size(393, 852),
  Duration settle = const Duration(seconds: 2),
  double textScale = 1,
}) async {
  // flutter_test soyalarni xiralashtirmay chizadi — haqiqiy ko'rinish uchun yoqamiz.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda pul va sana yordamchilari ham shu yozuvda.
  if (previewLocale(lang).scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = previewLocale(lang).toString();
    addTearDown(() => Intl.defaultLocale = null);
  }
  final key = GlobalKey();
  final delegates = const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];
  Widget wrap(BuildContext context, Widget? c) {
    final body = RepaintBoundary(key: key, child: c ?? const SizedBox());
    if (textScale == 1) return body;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: body,
    );
  }

  final app = router == null
      ? MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: delegates,
          builder: wrap,
          home: child,
        )
      : MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: previewLocale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: delegates,
          builder: wrap,
          routerConfig: router,
        );
  await tester.pumpWidget(ProviderScope(retry: (_, _) => null, overrides: overrides, child: app));
  // Rasmlar (asset) va SVG'lar asinxron yuklanadi: haqiqiy vaqt bilan kutamiz.
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(settle ~/ 4);
  }
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  return file;
}

/// [savePreview] dan keyin (bosish, oyna ochish va h.k.) joriy kadrni
/// `build/previews/<name>.png` ga saqlaydi (oynalar ham kiradi).
Future<File> captureCurrent(WidgetTester tester, String name, {int frames = 4}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  return file;
}

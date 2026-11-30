import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_panel.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Profil boshi — qayta ishlatiladigan ko'k panel (2026-11-21, advokat v3 "A";
/// ko'rinishi mijozdagi `ProfileHeader` bilan bir xil).
class _Seller extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u1', 'role': 'advokat', 'name': 'Dilnoza Rahimova'}),
  );
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts(notifications: 2, chats: 3);
}

/// 1×1 shaffof PNG.
final _png =
    'data:image/png;base64,${base64Encode(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='))}';

class _Calls {
  int primary = 0;
  int secondary = 0;
  int camera = 0;
}

ProfilePanel _panel(
  _Calls calls,
  AppLocalizations l, {
  String name = 'Dilnoza Rahimova',
  bool verified = true,
  bool camera = true,
  bool busy = false,
  String avatarUrl = '',
}) => ProfilePanel(
  name: name,
  verified: verified,
  subtitle: 'Advokat · Toshkent shahri',
  phone: '+998935551122',
  userId: 'TH-200118',
  avatarUrl: avatarUrl,
  onCamera: camera ? () => calls.camera++ : null,
  cameraBusy: busy,
  primaryLabel: l.profileEditTitle,
  onPrimary: () => calls.primary++,
  secondaryLabel: l.commonSupport,
  onSecondary: () => calls.secondary++,
);

Future<void> _pump(
  WidgetTester tester,
  Widget Function(AppLocalizations l) panel, {
  Size size = const Size(393, 852),
  Locale locale = const Locale('uz'),
  double text = 1,
  bool dark = false,
  // Aylanuvchi belgi (rasm saqlanmoqda) to'xtamaydi — `pumpAndSettle` emas.
  bool settle = true,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(_Seller.new), badgesProvider.overrideWith(_Badges.new)],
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(body: ListView(children: [panel(AppLocalizations.of(context))])),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// [target] ni o'rab turgan eng kichik, kamida 48 pt balandlikdagi bosish maydoni.
Rect _tapArea(WidgetTester tester, Finder target) {
  final areas = [
    for (final e in find.ancestor(of: target, matching: find.byType(GestureDetector)).evaluate())
      if ((e.renderObject! as RenderBox).size.height >= 48) tester.getRect(find.byWidget(e.widget)),
  ];
  return areas.first;
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  testWidgets('blue panel: title, chats and bell, avatar, name with the seal, role line, phone, ID, two buttons', (
    tester,
  ) async {
    final calls = _Calls();
    await _pump(tester, (l) => _panel(calls, l));
    expect(find.text(l.profileTitle), findsOneWidget);
    expect(find.byType(ChatsButton), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(find.descendant(of: find.byType(ChatsButton), matching: find.text('3')), findsOneWidget);
    expect(find.byType(PersonAvatar), findsOneWidget, reason: 'no picture — initials');
    expect(find.text('DR'), findsOneWidget);
    expect(find.textContaining('Dilnoza Rahimova'), findsOneWidget);
    expect(find.byIcon(AppIcons.verifiedFill), findsOneWidget);
    expect(find.text('Advokat · Toshkent shahri'), findsOneWidget);
    expect(find.text('+998 93 555 11 22'), findsOneWidget, reason: 'the owner sees the full phone, formatted');
    expect(find.text(l.commonUserId('TH-200118')), findsOneWidget);
    expect(find.byIcon(AppIcons.cameraFill), findsOneWidget);

    // Oq status bar (ko'k panel ustida).
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byWidgetPredicate((w) => w is AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value, SystemUiOverlayStyle.light);

    // Tartib: ism → rol qatori → telefon → ID → tugmalar.
    double y(Finder f) => tester.getCenter(f).dy;
    expect(y(find.textContaining('Dilnoza')) < y(find.text('Advokat · Toshkent shahri')), isTrue);
    expect(y(find.text('Advokat · Toshkent shahri')) < y(find.text('+998 93 555 11 22')), isTrue);
    expect(y(find.text('+998 93 555 11 22')) < y(find.text(l.commonUserId('TH-200118'))), isTrue);
    expect(y(find.text(l.commonUserId('TH-200118'))) < y(find.text(l.profileEditTitle)), isTrue);
    expect(
      tester.getCenter(find.text(l.profileEditTitle)).dx,
      lessThan(tester.getCenter(find.text(l.commonSupport)).dx),
    );

    await tester.tap(find.text(l.profileEditTitle));
    await tester.tap(find.text(l.commonSupport));
    expect((calls.primary, calls.secondary), (1, 1));
  });

  testWidgets('no seal when not verified; an empty name says "not set"', (tester) async {
    await _pump(tester, (l) => _panel(_Calls(), l, verified: false, name: '  '));
    expect(find.byIcon(AppIcons.verifiedFill), findsNothing);
    expect(find.textContaining(l.profileNotSet), findsOneWidget);
    expect(find.text('TH'), findsOneWidget, reason: 'initials, not an hourglass');
  });

  testWidgets('the ID chip copies the ID (a 48 pt tap area around the small chip)', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, (l) => _panel(_Calls(), l));
    final chip = find.text(l.commonUserId('TH-200118'));
    final area = _tapArea(tester, chip);
    expect(area.height, greaterThanOrEqualTo(48));
    // Kapsuladan tashqarida (ko'rinishi ~28 pt), lekin 48 pt maydon ichida bosish.
    await tester.tapAt(area.topLeft + const Offset(4, 3));
    await tester.pumpAndSettle();
    expect(copied, 'TH-200118');
    expect(find.text(l.commonCopied), findsOneWidget);
  });

  testWidgets('camera: a 48 pt button; busy — a spinner and no tap; none — no button', (tester) async {
    final calls = _Calls();
    await _pump(tester, (l) => _panel(calls, l));
    final button = find.bySemanticsLabel(l.profilePhotoChange);
    expect(button, findsOneWidget);
    final area = _tapArea(tester, find.byIcon(AppIcons.cameraFill));
    expect(area.size, const Size(48, 48));
    await tester.tap(find.byIcon(AppIcons.cameraFill));
    expect(calls.camera, 1);
    // Ko'k doiradan tashqarida, lekin 48 pt maydon ichida.
    await tester.tapAt(area.topLeft + const Offset(3, 3));
    expect(calls.camera, 2);

    await _pump(tester, (l) => _panel(calls, l, busy: true), settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(CircularProgressIndicator), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(calls.camera, 2);
    expect(
      tester.getSemantics(find.bySemanticsLabel(l.profilePhotoChange)),
      isSemantics(label: l.profilePhotoChange, isButton: true, isEnabled: false, hasTapAction: false),
    );

    await _pump(tester, (l) => _panel(calls, l, camera: false));
    expect(find.byIcon(AppIcons.cameraFill), findsNothing);
    expect(find.bySemanticsLabel(l.profilePhotoChange), findsNothing);
  });

  testWidgets('a data: picture is shown instead of the initials', (tester) async {
    await _pump(tester, (l) => _panel(_Calls(), l, avatarUrl: _png));
    final image = find.descendant(of: find.byType(ProfilePanel), matching: find.byType(Image));
    expect(tester.widgetList<Image>(image).where((i) => i.image is MemoryImage), hasLength(1));
    expect(find.byType(PersonAvatar), findsNothing);
    // Buzilgan havola — bosh harflar.
    await _pump(tester, (l) => _panel(_Calls(), l, avatarUrl: 'data:image/png;base64,@@@'));
    expect(find.byType(PersonAvatar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom actions replace chats and bell', (tester) async {
    await _pump(
      tester,
      (l) => ProfilePanel(
        name: 'Ali',
        actions: const [Icon(AppIcons.settings)],
        primaryLabel: 'A',
        onPrimary: () {},
        secondaryLabel: 'B',
        onSecondary: () {},
      ),
    );
    expect(find.byType(ChatsButton), findsNothing);
    expect(find.byIcon(AppIcons.settings), findsOneWidget);
    expect(find.text(l.commonUserId('')), findsNothing, reason: 'no ID — no chip');
  });

  group('real fonts', () {
    setUpAll(loadPreviewFonts);

    for (final width in [320.0, 375.0, 393.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final text in [1.0, 1.3, 2.0]) {
          final dark = width == 320 && text == 2;
          testWidgets('$lang ${width.toInt()} pt ×$text${dark ? ' dark' : ''}: nothing is cut or overflows', (
            tester,
          ) async {
            final calls = _Calls();
            await _pump(
              tester,
              (l) => _panel(calls, l, name: 'Dilnoza Abdurahmonova-Rahimova'),
              size: Size(width, 900),
              locale: previewLocale(lang),
              text: text,
              dark: dark,
            );
            expect(tester.takeException(), isNull);
            final panel = find.byType(ProfilePanel);
            for (final e in find.descendant(of: panel, matching: find.byType(RichText)).evaluate()) {
              final p = e.renderObject! as RenderParagraph;
              if (!p.attached || !p.hasSize) continue;
              final s = p.text.toPlainText();
              expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
              expect(
                p.getMinIntrinsicWidth(double.infinity),
                lessThanOrEqualTo(p.size.width + 0.5),
                reason: '"$s" splits a word',
              );
            }
            for (final b in tester.widgetList<FilledButton>(
              find.descendant(of: panel, matching: find.byType(FilledButton)),
            )) {
              final size = tester.getSize(find.byWidget(b));
              expect(size.height, greaterThanOrEqualTo(48), reason: 'button height');
            }
            // Ikki tugma bir xil balandlikda.
            final heights = {
              for (final b in find.descendant(of: panel, matching: find.byType(FilledButton)).evaluate())
                (b.renderObject! as RenderBox).size.height.toStringAsFixed(1),
            };
            expect(heights, hasLength(1));
          });
        }
      }
    }
  });
}

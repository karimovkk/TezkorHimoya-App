import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

/// Advokatning yopiq bo'limlari (2026-11-21): qaysi holatda qulf va oyna matni.
SessionState _s(String role, {String status = 'active', Map<String, dynamic>? cabinet}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'u1', 'role': role, 'account_status': status}),
  seller: cabinet == null ? null : SellerAccess.fromJson(cabinet),
);

Future<void> _pump(
  WidgetTester tester,
  Widget sheet, {
  Size size = const Size(393, 852),
  Locale locale = const Locale('uz'),
  double text = 1,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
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
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      home: sheet,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  test('orders: locked only for a seller that is not verified yet', () {
    expect(sellerOrdersLock(_s('client')), isNull);
    expect(sellerOrdersLock(_s('yurist', cabinet: {'limited_access': false})), isNull);
    expect(sellerOrdersLock(_s('advokat', cabinet: {'limited_access': true})), SellerLock.verify);
    // Kabinet hali o'qilmagan: hisob holati bo'yicha (router bilan bir xil).
    expect(sellerOrdersLock(_s('advokat', status: 'pending')), SellerLock.verify);
    expect(sellerOrdersLock(_s('advokat')), isNull);
  });

  test('chats: not verified — "get verified"; verified but secure chat closed — "contact support"', () {
    expect(sellerChatsLock(_s('client')), isNull);
    expect(sellerChatsLock(_s('yurist', cabinet: {'limited_access': false})), isNull);
    expect(sellerChatsLock(_s('advokat', cabinet: {'limited_access': true})), SellerLock.verify);
    expect(
      sellerChatsLock(
        _s(
          'advokat',
          cabinet: {
            'limited_access': false,
            'available_actions': {'secure_chat': false},
          },
        ),
      ),
      SellerLock.chatsClosed,
    );
    expect(sellerChatsLock(_s('advokat', status: 'pending')), SellerLock.verify);
    expect(sellerChatsLock(_s('advokat')), isNull, reason: 'cabinet not loaded yet: nothing is assumed');
  });

  testWidgets('the sheet: a live lock (no robot), the reason and one way out', (tester) async {
    for (final (place, lock, title, action) in [
      (SellerLockedPlace.orders, SellerLock.verify, l.sellerV3KitLockOrdersTitle, l.sellerKitMenuVerify),
      (SellerLockedPlace.chats, SellerLock.verify, l.sellerV3KitLockChatsTitle, l.sellerKitMenuVerify),
      // 2026-11-24: pastki menyudagi TH AI — o'z matni ("Buyurtmalar…" emas).
      (SellerLockedPlace.ai, SellerLock.verify, l.sellerV3KitLockAiTitle, l.sellerKitMenuVerify),
      (
        SellerLockedPlace.chats,
        SellerLock.chatsClosed,
        l.sellerV3KitLockChatsClosedTitle,
        l.sellerV3KitLockSupportAction,
      ),
    ]) {
      await _pump(tester, SellerLockSheet(place: place, lock: lock));
      final sheet = tester.widget<RobotSheet>(find.byType(RobotSheet));
      expect(sheet.icon, AppIcons.duoLock);
      expect(find.text(title), findsOneWidget, reason: '$place $lock');
      expect(find.text(action), findsOneWidget, reason: '$place $lock');
    }
    expect(l.sellerKitMenuVerify, "Tasdiqdan o'tish");
  });

  group('real fonts', () {
    setUpAll(loadPreviewFonts);

    for (final (lang, width, text) in [
      ('uz', 320.0, 2.0),
      ('uz_Cyrl', 320.0, 2.0),
      ('ru', 320.0, 2.0),
      ('en', 375.0, 1.3),
      ('ru', 430.0, 1.0),
    ]) {
      testWidgets('$lang ${width.toInt()} pt ×$text: the sheet fits, nothing is cut', (tester) async {
        await _pump(
          tester,
          const SellerLockSheet(place: SellerLockedPlace.orders, lock: SellerLock.verify, animate: false),
          size: Size(width, 700),
          locale: previewLocale(lang),
          text: text,
        );
        expect(tester.takeException(), isNull);
        for (final e in find.byType(RichText).evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          if (!p.attached || !p.hasSize) continue;
          expect(p.didExceedMaxLines, isFalse, reason: '"${p.text.toPlainText()}" is cut');
        }
      });
    }
  });
}

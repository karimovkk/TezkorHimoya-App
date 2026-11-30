import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/logic/home_providers.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/active_orders_section.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_no_messages.dart';

import '../helpers/app_harness.dart';
import 'ai/ai_test_app.dart';

/// Ma'lumot yo'q holatlari (2026-11-19, foydalanuvchi talabi: "ma'lumot
/// yo'qligi sabab chiqadigan belgi jonli bo'lsin"): qo'lda yasalgan bo'sh
/// holatlar ham haqiqiy vidjetlarda jonli `IconBadge` ni ko'rsatadi — eski
/// tinch `IconTile` / `DuoIcon` va AI tarixidagi och doira foni emas. Rang
/// siyosati avvalgidek: kulrang (nofaol) qatorlar kulrang, qolgani `primary`.

/// Shu belgili `IconBadge` (ro'yxatda ekrandan pastdagisi ham).
Finder _badge(IconData icon) => find.byWidgetPredicate((w) => w is IconBadge && w.icon == icon, skipOffstage: false);

/// Matn turgan karta ichidagi eski tinch belgilar.
Finder _staticIconsIn(Finder card) => find.descendant(
  of: card,
  matching: find.byWidgetPredicate((w) => w is IconTile || w is DuoIcon, skipOffstage: false),
  skipOffstage: false,
);

Finder _cardOf(String text) =>
    find.ancestor(of: find.text(text, skipOffstage: false), matching: find.byType(AppCard, skipOffstage: false)).first;

/// Belgi jonli (harakat o'chirilmagan) va kutilgan rangda: [grey] — kulrang
/// (`onSurfaceVariant`), aks holda standart (`primary`, rang berilmaydi).
/// [motion] — jadvaldagidan boshqa harakat kutilsa (null — jadvaldagi).
void _expectLiveBadge(WidgetTester tester, IconData icon, {bool grey = false, StateMotion? motion}) {
  expect(_badge(icon), findsOneWidget);
  final badge = tester.widget<IconBadge>(_badge(icon));
  expect(badge.animate, isTrue, reason: 'the no-data icon must move');
  expect(badge.motion, motion, reason: 'the motion comes from the central table unless the meaning needs another');
  final cs = Theme.of(tester.element(_badge(icon))).colorScheme;
  expect(badge.color, grey ? cs.onSurfaceVariant : isNull);
}

Future<AppLocalizations> _l10n() => AppLocalizations.delegate.load(const Locale('uz'));

void main() {
  testWidgets('home "no work in progress": live orders badge, the CTA stays', (tester) async {
    await tester.pumpWidget(
      appHarness(
        const Scaffold(body: SingleChildScrollView(child: ActiveOrdersSection())),
        overrides: [homeActiveOrdersProvider.overrideWith((ref) async => const <HomeOrder>[])],
      ),
    );
    await tester.pumpAndSettle();
    final l = await _l10n();

    expect(find.text(l.homeWorksEmpty), findsOneWidget);
    expect(find.text(l.homeWorksEmptyCta), findsOneWidget);
    _expectLiveBadge(tester, AppIcons.ordersNav);
    expect(_staticIconsIn(_cardOf(l.homeWorksEmpty)), findsNothing);
  });

  testWidgets('support thread "no messages yet": live chat badge instead of the plain icon', (tester) async {
    await tester.pumpWidget(appHarness(const Scaffold(body: SupportNoMessages())));
    await tester.pumpAndSettle();
    final l = await _l10n();

    expect(find.text(l.supportNoMessages), findsOneWidget);
    _expectLiveBadge(tester, AppIcons.duoChatText);
    expect(find.byType(DuoIcon), findsNothing);
  });

  testWidgets('AI "no chats yet": live chat badge, no pale circle behind it', (tester) async {
    usePhoneSize(tester);
    final router = aiTestRouter(Routes.ai);
    addTearDown(router.dispose);
    await tester.pumpWidget(aiTestApp(router, FakeAiRepository(chatsError: ApiError(404))));
    await tester.pumpAndSettle();
    final l = await _l10n();

    expect(find.text(l.aiNoChats, skipOffstage: false), findsOneWidget);
    // "Yozmoqda…" nuqtalari yo'q: shu sahifadagi haqiqiy "TH AI yozmoqda"
    // belgisiga o'xshamasin — sokin suzadi.
    _expectLiveBadge(tester, AppIcons.duoChats, motion: StateMotion.float);
    expect(_staticIconsIn(_cardOf(l.aiNoChats)), findsNothing);
    final circle = find.ancestor(
      of: _badge(AppIcons.duoChats),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        skipOffstage: false,
      ),
    );
    expect(circle, findsNothing, reason: 'the rejected pale circle background is gone');
  });
}

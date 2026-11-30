import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/accepting_orders_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_service_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_selector.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/services_pending_lock.dart';

import '../../../../test_preview/fakes/seller_services_fakes.dart';
import '../../../helpers/app_harness.dart';
import 'cabinet_fake_api.dart';

// "Xizmatlarim" tabi (2026-11-21): tab ildizi, guruhlar va sabablar, har
// sababning bitta tuzatishi, holat tanlagichi, qoidalarni ilovada qabul
// qilish, o'chirish va hisob holatlari. Faqat ro'yxat va holat: qo'shish,
// tahrirlash va sozlash formalari yo'q. Material dialog yo'q — hammasi
// pastki oynalar. Tarmoq yo'q (soxta API).

final _l = lookupAppLocalizations(const Locale('uz'));

const _manage = '/lawyers/me/services/manage';
const _rules = '/marketplace/service-rules';

Future<PreviewSellerServicesApi> _pump(
  WidgetTester tester, {
  PreviewSellerServicesApi? api,
  PreviewServicesRole role = PreviewServicesRole.advocate,
}) async {
  tester.view.physicalSize = const Size(430 * 3, 2600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final fake = api ?? PreviewSellerServicesApi();
  await tester.pumpWidget(
    appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(fake, role: role)),
  );
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Kartaning ichidagi matn yoki tugma.
Finder _inCard(String service, Finder matching) => find.descendant(
  of: find.ancestor(of: find.text(service), matching: find.byType(ManagedServiceTile)),
  matching: matching,
);

/// Xizmat tafsilotlari oynasi (2026-11-24: karta bosilganda pastdan ochiladi).
Finder get _sheet => find.byType(ServiceDetailsSheet);

/// Oynaning ichidagi matn yoki tugma.
Finder _inSheet(Finder matching) => find.descendant(of: _sheet, matching: matching);

/// Ochiq tafsilotlar oynasi yopiladi (fonni bosgandek).
Future<void> _closeSheet(WidgetTester tester) async {
  if (_sheet.evaluate().isEmpty) return;
  Navigator.of(tester.element(_sheet)).pop();
  await tester.pumpAndSettle();
}

/// Karta bosiladi — pastdan tafsilotlar oynasi (2026-11-24); ochig'i avval yopiladi.
Future<void> _open(WidgetTester tester, String service) async {
  await _closeSheet(tester);
  await _tap(tester, find.descendant(of: find.byType(ManagedServiceTile), matching: find.text(service)));
  expect(_sheet, findsOneWidget);
}

/// Holat tanlagichi va uning ko'rsatgan holati — xizmat oynasida (2026-11-28: ro'yxatda ixcham qator, tanlagich
/// oynada); oyna ochiladi.
Future<ServiceStatusSelector> _selector(WidgetTester tester, String service) async {
  await _open(tester, service);
  return tester.widget<ServiceStatusSelector>(_inSheet(find.byType(ServiceStatusSelector)));
}

/// Kartadagi holat yozuvi (belgi va nomi, `svc-state-<id>`).
Finder get _stateRows =>
    find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('svc-state-'));

/// Holat bo'lagi (`svc-status-<id>-<holat>`).
Finder _segment(String id, String status) => find.byKey(ValueKey('svc-status-$id-$status'));

void _noMaterialDialogs() {
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(Dialog), findsNothing);
}

void main() {
  testWidgets('a tab root: title, Messages and the bell; hidden → visible → paused; list and status only', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.widgetWithText(AppBar, _l.sellerServicesV3Title), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(ChatsButton)), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(NotificationBell)), findsOneWidget);
    expect(find.byType(BackButton), findsNothing, reason: 'a tab root');

    // 2026-11-25: qidiruv va holat filtri; «Hammasi · 6» — kirishda tanlangan.
    expect(find.byKey(const ValueKey('svc-filter')), findsOneWidget);
    expect(find.text(_l.sellerServicesV3Count(6)), findsNothing);
    expect(find.textContaining(_l.sellerServicesV3GroupVisible), findsNothing);
    // 2026-11-28: ixcham qatorlar — holat yozuvi har kartada, tanlagich oynada.
    expect(_stateRows, findsNWidgets(6), reason: 'the status on every row');
    expect(find.byType(ServiceStatusSelector), findsNothing, reason: 'the selector is in the sheet');
    expect(find.byType(ManagedServiceTile), findsNWidgets(6));

    const meros = 'Meros hujjatlarini rasmiylashtirish';
    const rent = 'Ijara shartnomasini tekshirish va huquqiy xulosa';
    const labour = "Ishdan noqonuniy bo'shatish bo'yicha maslahat";
    const divorce = "Ajrashish bo'yicha maslahat";
    expect((await _selector(tester, labour)).value, 'inactive');
    expect((await _selector(tester, divorce)).value, 'active');
    await _closeSheet(tester);
    // Sozlamalari yakunlanmagan xizmat: qatorda neytral holat, tuzatish havolasi yo'q.
    expect(_inCard(meros, find.text(_l.sellerServicesV3SetupTitle)), findsOneWidget);
    expect(find.byKey(const ValueKey('svc-fix-svc-meros')), findsNothing, reason: 'finished on the web');
    expect(find.byTooltip(_l.sellerCabinetServiceMore), findsNothing, reason: 'no "⋮" — the actions are inside');

    // Bosilsa — pastdan oyna: belgi, nom, holat tanlagichi va sababi.
    await _open(tester, meros);
    expect(find.byKey(const ValueKey('svc-sheet-svc-meros')), findsOneWidget);
    expect(_inSheet(find.text(meros)), findsOneWidget);
    expect((await _selector(tester, meros)).value, 'active', reason: 'saved as active, hidden until the setup ends');
    expect(_inSheet(find.text(_l.sellerServicesV3SetupText)), findsOneWidget, reason: 'the neutral reason');
    expect(_inSheet(find.byType(ServiceStatusSelector)), findsOneWidget, reason: 'the status is chosen here');
    expect(_inSheet(find.byType(Switch)), findsNothing, reason: 'no per-service switch any more');
    expect(_inSheet(find.text(_l.commonEdit)), findsNothing, reason: 'no edit form');

    // Bir vaqtda bitta oyna. Qoidalar qabul qilinmagan: "Faol" yopiq, sababi va tuzatish.
    await _open(tester, rent);
    expect(_inCard(meros, find.text(_l.sellerServicesV3SetupTitle)), findsOneWidget, reason: 'the state on the row');
    expect((await _selector(tester, rent)).value, 'paused');
    expect((await _selector(tester, rent)).locked, {'active'});
    expect(_inSheet(find.text(_l.sellerServicesV3LockRules)), findsOneWidget);
    expect(_inCard(rent, find.text(_l.sellerServicesV3RulesFix)), findsOneWidget);
    // Nofaol xizmat, darvoza yopiq: "Faol" yopiq, tuzatish — qoidalar ("Faollashtirish" tugmasi yo'q).
    await _open(tester, labour);
    expect((await _selector(tester, labour)).value, 'inactive');
    expect((await _selector(tester, labour)).locked, {'active'});
    expect(_inSheet(find.text(_l.sellerServicesV3LockRules)), findsOneWidget);
    expect(_inCard(labour, find.text(_l.sellerServicesV3Activate)), findsNothing, reason: 'the selector turns it on');

    await _open(tester, divorce);
    expect((await _selector(tester, divorce)).locked, isEmpty);
    expect(_inSheet(find.text(_l.sellerServicesV3StatusActiveHint)), findsOneWidget);
    await _open(tester, "Qarzni undirish bo'yicha da'vo tayyorlash");
    expect((await _selector(tester, "Qarzni undirish bo'yicha da'vo tayyorlash")).value, 'paused');

    // Taqiqlangan atamalar yo'q; qo'shish tugmasi yo'q.
    for (final t in ["Marketplace'da ko'rinadi", "targ'ib", "Targ'ibda"]) {
      expect(find.textContaining(t), findsNothing, reason: t);
    }
    await _closeSheet(tester);
    expect(find.text(_l.sellerCabinetServicesAdd), findsNothing);
  });

  testWidgets('"Active" on the card turns an inactive service on through the configuration; '
      'no sheet needed, the list regroups', (tester) async {
    const labour = "Ishdan noqonuniy bo'shatish bo'yicha maslahat";
    final api = await _pump(tester, api: PreviewSellerServicesApi(gateClosed: false));
    expect((await _selector(tester, labour)).locked, isEmpty, reason: 'the gate is open, the setup is done');
    await _tap(tester, _segment('svc-labour', 'active'));

    expect(_sheet, findsOneWidget, reason: 'the sheet stays open after the status change');
    final patches = api.calls.where((c) => c.method == 'PATCH').map((c) => c.path).toList();
    expect(patches, ['/marketplace/me/services/svc-labour/configuration', '/lawyers/me/services/svc-labour/status']);
    expect(find.text(_l.sellerCabinetStatusSavedActive), findsOneWidget);
    expect((await _selector(tester, labour)).value, 'active');

    // Oyna ochilib-yopilsa ham faol qoladi.
    await _open(tester, labour);
    await _closeSheet(tester);
    expect((await _selector(tester, labour)).value, 'active', reason: 'regrouped, still active');
  });

  testWidgets('rules: read and accepted in the app; the list is read again; no automatic activation', (tester) async {
    final api = await _pump(tester);
    final reads = api.to(_manage).length;
    // Tuzatish kartaning o'zida (oyna ochilmaydi).
    await _tap(
      tester,
      _inCard('Ijara shartnomasini tekshirish va huquqiy xulosa', find.text(_l.sellerServicesV3RulesFix)),
    );

    expect(find.text(_l.sellerServicesV3RulesSheetTitle), findsOneWidget);
    expect(api.to(_rules).where((c) => c.query?['service_id'] != null).single.query, {'service_id': 'svc-rent'});
    expect(api.to(_rules).where((c) => c.query?['service_id'] == null), isNotEmpty, reason: 'the gate list');
    expect(find.text(_l.sellerServicesV3RulesPending(2)), findsOneWidget);
    expect(find.text('Mijoz qoidasi'), findsNothing, reason: 'a client rule');
    expect(find.text('• Telefon raqam, havola va manzil yuborilmaydi.'), findsOneWidget, reason: 'HTML list as text');
    _noMaterialDialogs();

    for (var i = 0; i < 2; i++) {
      await _tap(tester, find.widgetWithText(FilledButton, _l.sellerServicesV3RuleAccept).first);
    }
    expect(api.to('$_rules/rule-1/accept'), hasLength(1));
    expect(api.to('$_rules/rule-2/accept'), hasLength(1));
    expect(find.text(_l.sellerServicesV3RulesDone), findsOneWidget);

    await _tap(tester, find.widgetWithText(FilledButton, _l.sellerServicesV3RulesReady));
    expect(find.text(_l.sellerServicesV3RulesSheetTitle), findsNothing);
    expect(api.to(_manage).length, reads + 1, reason: 'the backend restores what was active');
    expect(api.calls.where((c) => c.path.endsWith('/status')), isEmpty, reason: 'a paused service is not turned on');
    expect(find.text(_l.sellerServicesV3RulesDone), findsOneWidget, reason: 'the snack');
    expect((await _selector(tester, 'Ijara shartnomasini tekshirish va huquqiy xulosa')).value, 'active');
    // Oyna ochilib-yopilgach ham faol (guruh sarlavhalari 2026-11-24 dan yo'q).
    await _open(tester, 'Ijara shartnomasini tekshirish va huquqiy xulosa');
    await _closeSheet(tester);
    expect((await _selector(tester, 'Ijara shartnomasini tekshirish va huquqiy xulosa')).value, 'active');
  });

  testWidgets('turning a paused service on while rules are pending opens the rules first', (tester) async {
    final api = PreviewSellerServicesApi();
    await _pump(tester, api: api);
    const debt = "Qarzni undirish bo'yicha da'vo tayyorlash";
    expect((await _selector(tester, debt)).locked, {'active'}, reason: 'the gate is closed');
    expect(_inSheet(find.text(_l.sellerServicesV3LockRules)), findsOneWidget);
    // Yopiq "Faol" bosilsa — qoidalar oynasi (to'sqinlik qilayotganlari birinchi).
    await _tap(tester, _segment('svc-debt', 'active'));

    expect(find.text(_l.sellerServicesV3RulesSheetTitle), findsOneWidget);
    // Umumiy (to'sqinlik qilayotgan) qoida — birinchi.
    final titles = [
      'Mijoz bilan muloqot qoidalari',
      "Ijara shartnomalari bo'yicha xulosa talablari",
    ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
    expect(titles[0], lessThan(titles[1]));
    expect(api.calls.where((c) => c.path.endsWith('/status')), isEmpty);

    await _tap(tester, find.widgetWithText(OutlinedButton, _l.sellerServicesV3Close));
    expect(find.text(_l.sellerServicesV3ErrRules), findsOneWidget);
    expect((await _selector(tester, debt)).value, 'paused', reason: 'nothing changed');
  });

  testWidgets('the opened card: the rules and a red delete asked in a sheet; no edit', (tester) async {
    final api = await _pump(tester);
    const rent = 'Ijara shartnomasini tekshirish va huquqiy xulosa';
    await _open(tester, rent);
    expect(_inSheet(find.text(_l.commonEdit)), findsNothing);
    expect(_inCard(rent, find.text(_l.sellerServicesV3RulesFix)), findsOneWidget);

    await _tap(tester, _inSheet(find.widgetWithText(OutlinedButton, _l.commonDelete)));
    expect(_sheet, findsNothing, reason: 'the details sheet closes first');
    expect(find.text(_l.sellerCabinetRemoveTitle), findsOneWidget);
    _noMaterialDialogs();
    await _tap(tester, find.widgetWithText(FilledButton, _l.commonDelete));
    expect(api.calls.where((c) => c.method == 'DELETE').single.path, '/lawyers/me/services/svc-rent');
    expect(find.byType(ManagedServiceTile), findsNWidgets(5));
  });

  // ── Buyurtma qabul qilish (2026-11-23, BACKEND_FIXES_LIVE): butun hisob uchun ──

  group('taking orders (GET / PUT /lawyers/me/accepting-orders)', () {
    const path = '/lawyers/me/accepting-orders';
    Finder card() =>
        find.ancestor(of: find.text(_l.sellerServicesV3AcceptAllTitle), matching: find.byType(AcceptingOrdersCard));
    Switch toggle(WidgetTester tester) =>
        tester.widget<Switch>(find.descendant(of: card(), matching: find.byType(Switch)));

    testWidgets('read on open; the switch pauses (optimistic), the snack; then on again', (tester) async {
      final api = await _pump(tester);
      expect(api.to(path).single.method, 'GET');
      expect(toggle(tester).value, isTrue);
      expect(find.text(_l.sellerServicesV3AcceptAllOn), findsOneWidget);

      await _tap(tester, find.descendant(of: card(), matching: find.byType(Switch)));
      expect(api.to(path).last.method, 'PUT');
      expect(api.to(path).last.body, {'enabled': false});
      expect(toggle(tester).value, isFalse);
      expect(find.text(_l.sellerServicesV3AcceptAllOff), findsOneWidget);
      expect(find.text(_l.sellerServicesV3AcceptAllSavedOff), findsOneWidget);

      // Butun karta bosiladi (≥ 48 pt) — yana yoqiladi.
      await _tap(tester, find.text(_l.sellerServicesV3AcceptAllTitle));
      expect(api.to(path).last.body, {'enabled': true});
      expect(toggle(tester).value, isTrue);
    });

    testWidgets('a refused PUT rolls the switch back and says why', (tester) async {
      final api = await _pump(tester, api: PreviewSellerServicesApi(acceptingFails: true));
      // Darhol almashish (optimistik) — kontroller testida; bu yerda yakuniy holat.
      await tester.tap(find.descendant(of: card(), matching: find.byType(Switch)));
      await tester.pumpAndSettle();
      expect(toggle(tester).value, isTrue, reason: 'rolled back');
      expect(find.text(_l.sellerServicesV3AcceptAllSavedOff), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget, reason: 'the error is said');
      expect(api.to(path).where((c) => c.method == 'PUT'), hasLength(1));
    });

    testWidgets('no route on the server: no card, the list works', (tester) async {
      final api = CabinetFakeApi((c) {
        if (c.path == path) throw ApiError(404);
        if (c.method == 'GET' && c.path == _manage) {
          return {
            'profile': {'is_verified': true, 'verification_status': 'approved'},
            'items': [
              {'id': 's1', 'title': 'Xizmat', 'status': 'active', 'effective_price': 1},
            ],
          };
        }
        return null;
      });
      await tester.pumpWidget(appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(api)));
      await tester.pumpAndSettle();
      // Karta ro'yxat boshida (2026-11-27) — yo'l bo'lmasa nol o'lchamda turadi.
      expect(find.byType(AcceptingOrdersCard, skipOffstage: false), findsOneWidget);
      expect(find.text(_l.sellerServicesV3AcceptAllTitle), findsNothing);
      expect(find.byType(ManagedServiceTile), findsOneWidget);
    });
  });

  testWidgets('catalog off: the reason, no fix and no edit', (tester) async {
    final api = CabinetFakeApi((c) {
      if (c.method == 'GET' && c.path == _manage) {
        return {
          'profile': {'is_verified': true, 'verification_status': 'approved'},
          'items': [
            {'id': 's1', 'title': 'Eski xizmat', 'is_active': false, 'status': 'active'},
          ],
        };
      }
      return null;
    });
    await tester.pumpWidget(appHarness(const ServicesScreen(), overrides: sellerServicesPreviewOverrides(api)));
    await tester.pumpAndSettle();

    // 2026-11-28: qatorda — qisqa holat, sababi to'liq — oynada; tuzatish havolasi yo'q.
    expect(find.text(_l.sellerServicesV3CatalogOffTitle), findsOneWidget, reason: 'the state on the row');
    expect(find.byKey(const ValueKey('svc-fix-s1')), findsNothing, reason: 'no fix');
    await tester.tap(find.text('Eski xizmat'));
    await tester.pumpAndSettle();
    expect(_inSheet(find.text(_l.sellerServicesV3CatalogOffText)), findsOneWidget, reason: 'the reason in the sheet');
    expect(_inSheet(find.byType(FilledButton)), findsNothing, reason: 'no fix and no edit in the sheet');
    expect(find.text(_l.commonEdit), findsNothing);
  });

  testWidgets('an unverified profile: one note with "Get verified"', (tester) async {
    await _pump(tester, api: PreviewSellerServicesApi(kind: PreviewServicesCase.unverified));
    expect(find.text(_l.sellerServicesV3VerifyTitle), findsOneWidget);
    expect(find.text(_l.sellerServicesV3VerifyAction), findsOneWidget);
    // Faqat profil tasdiqlanmagani sababli yashirin xizmat — kartada sabab takrorlanmaydi (tepada bitta eslatma).
    expect(find.text(_l.sellerServicesV3UnverifiedTitle), findsNothing, reason: 'the note at the top is enough');
    // Qatorda saqlangan holat ("Pauzada", "Faol") — tanlagich oynada.
    expect(_stateRows, findsWidgets, reason: 'every row shows its saved status');
    expect(find.text(_l.sellerServicesV3GroupHidden), findsNothing, reason: 'not repeated on the rows');
  });

  testWidgets('no services: the empty state, no "Add"', (tester) async {
    await _pump(tester, api: PreviewSellerServicesApi(kind: PreviewServicesCase.empty));
    expect(find.text(_l.sellerServicesV3EmptyTitle), findsOneWidget);
    expect(find.text(_l.sellerServicesV3EmptyText), findsOneWidget);
    expect(find.text(_l.sellerCabinetServicesAdd), findsNothing);
  });

  testWidgets('a pending advocate: the lock and "Get verified"; nothing is requested', (tester) async {
    final api = await _pump(tester, role: PreviewServicesRole.limitedAdvocate);
    expect(find.byType(ServicesPendingLock), findsOneWidget);
    expect(find.text(_l.sellerServicesV3LockTitle), findsOneWidget);
    expect(find.widgetWithText(FilledButton, _l.sellerCabinetServicesPendingAction), findsOneWidget);
    expect(api.calls, isEmpty);
  });

  testWidgets('a pending yurist: the same lock; nothing is requested', (tester) async {
    final api = await _pump(tester, role: PreviewServicesRole.limitedYurist);
    expect(find.byType(ServicesPendingLock), findsOneWidget);
    expect(api.calls, isEmpty);
  });

  testWidgets('a verified seller whose list answers "account pending" gets the fallback', (tester) async {
    final api = CabinetFakeApi((c) {
      if (c.path == _manage) {
        throw ApiError(
          403,
          data: {
            'detail': {'account_status': 'pending'},
          },
        );
      }
      return const <String, dynamic>{};
    });
    await tester.pumpWidget(
      appHarness(
        const ServicesScreen(),
        overrides: sellerServicesPreviewOverrides(api, role: PreviewServicesRole.yurist),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ServicesPendingLock), findsOneWidget);
  });

  testWidgets('filter by status and search: «Hammasi» first; counts; only matching cards', (tester) async {
    await _pump(tester);
    expect(find.byType(ManagedServiceTile), findsNWidgets(6));
    await tester.tap(
      find.descendant(of: find.byKey(const ValueKey('svc-filter')), matching: find.text(_l.sellerCabinetServicePaused)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ManagedServiceTile), findsNWidgets(2));
    final all = find.descendant(of: find.byKey(const ValueKey('svc-filter')), matching: find.text(_l.commonAll));
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('svc-search')), 'meros');
    await tester.pumpAndSettle();
    expect(find.byType(ManagedServiceTile), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('svc-search')), 'yoq-narsa');
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerServicesV3SearchEmpty), findsOneWidget);
  });
}

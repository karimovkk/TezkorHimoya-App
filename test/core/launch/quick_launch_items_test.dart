import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

SessionState _session(
  String role, {
  List<String> hidden = const [],
  bool limited = false,
  bool secureChat = true,
  PolicyStatus policy = PolicyStatus.ready,
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'me', 'role': role, 'account_status': limited ? 'pending' : 'active'}),
  policy: RolePolicyState(policy, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: role == 'client'
      ? null
      : SellerAccess.fromJson({
          'limited_access': limited,
          'available_actions': {'accept_orders': true, 'secure_chat': secureChat},
        }),
);

void main() {
  final uz = lookupAppLocalizations(AppLanguage.uz.locale);
  List<LaunchKey>? keys(SessionState s) => quickLaunchItems(s, uz)?.map((i) => i.key).toList();

  test('client: AI, emergency help, orders, messages — in this order', () {
    expect(keys(_session('client')), [LaunchKey.ai, LaunchKey.sos, LaunchKey.orders, LaunchKey.chats]);
  });

  test('verified seller (2026-11-21): orders, my services, messages, profile — the tab bar names', () {
    const all = [LaunchKey.orders, LaunchKey.services, LaunchKey.chats, LaunchKey.profile];
    expect(keys(_session('yurist')), all);
    expect(keys(_session('advokat')), all);
    expect(keys(_session('advokat_tashkiloti')), all);
    // Xabarlar yopiq — band yo'q (router ham ochmaydi).
    expect(keys(_session('advokat', secureChat: false)), [LaunchKey.orders, LaunchKey.services, LaunchKey.profile]);
    // Rol siyosati hech bir bandga ta'sir qilmaydi (rolga bog'liq bo'lim menyuda yo'q).
    expect(keys(_session('advokat', hidden: const [PageIds.lawyerWorks, PageIds.opportunities])), all);
    expect(keys(_session('advokat', policy: PolicyStatus.unavailable)), all);
    // Rol siyosati yuklanguncha menyuga tegilmaydi (avvalgi qoida); mijozda siyosat kerak emas.
    expect(keys(_session('advokat', policy: PolicyStatus.loading)), isNull);
    expect(keys(_session('yurist', limited: true, policy: PolicyStatus.loading)), isNull);
    expect(keys(_session('client', policy: PolicyStatus.loading)), [
      LaunchKey.ai,
      LaunchKey.sos,
      LaunchKey.orders,
      LaunchKey.chats,
    ]);
  });

  test('limited (not yet verified) seller: onboarding and profile', () {
    expect(keys(_session('advokat', limited: true)), [LaunchKey.onboarding, LaunchKey.profile]);
    expect(keys(_session('yurist', limited: true)), [LaunchKey.onboarding, LaunchKey.profile]);
  });

  test('unknown session: leave the menu alone; signed out or staff: empty menu', () {
    expect(quickLaunchItems(const SessionState(), uz), isNull);
    expect(quickLaunchItems(const SessionState(status: AuthStatus.signedOut), uz), isEmpty);
    expect(quickLaunchItems(_session('admin'), uz), isEmpty);
    expect(quickLaunchItems(_session('call_center'), uz), isEmpty);
  });

  test('item type and icon are qa_<key>, and the type opens that key', () {
    for (final item in quickLaunchItems(_session('client'), uz)! + quickLaunchItems(_session('advokat'), uz)!) {
      expect(item.type, 'qa_${item.key.name}');
      expect(item.icon, item.type);
      expect(LaunchRequest.fromQuickAction(item.type)!.key, item.key);
    }
  });

  test('titles follow the app language (all five)', () {
    final expected = {
      AppLanguage.uz: ["AI'ga savol", 'Shoshilinch yordam', 'Buyurtmalarim', 'Xabarlar'],
      AppLanguage.uzLatn: ["AI'ga savol", 'Şoşilinç yordam', 'Buyurtmalarim', 'Xabarlar'],
      AppLanguage.uzCyrl: ["AI'га савол", 'Шошилинч ёрдам', 'Буюртмаларим', 'Хабарлар'],
      AppLanguage.ru: ['Спросить AI', 'Срочная помощь', 'Мои заказы', 'Сообщения'],
      AppLanguage.en: ['Ask AI', 'Emergency help', 'My orders', 'Messages'],
    };
    for (final e in expected.entries) {
      final l = lookupAppLocalizations(e.key.locale);
      final items = quickLaunchItems(_session('client'), l)!;
      expect(items.map((i) => i.title).toList(), e.value, reason: e.key.code);
      expect(items[0].subtitle, l.launchQuickAiSub);
      expect(items[1].subtitle, l.launchQuickSosSub);
      expect(items[2].subtitle, isNull);
    }
    // Advokatda — pastki menyu va sarlavhadagi nomlar (2026-11-21): "Buyurtmalar"
    // (mijozdagi "Buyurtmalarim" emas), "Xizmatlarim", "Xabarlar", "Profil".
    final sellerTitles = {
      AppLanguage.uz: ['Buyurtmalar', 'Xizmatlarim', 'Xabarlar', 'Profil'],
      AppLanguage.uzLatn: ['Buyurtmalar', 'Xizmatlarim', 'Xabarlar', 'Profil'],
      AppLanguage.uzCyrl: ['Буюртмалар', 'Хизматларим', 'Хабарлар', 'Профиль'],
      AppLanguage.ru: ['Заказы', 'Мои услуги', 'Сообщения', 'Профиль'],
      AppLanguage.en: ['Orders', 'My services', 'Messages', 'Profile'],
    };
    for (final e in sellerTitles.entries) {
      final l = lookupAppLocalizations(e.key.locale);
      final items = quickLaunchItems(_session('yurist'), l)!;
      expect(items.map((i) => i.title).toList(), e.value, reason: e.key.code);
      // Pastki menyu yorliqlari bilan bir xil.
      expect(items.map((i) => i.title).toList(), [
        l.shellRequests,
        l.sellerV3KitTabServices,
        l.launchQuickChats,
        l.shellProfile,
      ]);
      final limited = quickLaunchItems(_session('advokat', limited: true), l)!;
      expect(limited.map((i) => i.title).toList(), [l.launchQuickOnboarding, l.launchQuickProfile], reason: e.key.code);
    }
  });

  test('items compare by value (an identical menu is not resent)', () {
    expect(quickLaunchItems(_session('client'), uz), quickLaunchItems(_session('client'), uz));
    expect(
      quickLaunchItems(_session('client'), uz),
      isNot(quickLaunchItems(_session('client'), lookupAppLocalizations(AppLanguage.ru.locale))),
    );
  });
}

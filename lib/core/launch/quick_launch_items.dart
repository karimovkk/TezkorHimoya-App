import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_target.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Ilova belgisini bosib turganda chiqadigan tezkor menyu bandi.
///
/// [type] va [icon] — `qa_<kalit>`: tur bosilganda qaytib keladi
/// (`LaunchRequest.fromQuickAction`), belgi — native rasm nomi (iOS
/// `Assets.xcassets/qa_*`, Android `res/drawable*/qa_*`).
@immutable
class QuickLaunchItem {
  const QuickLaunchItem({required this.key, required this.title, this.subtitle});

  final LaunchKey key;
  final String title;
  final String? subtitle;

  String get type => 'qa_${key.name}';
  String get icon => 'qa_${key.name}';

  @override
  bool operator ==(Object other) =>
      other is QuickLaunchItem && other.key == key && other.title == title && other.subtitle == subtitle;

  @override
  int get hashCode => Object.hash(key, title, subtitle);

  @override
  String toString() => 'QuickLaunchItem($type)';
}

/// Menyuda ko'pi bilan nechta band (iOS 4 tadan ortig'ini ko'rsatmaydi,
/// Android launcher'lari ham ~4 ta).
const maxQuickLaunchItems = 4;

/// Hisobga mos tezkor menyu (belgiga eng yaqini birinchi), ilova tilida:
///
/// - mijoz: AI'ga savol, Shoshilinch yordam, Buyurtmalarim, Xabarlar;
/// - advokat/yurist (2026-11-21, v3 — pastki menyu va sarlavhadagi nomlar
///   bilan bir xil): Buyurtmalar, Xizmatlarim, Xabarlar (chat ochiq bo'lsa),
///   Profil;
/// - tasdiqlanmagan advokat/yurist: Tasdiqdan o'tish, Profil.
///
/// Faqat hisob ocha oladigan sahifalar — yon menyudagi qoida bilan bir xil
/// ([appRedirect]). null — sessiya yoki advokatning rol siyosati hali
/// noma'lum (ishga tushish payti: menyuga tegilmaydi — aks holda har
/// ishga tushishda "Mening ishlarim" olib tashlanib, qayta qo'shilardi);
/// bo'sh — kirilmagan yoki xodim (menyu tozalanadi).
List<QuickLaunchItem>? quickLaunchItems(SessionState s, AppLocalizations l) {
  if (s.status == AuthStatus.unknown) return null;
  final user = s.user;
  if (!s.isSignedIn || user == null || user.appRole == AppRole.staff) return const [];
  if (user.isSeller && s.policy.status == PolicyStatus.loading) return null;
  final seller = user.isSeller;
  final candidates = switch ((seller, s.sellerLimited)) {
    (true, true) => const [LaunchKey.onboarding, LaunchKey.profile],
    (true, false) => const [LaunchKey.orders, LaunchKey.services, LaunchKey.chats, LaunchKey.profile],
    _ => const [LaunchKey.ai, LaunchKey.sos, LaunchKey.orders, LaunchKey.chats],
  };
  bool allowed(LaunchKey key) {
    final location = launchRouteFor(key, user);
    return location != null && appRedirect(session: s, consentRequired: false, path: Uri.parse(location).path) == null;
  }

  return [for (final key in candidates.where(allowed)) ?_item(key, l, seller: seller)]
      .take(maxQuickLaunchItems)
      .toList();
}

QuickLaunchItem? _item(LaunchKey key, AppLocalizations l, {required bool seller}) => switch (key) {
  LaunchKey.ai => QuickLaunchItem(key: key, title: l.launchQuickAi, subtitle: l.launchQuickAiSub),
  LaunchKey.sos => QuickLaunchItem(key: key, title: l.launchQuickSos, subtitle: l.launchQuickSosSub),
  // Advokatda — pastki menyudagi "Buyurtmalar" (mijozda — "Buyurtmalarim").
  LaunchKey.orders => QuickLaunchItem(key: key, title: seller ? l.launchQuickRequests : l.launchQuickOrders),
  LaunchKey.chats => QuickLaunchItem(key: key, title: l.launchQuickChats),
  // Advokat — pastki menyudagi "Xizmatlarim".
  LaunchKey.services => QuickLaunchItem(key: key, title: l.sellerV3KitTabServices),
  // 2026-11-20 dan menyuda `orders`; telefonda qolgan eski `qa_requests` bosilsa
  // ham Buyurtmalar ochiladi (`launchRouteFor`). `qa_cases` (2026-11-21 gacha
  // menyuda edi) ham ishlayveradi — "Mening ishlarim".
  LaunchKey.requests => QuickLaunchItem(key: key, title: l.launchQuickRequests),
  LaunchKey.cases => QuickLaunchItem(key: key, title: l.launchQuickCases),
  LaunchKey.profile => QuickLaunchItem(key: key, title: l.launchQuickProfile),
  LaunchKey.onboarding => QuickLaunchItem(key: key, title: l.launchQuickOnboarding),
  // Menyuda bo'lmaydi (faqat vidjet va Siri manzillari).
  LaunchKey.home || LaunchKey.urgent => null,
};

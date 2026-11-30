import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';

/// Sarlavha uchun "Xabarlar" tugmasi (2026-11-18, foydalanuvchi qarori: mijozda
/// "Xabarlar" pastki menyudan sarlavhaga chiqarildi — AI sahifasidan boshqa
/// hamma asosiy sahifada; 2026-11-21 — advokat/yuristda ham: bosh sahifa,
/// Buyurtmalar, Xizmatlarim va Profil ildizlarida). O'qilmagan chatlar soni
/// bilan; bosilsa chatlar ro'yxati ochiladi (`push`, menyu ustida) — mijozda
/// `/c/chats`, advokatda `/s/chats`.
///
/// Advokatning xabarlari yopiq bo'lsa (tasdiqlanmagan hisob yoki
/// `secure_chat` yopiq — router ham ochmaydi) — ro'yxat o'rniga pastdan
/// qulfli oyna va yo'l ([showSellerLockSheet]): yopiq sahifani `push`
/// qilish router'ni buzardi.
///
/// Son chat bo'limi ochilmasa ham to'g'ri: chat xonalari ombori ilova bo'yi
/// tirik turadi va `/ws/users/me` hodisalari bilan yangilanadi
/// (`badgesProvider.chats`). Son yorlig'i katta tizim matnida ×1,3 dan oshmaydi —
/// belgini to'sib qo'ymaydi va ekran chetidan chiqmaydi.
class ChatsButton extends ConsumerWidget {
  const ChatsButton({super.key, this.filled = false, this.color, this.size});

  /// To'ldirilgan belgi (bosh sahifa sarlavhasi — `NotificationBell` bilan bir xil).
  final bool filled;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(badgesProvider.select((b) => b.chats));
    final (seller, lock) = ref.watch(sessionProvider.select((s) => (s.isSeller, sellerChatsLock(s))));
    return IconButton(
      tooltip: AppLocalizations.of(context).chatTitle,
      onPressed: () {
        if (lock != null) {
          showSellerLockSheet(context, place: SellerLockedPlace.chats, lock: lock);
          return;
        }
        context.push(seller ? Routes.sellerChats : Routes.clientChats);
      },
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(
          count > 99 ? '99+' : '$count',
          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        ),
        child: Icon(filled ? AppIcons.chatsActive : AppIcons.chats, color: color, size: size),
      ),
    );
  }
}

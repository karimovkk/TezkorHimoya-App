import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_case_header.dart';

// Advokat ish sahifalari (2026-11-21, v3 "A": Tezkor so'rovlar, Hujjat
// so'rovlari, Mening ishlarim) uchun umumiy bo'laklar — mijozning tasdiqlangan
// Buyurtmalar naqshi: kapsula filtr va ish kartalari ro'yxati, sahifada ish
// kartasi, bitta asosiy amal va ochiladigan kapsulalar.

/// Holat va sana orasidagi ajratuvchi: nuqta oldingi so'zga bo'linmas bo'shliq
/// bilan yopishadi (qator nuqta bilan boshlanmaydi).
const workSep = '\u00A0· ';

/// Ish kartasi yozuvlari: chapda "ISH", o'ngda "Mijoz" (advokat tomoni).
CaseLabels workCaseLabels(AppLocalizations l) => CaseLabels(
  caseLabel: l.ordersCase,
  specialist: l.sellerWorkFactClient,
  assigning: l.sellerWorkUrgentClientHidden,
  copy: l.commonCopy,
);

/// Ish kartasi boshi — advokat kartalarining yagona tuzilmasi
/// ([SellerCaseHeader], 2026-11-27): kichik kulrang "ISH #…", [title] (ish
/// yoki xizmat nomi) va mijoz. Hech biri bo'lmasa — bo'sh.
/// [copy] — raqam bosilsa nusxalanadi (sahifada; bosiladigan joy ≥ 48 pt).
Widget workCaseHeader(
  BuildContext context, {
  required String number,
  required String client,
  bool copy = false,
  Widget? title,
}) {
  if (number.isEmpty && client.isEmpty && title == null) return const SizedBox.shrink();
  return SellerCaseHeader(
    workId: number,
    client: client,
    titleWidget: title,
    onCopy: copy && number.isNotEmpty ? () => copyWorkNumber(context, number) : null,
  );
}

/// Qolgan vaqt (qisqa): "2 kun", "5 soat", "40 daqiqa".
String workLeft(AppLocalizations l, Duration left) {
  if (left.inDays >= 1) return l.ordersDueDays(left.inDays);
  if (left.inHours >= 1) return l.ordersDueHours(left.inHours);
  return l.ordersDueMinutes(left.inMinutes < 1 ? 1 : left.inMinutes);
}

/// Raqamni nusxalaydi va "Nusxa olindi" deydi.
Future<void> copyWorkNumber(BuildContext context, String number) async {
  final l = AppLocalizations.of(context);
  await Clipboard.setData(ClipboardData(text: number));
  if (context.mounted) showSnack(context, l.commonCopied);
}

/// Xabarlar hisobga ochiqmi. Yopiq bo'lsa (tasdiqlanmagan yoki `secure_chat`
/// yopiq) ish sahifalari va kartalarida chat tugmalari chizilmaydi —
/// buyurtmalar bilan bitta qoida; sababi sarlavhadagi "Xabarlar" tugmasining
/// qulfli oynasida.
bool workChatsOpen(WidgetRef ref) => ref.watch(sessionProvider.select((s) => sellerChatsLock(s) == null));

/// Mijoz bilan chat. Xabarlar hisob uchun yopiq bo'lsa (tasdiqlanmagan yoki
/// `secure_chat` yopiq) — sarlavhadagi "Xabarlar" tugmasidagidek qulfli oyna
/// (sababi va "Tasdiqdan o'tish" / "Yordamga yozish"), aks holda chat xonasi.
/// Odatda tugmaning o'zi chizilmaydi ([workChatsOpen]) — bu himoya qatlami.
void openWorkChat(BuildContext context, String roomId) {
  final session = ProviderScope.containerOf(context, listen: false).read(sessionProvider);
  final lock = sellerChatsLock(session);
  if (lock != null) {
    unawaited(showSellerLockSheet(context, place: SellerLockedPlace.chats, lock: lock));
    return;
  }
  openRoute(context, Routes.sellerChat(roomId));
}

/// Sahifa boshi: nom (2 qatorgacha, kerak bo'lsa kichrayadi, "…" yo'q) va
/// ostida sana qatori.
class CasePageTitle extends StatelessWidget {
  const CasePageTitle({super.key, required this.title, this.subtitle = ''});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          // Chiziqchali uzun so'z ("Экспресс-видеоконсультация") chiziqchadan bo'linadi.
          child: HyphenWrapText(
            title,
            style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700, height: 1.25),
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}

/// Kapsula ichidagi ma'lumot qatori — buyurtma sahifasidagi qator tilida
/// (`SellerFactRow`): nom va qiymat bir qatorga sig'sa — yonma-yon (nom
/// chapda kulrang, qiymat o'ngda qalin); sig'masa (uzun qiymat, tor ekran,
/// katta matn) yoki qiymat o'rnida vidjet bo'lsa ([child]: fayl, telefon) —
/// nom ustida, qiymat ostida (uzun so'z bo'linmaydi — shrift biroz
/// kichrayadi). Qiymat bo'sh bo'lsa (va [child] yo'q) — qator yo'q.
/// [danger] — qiymat qizil (masalan, "Muddat o'tdi").
class CaseFact extends StatelessWidget {
  const CaseFact({super.key, required this.label, this.value = '', this.child, this.danger = false});

  final String label;
  final String value;
  final Widget? child;
  final bool danger;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty && child == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant);
    final strong = theme.textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
      color: danger ? cs.error : cs.onSurface,
      height: 1.3,
    );
    Widget stacked() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitText(label, style: muted),
        const SizedBox(height: 4),
        // Uzun so'z (katta matn, tor ekran) sig'magudek bo'lsa — shrift biroz kichrayadi.
        child ?? FitText(value, minScale: 0.6, style: strong),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: MergeSemantics(
        child: child != null || value.contains('\n')
            ? stacked()
            : LayoutBuilder(
                builder: (context, c) {
                  final scaler = MediaQuery.textScalerOf(context);
                  final direction = Directionality.of(context);
                  double width(String s, TextStyle st) {
                    final p = TextPainter(
                      text: TextSpan(text: s, style: st),
                      textDirection: direction,
                      textScaler: scaler,
                      maxLines: 1,
                    )..layout();
                    final w = p.width;
                    p.dispose();
                    return w;
                  }

                  if (width(label, muted) + _gap + width(value, strong) > c.maxWidth) return stacked();
                  return Row(
                    children: [
                      Expanded(child: Text(label, style: muted)),
                      const SizedBox(width: _gap),
                      Text(value, textAlign: TextAlign.end, style: strong),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

/// Kichik izoh qatori: chapda belgi (qulf, ma'lumot), o'ngda kulrang matn.
class CaseNote extends StatelessWidget {
  const CaseNote({super.key, required this.text, this.icon = AppIcons.info});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: FitText(text, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
        ),
      ],
    );
  }
}

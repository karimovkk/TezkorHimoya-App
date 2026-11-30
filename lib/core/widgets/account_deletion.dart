import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// «Hisobni o'chirish» (2026-11-27, egasi: "hisob o'chirishni qaytarsin";
/// App Store 5.1.1(v) — ilova ichidan hisobni o'chirish yo'li bo'lishi shart).
///
/// Backendda o'chirish endpointi yo'q (`POST /users/me/deletion-request` —
/// 404; web ham faqat sahifa beradi). Shuning uchun ilova hech narsani o'zi
/// o'chirmaydi va "o'chirildi" demaydi: avval pastki oyna nima o'chishi, nima
/// saqlanishi, tugallanmagan buyurtma va qaytarib bo'lmasligini aytadi, qizil
/// tugma bosilgandagina web sahifasi ([deletionUrl]) ochiladi — so'rov o'sha
/// yerda yuboriladi. Sessiya va ma'lumotlar telefonda qoladi (hisob so'rov
/// bajarilguncha ishlaydi).
///
/// Natija: true — sahifa ochildi.
Future<bool> showAccountDeletionSheet(BuildContext context, {Future<bool> Function(String url)? open}) async {
  final lang = Localizations.localeOf(context).languageCode;
  final go = await showActionSheet<bool>(context, builder: (sheet) => const AccountDeletionSheet());
  if (go != true || !context.mounted) return false;
  final ok = await (open ?? Links.openHttps)(deletionUrl(lang));
  if (!ok && context.mounted) showSnack(context, AppLocalizations.of(context).commonLinkFailed);
  return ok;
}

/// Web'dagi "hisobni o'chirish" sahifasi (`law/app/[locale]/legal/account-deletion`).
/// Web faqat uz/ru/en tillarini biladi.
String deletionUrl(String lang) {
  final code = switch (lang) {
    'ru' || 'en' => lang,
    _ => 'uz',
  };
  return '${Env.webBase}/$code/legal/account-deletion';
}

/// Oyna tarkibi: qizil ogohlantirish, sarlavha, bitta gap, to'rt band, qizil
/// "So'rov yuborishga o'tish" va "Orqaga".
class AccountDeletionSheet extends StatelessWidget {
  const AccountDeletionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      key: const ValueKey('account-deletion-sheet'),
      icon: AppIcons.duoWarning,
      danger: true,
      title: l.profileDeleteSheetTitle,
      lead: l.profileDeleteSheetLead,
      confirmLabel: l.profileDeleteContinue,
      onConfirm: () => Navigator.of(context).pop(true),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(false),
      children: [
        _Point(icon: AppIcons.delete, text: l.profileDeleteRemoved),
        _Point(icon: AppIcons.document, text: l.profileDeleteKept),
        _Point(icon: AppIcons.info, text: l.profileDeleteActive),
        _Point(icon: AppIcons.warning, text: l.profileDeleteFinal, strong: true),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text, this.strong = false});

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 20, color: strong ? cs.error : cs.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.4,
                color: strong ? cs.error : cs.onSurface,
                fontWeight: strong ? FontWeight.w600 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

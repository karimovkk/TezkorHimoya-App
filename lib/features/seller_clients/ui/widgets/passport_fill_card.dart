import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/mrz.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// "Mijoz qo'shish" formasining tepasidagi "Pasportdan to'ldirish" kartasi (faqat pasport o'qish
/// bor telefonda chiziladi). To'ldirilgandan keyin — ✓ va "Qayta o'qish"; holat almashganda
/// mazmun silliq so'nib almashadi ("Harakatni kamaytirish"da darhol).
class PassportFillCard extends StatelessWidget {
  const PassportFillCard({super.key, required this.filled, required this.busy, required this.onTap});

  final bool filled;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final title = filled ? l.sellerClientsPassportFilled : l.sellerClientsPassportFill;
    final lead = filled ? l.sellerClientsPassportAgain : l.sellerClientsPassportFillLead;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: PressScale(
        enabled: onTap != null,
        child: AppCard(
          key: const ValueKey('seller-client-passport-card'),
          onTap: onTap,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: AnimatedSwitcher(
            duration: motionDurationOf(context, const Duration(milliseconds: 260)),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(a),
                child: child,
              ),
            ),
            child: Row(
              key: ValueKey(filled),
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: busy
                        ? SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: cs.primary),
                          )
                        : Icon(filled ? AppIcons.successFill : AppIcons.idCardFill, size: 32, color: cs.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        lead,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: filled ? cs.primary : cs.onSurfaceVariant,
                          fontWeight: filled ? FontWeight.w600 : null,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(filled ? AppIcons.arrowClockwise : AppIcons.camera, size: 22, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tasdiq oynasidagi o'qilgan ma'lumot: F.I.Sh. va JShShIR (formaga tushadi), tug'ilgan sana va
/// yashirilgan hujjat raqami (faqat tekshirish uchun, saqlanmaydi), muddat o'tgani yoki JShShIR
/// yo'qligi haqida bir qator.
class PassportReadView extends StatelessWidget {
  const PassportReadView({super.key, required this.data, required this.now, required this.replaces});

  final MrzData data;
  final DateTime now;

  /// Formada allaqachon F.I.Sh. yoki JShShIR yozilgan.
  final bool replaces;

  /// `AB1234567` → `AB•••4567`.
  static String maskDocument(String s) => s.length <= 6 ? s : '${s.substring(0, 2)}•••${s.substring(s.length - 4)}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final kind = data.kind == MrzKind.passport ? l.sellerClientsPassportKindPassport : l.sellerClientsPassportKindId;
    final notes = [
      if (data.expiredAt(now)) l.sellerClientsPassportExpired,
      if (data.pinfl.isEmpty) l.sellerClientsPassportNoPinfl,
      if (replaces) l.sellerClientsPassportReplace,
    ];
    Widget row(String label, String value, {bool strong = false, Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: muted)),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: strong ? FontWeight.w700 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(
            children: [
              row(l.sellerClientsName, data.fullName, strong: true, key: const ValueKey('passport-read-name')),
              if (data.pinfl.isNotEmpty)
                row(l.sellerClientsPinfl, data.pinfl, strong: true, key: const ValueKey('passport-read-pinfl')),
              if (data.birthDate != null) row(l.sellerClientsPassportBirth, formatDate(data.birthDate)),
              row(l.sellerClientsPassportDocument, '$kind · ${maskDocument(data.documentNumber)}'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(AppIcons.info, size: 16, color: cs.primary),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(n, style: muted)),
              ],
            ),
          ),
        Text(l.sellerClientsPassportNotSaved, style: muted),
      ],
    );
  }
}

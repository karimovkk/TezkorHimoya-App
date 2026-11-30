import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/advocate_practice.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/practice_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rules_gate_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/rules_review_sheet.dart';

/// Bosh sahifadagi eslatma turi.
enum SellerHomeNoticeKind { rules, license }

/// Bosh sahifadagi BITTA eslatma ("Bo'limlar"dan oldin, javob kutayotgan
/// buyurtmadan keyin; 2026-11-23, web `RulesBanner` va kabinetdagi guvohnoma
/// eslatmasi): ustuvorlik — qabul qilinmagan xizmat
/// qoidalari (qabul qilinmaguncha xizmatni yoqib bo'lmaydi), keyin advokat
/// guvohnomasi (yuborilmagan, rad etilgan yoki tuzatish so'ralgan). Ikkalasi
/// ham bo'lmasa, yuklanmagan yoki xato bo'lsa — hech narsa ([watchKind] null).
///
/// Uslub — v3: oq karta, holat qatori (bitta ko'k), bitta amal; sariq va
/// qizil yo'q. Tasdiqlanmagan hisobda chizilmaydi va so'rovlar yuborilmaydi
/// (chaqiruvchi [watchKind] ni faqat tasdiqlangan hisobda chaqiradi).
class SellerHomeNotice extends ConsumerWidget {
  const SellerHomeNotice({super.key, required this.kind});

  final SellerHomeNoticeKind kind;

  /// Qaysi eslatma (bo'lmasa — null). Qoidalar darvozasi va guvohnoma holati
  /// kuzatiladi; guvohnoma faqat advokatda va sahifa hisobga ochiq bo'lsa
  /// ([appRedirect]) o'qiladi.
  static SellerHomeNoticeKind? watchKind(WidgetRef ref, SessionState session) {
    if (ref.watch(pendingRulesCountProvider) > 0) return SellerHomeNoticeKind.rules;
    final advocate = session.user?.appRole == AppRole.advocate;
    final licenseOpen = appRedirect(session: session, consentRequired: false, path: Routes.license) == null;
    if (!advocate || !licenseOpen) return null;
    final practice = ref.watch(practiceProvider).value;
    return practice != null && practice.needsAction ? SellerHomeNoticeKind.license : null;
  }

  /// Guvohnoma holati matni (karta izohi).
  static String licenseText(AppLocalizations l, AdvocatePractice p) => switch (p.verification) {
    PracticeStatus.rejected => l.sellerCabinetPracticeRejected,
    PracticeStatus.changesRequested => l.sellerCabinetPracticeChanges,
    _ => l.sellerCabinetPracticeNotSubmitted,
  };

  /// Guvohnoma amali: yuborilmagan — "Guvohnomani yuklash", qaytarilgan — "Qayta yuborish".
  static String licenseAction(AppLocalizations l, AdvocatePractice p) =>
      p.verification == PracticeStatus.notSubmitted ? l.sellerCabinetPracticeUpload : l.sellerCabinetPracticeResubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final (StateBar bar, String action, IconData icon, VoidCallback onTap) = switch (kind) {
      SellerHomeNoticeKind.rules => (
        StateBar(
          icon: AppIcons.policy,
          title: l.sellerServicesCfgGateTitle(ref.watch(pendingRulesCountProvider)),
          text: l.sellerServicesCfgGateText,
        ),
        l.sellerServicesCfgGateAction,
        AppIcons.checklist,
        () => unawaited(showRulesReviewSheet(context)),
      ),
      SellerHomeNoticeKind.license => () {
        final p = ref.watch(practiceProvider).value;
        return (
          StateBar(
            icon: AppIcons.certificate,
            title: l.sellerCabinetQuickLicense,
            text: p == null ? '' : licenseText(l, p),
          ),
          p == null ? l.sellerCabinetPracticeUpload : licenseAction(l, p),
          AppIcons.upload,
          () => openRoute(context, Routes.license),
        );
      }(),
    };
    return AppCard(
      key: ValueKey('seller-home-notice-${kind.name}'),
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bar,
          const SizedBox(height: 10),
          InlineAction(label: action, icon: icon, expand: true, onPressed: onTap),
        ],
      ),
    );
  }
}

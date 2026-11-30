import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_step.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/onboarding_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_home.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/inline_error.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/server_text.dart';

/// Tasdiqlanmagan hisobning bosh sahifasi (v3 "A", egasi tasdiqlagan
/// prototip): bitta toza oq karta — sarlavha, bir qator izoh, tik qadamlar
/// (Profil, Shaxsni tasdiqlash, Hujjatlar, Xizmatlar, Xizmat sozlamalari:
/// bajarilgani to'q "✓", hozirgisi ko'k, keyingilari kulrang) va bitta tugma.
/// Qum soat, sariq rang, katta panel yo'q.
///
/// Holatlar ([SellerVerifyView]): qadamlar qolgan — "Davom etish"
/// (onboarding sahifasi); hammasi bajarilgan — "Tekshiruvga yuborish"
/// (`POST /seller-onboarding/submit`; 422 — qolgan qadamlar haqida xabar va
/// ro'yxat qayta o'qiladi); yuborilgan — "Hisobingiz tekshiruvda" (tugmasiz);
/// tuzatish so'ralgan — sababi va "Davom etish". `limited_reason` faqat
/// o'zbek interfeysida va odam o'qiydigan matn bo'lsa ko'rsatiladi (kod —
/// hech qachon).
class SellerVerifyCard extends ConsumerWidget {
  const SellerVerifyCard({super.key, required this.cabinet});

  final CabinetData cabinet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(onboardingProgressProvider);
    final submitted = ref.watch(sellerOnboardingSubmitProvider);
    final advocate = ref.watch(sessionProvider.select((s) => s.user?.appRole == AppRole.advocate));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: async.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const _VerifySkeleton(),
        error: (e, _) => InlineError(error: e, onRetry: () => ref.invalidate(onboardingProgressProvider)),
        data: (p) => _VerifyBody(
          view: SellerVerifyView.of(p, verificationStatus: cabinet.verificationStatus, submitted: submitted),
          reason: cabinet.limitedReason,
          advocate: advocate,
        ),
      ),
    );
  }
}

class _VerifyBody extends StatelessWidget {
  const _VerifyBody({required this.view, required this.reason, required this.advocate});

  final SellerVerifyView view;

  /// `limited_reason` (server matni yoki kod).
  final String reason;
  final bool advocate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final v = view;
    final shown = uzOnlyServerText(reason, Localizations.localeOf(context).toString());
    final (title, lead) = switch (v.stage) {
      SellerVerifyStage.steps => (
        l.sellerHomeVerifyTitle,
        v.total > 0 ? l.sellerHomeVerifyLead(v.done, v.total) : l.sellerHomeVerifyLeadPlain,
      ),
      SellerVerifyStage.ready => (l.sellerHomeVerifyTitle, l.sellerHomeVerifyReadyLead),
      SellerVerifyStage.submitted => (l.sellerHomeVerifySubmittedTitle, l.sellerHomeVerifySubmittedLead),
      SellerVerifyStage.changes => (l.sellerHomeVerifyChangesTitle, l.sellerHomeVerifyChangesLead),
    };
    final current = v.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FitText(title, style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700), minScale: 0.7),
        const SizedBox(height: 4),
        Text(lead, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 12),
          StateBar(
            icon: v.stage == SellerVerifyStage.changes ? AppIcons.warning : AppIcons.info,
            title: '',
            text: l.sellerCabinetLimitedReason(shown),
            tone: StateBarTone.info,
          ),
        ],
        if (v.steps.isNotEmpty) ...[
          const SizedBox(height: 18),
          // 2026-11-27 (B2): bajarilganlarda "Bajarildi" yozilmaydi (✓ belgisi aytadi), hozirgi qadam izohi
          // nomidan yengil — karta ixcham, ierarxiya to'g'ri.
          VerticalSteps(
            current: current,
            checkPassed: true,
            quietText: true,
            steps: [
              for (final (i, s) in v.steps.indexed)
                VerticalStep(
                  title: _title(l, s, i),
                  text: s.completed
                      ? ''
                      : (i == current ? _hint(l, s) : (s.required ? '' : l.sellerCabinetStepOptional)),
                  image: _glyph(s.key),
                ),
            ],
          ),
        ],
        ..._action(context, l),
      ],
    );
  }

  List<Widget> _action(BuildContext context, AppLocalizations l) => switch (view.stage) {
    SellerVerifyStage.submitted => const [],
    SellerVerifyStage.ready => const [SizedBox(height: 16), _SubmitButton()],
    SellerVerifyStage.steps || SellerVerifyStage.changes => [
      const SizedBox(height: 16),
      WideButton(label: l.commonContinue, height: 50, onPressed: () => openRoute(context, Routes.onboarding)),
    ],
  };

  /// Qadam nomi — "Tasdiqdan o'tish" sahifasi bilan bitta qoida
  /// ([onboardingStepLabel]): ma'lum kalitlar — ilova matni, boshqasi —
  /// server sarlavhasi (ilova yozuvida) yoki "N-qadam".
  String _title(AppLocalizations l, OnboardingStep s, int i) =>
      onboardingStepLabel(l, s.key, s.title, i, advocate: advocate);

  /// Hozirgi qadamda nima qilish kerak (advokat — guvohnoma, yurist —
  /// diplom; xizmat sozlamalari veb-kabinetda yakunlanadi).
  String _hint(AppLocalizations l, OnboardingStep s) => switch (s.key) {
    'profile' => l.sellerHomeStepProfileText,
    'identity' => l.sellerHomeStepIdentityText,
    'documents' => advocate ? l.sellerHomeStepDocumentsAdvocate : l.sellerHomeStepDocumentsLawyer,
    'services' => advocate ? l.sellerHomeStepServicesText : l.sellerHomeStepSetupText,
    'pricing' => l.sellerHomeStepSetupText,
    _ => s.required ? '' : l.sellerCabinetStepOptional,
  };

  static String? _glyph(String key) => switch (key) {
    'profile' => 'assets/images/glyphs/person.png',
    'identity' => 'assets/images/glyphs/shield_check.png',
    'documents' => 'assets/images/glyphs/document.png',
    'services' => 'assets/images/glyphs/store.png',
    'pricing' => 'assets/images/glyphs/settings.png',
    _ => null,
  };
}

/// "Tekshiruvga yuborish" (`POST /seller-onboarding/submit`) — onboarding
/// sahifasidagi tugma bilan bir xil qoida: muvaffaqiyatda xabar va karta
/// "Tekshiruvda" bo'ladi; 422 — qolgan qadamlar haqida xabar va ro'yxat
/// serverdan qayta o'qiladi; boshqa xato — xato matni.
class _SubmitButton extends ConsumerStatefulWidget {
  const _SubmitButton();

  @override
  ConsumerState<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends ConsumerState<_SubmitButton> {
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final marker = ref.read(sellerOnboardingSubmitProvider.notifier);
    setState(() => _busy = true);
    try {
      // 2026-11-28 (15-band): "Yuborilmoqda…" → "Ariza yuborildi" oynasi; xato — pastdagi `catch` da.
      await runProcessSheet(
        context,
        task: () async {
          final status = await ref.read(onboardingProgressProvider.notifier).submit();
          marker.mark(status);
          return status;
        },
        text: l.sellerCabinetSubmitProcess,
        doneTitle: l.sellerCabinetSubmitDoneTitle,
        doneText: (_) => l.sellerCabinetSubmitDoneText,
      );
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && e.status == 422) {
        // Qadamlar yetishmaydi: ro'yxat serverdan qayta o'qiladi (qaysi biri qolgani ko'rinadi).
        showSnack(context, l.sellerCabinetSubmitIncomplete);
        ref.invalidate(onboardingProgressProvider);
      } else {
        showErrorSnack(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WideButton(
    label: AppLocalizations.of(context).sellerCabinetSubmit,
    icon: AppIcons.send,
    busy: _busy,
    height: 50,
    onPressed: _busy ? null : _submit,
  );
}

/// Yuklanish: sarlavha, izoh va tik qadamlar shaklida.
class _VerifySkeleton extends StatelessWidget {
  const _VerifySkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Skeleton(width: 190, height: 22),
      const SizedBox(height: 10),
      const Skeleton(height: 12),
      const SizedBox(height: 8),
      const Skeleton(width: 220, height: 12),
      const SizedBox(height: 20),
      for (var i = 0; i < 4; i++) ...[
        const Row(
          children: [
            Skeleton(width: 34, height: 34, radius: 17),
            SizedBox(width: 12),
            Expanded(child: Skeleton(height: 14)),
          ],
        ),
        const SizedBox(height: 16),
      ],
      const Skeleton(height: 50, radius: 14),
    ],
  );
}

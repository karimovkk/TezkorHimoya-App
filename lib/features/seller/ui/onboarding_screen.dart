import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_step.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/onboarding_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_home.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/verification_request_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/pick_upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Tasdiqdan o'tish" (`GET /seller-onboarding/progress`; 2026-11-21, v3
/// "A" — bosh sahifadagi tasdiq kartasi bilan bir xil til): bitta oq karta —
/// "5 ta qadamdan N tasi bajarildi…" va tik qadamlar (bajarilganlari tepada
/// "✓" bilan, keyin navbatdagilari; nomlari bosh sahifadagidek —
/// [onboardingStepLabel]; har birida o'z amali — hujjat yuklash, veb-saytni
/// ochish, "To'ldirish"). Hamma qadam bajarilgach pastda "Tekshiruvga
/// yuborish" (`POST /seller-onboarding/submit`; 422 — ro'yxat qayta
/// o'qiladi), yuborilgach — "Tekshiruvga yuborildi" holati.
///
/// Yuborilgan holat bosh sahifa bilan BITTA manbada
/// ([sellerOnboardingSubmitProvider] va [SellerVerifyView]: shu seansda
/// yuborilgani yoki server holati) — sahifa qayta ochilganda ham tugma
/// qaytmaydi va bosh sahifa darhol "Tekshiruvda" deydi.
///
/// Qo'lda tekshiruv so'rovi (`POST /lawyers/me/verifications`) tasdiqlanmagan
/// (cheklangan) hisobda ko'rsatilmaydi — bitta tasdiq yo'li; faol, lekin
/// tasdiqlanmagan hisobda (Profildagi "Tasdiqlash so'rash" kabi) pastki
/// oynada tasdiq bilan.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _uploading = false;
  double _progress = 0;
  bool _submitting = false;

  bool get _advocate => ref.read(sessionProvider).user?.appRole == AppRole.advocate;

  static const _images = {
    'profile': 'assets/images/glyphs/person.png',
    'identity': 'assets/images/glyphs/shield_check.png',
    'documents': 'assets/images/glyphs/document.png',
    'services': 'assets/images/glyphs/store.png',
    'pricing': 'assets/images/glyphs/settings.png',
  };

  Future<void> _upload() async {
    final l = AppLocalizations.of(context);
    final file = await pickUploadFile(extensions: OnboardingController.documentExtensions);
    if (file == null || !mounted) return;
    if (!OnboardingController.documentExtensions.contains(file.extension)) {
      showSnack(context, l.sellerCabinetDocType);
      return;
    }
    if (file.size > OnboardingController.documentMaxBytes) {
      showSnack(context, l.sellerCabinetDocTooBig);
      return;
    }
    setState(() {
      _uploading = true;
      _progress = 0;
    });
    try {
      await ref
          .read(onboardingProgressProvider.notifier)
          .uploadDocument(
            file,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (mounted) showSnack(context, l.sellerCabinetDocUploaded);
    } catch (e) {
      if (!mounted) return;
      final badFile = e is ApiError && (e.status == 413 || e.status == 415);
      if (badFile) {
        showSnack(context, l.sellerCabinetDocType);
      } else {
        showErrorSnack(context, e);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// Shaxsni tasdiqlash (OneID/MyID) veb-profilda: provayder foydalanuvchini
  /// saytga qaytaradi, ilovada deep link yo'q (web `/{til}/portal/{rol}/profile`).
  Future<void> _openWebProfile() async {
    final l = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final lang = const {'uz', 'ru', 'en'}.contains(code) ? code : 'uz';
    final ok = await Links.openHttps('${Env.webBase}/$lang/portal/${_advocate ? 'advocate' : 'lawyer'}/profile');
    if (!ok && mounted) showSnack(context, l.commonLinkFailed);
  }

  /// "Tekshiruvga yuborish": 422 — qadamlar yetishmaydi, ro'yxat qayta o'qiladi.
  Future<void> _submit() async {
    if (_submitting) return;
    final l = AppLocalizations.of(context);
    final marker = ref.read(sellerOnboardingSubmitProvider.notifier);
    setState(() => _submitting = true);
    try {
      // 2026-11-28 (15-band): "Yuborilmoqda…" → "Ariza yuborildi" oynasi; xato — pastdagi `catch` da.
      await runProcessSheet(
        context,
        task: () async {
          final status = await ref.read(onboardingProgressProvider.notifier).submit();
          // Bosh sahifadagi tasdiq kartasi bilan bitta holat ("Tekshiruvda").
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
        showSnack(context, l.sellerCabinetSubmitIncomplete);
        ref.invalidate(onboardingProgressProvider);
      } else {
        showErrorSnack(context, e);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// "Tasdiqlash so'rash" — Profildagidek pastki oynada tasdiq bilan.
  Future<void> _requestVerification() async {
    final l = AppLocalizations.of(context);
    final ok = await showActionSheet<bool>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoSealCheck,
        title: l.sellerProfileV3VerifyAskTitle,
        lead: l.sellerProfileV3VerifyRequestText,
        confirmLabel: l.sellerProfileV3VerifyAskConfirm,
        onConfirm: () => Navigator.of(sheet).pop(true),
        cancelLabel: l.commonBack,
        onCancel: () => Navigator.of(sheet).pop(),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(verificationRequestProvider.notifier).send();
      if (mounted) showSnack(context, l.sellerCabinetVerifyRequested);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(onboardingProgressProvider);
    final limited = ref.watch(sessionProvider.select((s) => s.sellerLimited));
    final account = ref.watch(sessionCabinetProvider.select((c) => c?.verificationStatus ?? ''));
    final submitted = ref.watch(sellerOnboardingSubmitProvider);
    final p = async.value;
    final stage = p == null ? null : SellerVerifyView.of(p, verificationStatus: account, submitted: submitted).stage;
    final sent = stage == SellerVerifyStage.submitted;
    final done = p?.done ?? false;
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerKitMenuVerify)),
      bottomNavigationBar: done && !sent
          ? CabinetBottomBar(
              child: WideButton(
                label: l.sellerCabinetSubmit,
                icon: AppIcons.send,
                busy: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            )
          : null,
      body: AsyncView<OnboardingProgress>(
        value: async,
        onRetry: () => ref.invalidate(onboardingProgressProvider),
        loading: const CardListSkeleton(count: 2),
        data: (p) {
          final sections = <Widget>[
            if (p.steps.isEmpty)
              EmptyView(
                icon: AppIcons.duoCheckCircle,
                message: l.sellerCabinetOnboardingEmpty,
                // "Qadamlar yo'q" — yutuq emas: "✓" chaqnamaydi, sokin suzadi.
                motion: StateMotion.float,
              )
            else
              _stepsCard(l, p, sent: sent),
            // Cheklangan hisobda bitta tasdiq yo'li — qadamlar va "Tekshiruvga yuborish".
            if (!limited) _ManualCheck(onRequest: _requestVerification),
          ];
          return RefreshIndicator.adaptive(
            onRefresh: () => ref.refresh(onboardingProgressProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                for (final (i, s) in sections.indexed) ...[
                  if (i > 0) const SizedBox(height: 22),
                  FadeSlideIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: s,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stepsCard(AppLocalizations l, OnboardingProgress p, {required bool sent}) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Bajarilganlari tepada (asl tartibda), keyin navbatdagilari — tik qadamlarda
    // "o'tilgan" qismi aynan bajarilganlar.
    final ordered = [...p.steps.where((s) => s.completed), ...p.steps.where((s) => !s.completed)];
    final completed = p.steps.where((s) => s.completed).length;
    final lead = p.done ? l.sellerProfileV3VerifyDoneLead : l.sellerProfileV3VerifyLead(p.completedCount, p.totalCount);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sarlavha — sahifa boshida ("Tasdiqdan o'tish"); kartada faqat holat.
          Text(lead, style: theme.textTheme.bodyLarge?.copyWith(color: cs.onSurface, height: 1.4)),
          if (sent) ...[
            const SizedBox(height: 14),
            StateBar(
              icon: AppIcons.hourglass,
              title: l.sellerProfileV3VerifySentTitle,
              text: l.sellerProfileV3VerifySentText,
            ),
          ],
          const SizedBox(height: 18),
          VerticalSteps(
            current: completed,
            checkPassed: true,
            steps: [
              for (final s in ordered)
                VerticalStep(
                  title: onboardingStepLabel(l, s.key, s.title, p.steps.indexOf(s), advocate: _advocate),
                  text: s.completed
                      ? l.sellerCabinetStepDone
                      : (s.required ? l.sellerCabinetStepRequired : l.sellerCabinetStepOptional),
                  image: _images[s.key],
                  action: s.completed ? null : _stepAction(l, s),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget? _stepAction(AppLocalizations l, OnboardingStep s) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35);
    switch (s.key) {
      case 'documents':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.sellerCabinetDocType, style: muted),
            const SizedBox(height: 8),
            if (_uploading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: _progress > 0 ? _progress : null, minHeight: 5),
              ),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InlineAction(
                label: _uploading ? l.sellerCabinetDocUploading : l.sellerCabinetDocUpload,
                icon: AppIcons.upload,
                chevron: false,
                busy: _uploading,
                onPressed: _upload,
              ),
            ),
          ],
        );
      case 'identity':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.sellerCabinetIdentityWebOnly, style: muted),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InlineAction(
                label: l.sellerCabinetOpenWebsite,
                icon: AppIcons.openExternal,
                chevron: false,
                onPressed: _openWebProfile,
              ),
            ),
          ],
        );
      case 'profile':
        return _fill(l, Routes.sellerProfileEdit);
      case 'services' when _advocate:
        // Advokat — profil (yo'nalishlar).
        return _fill(l, Routes.sellerProfileEdit);
      case 'services':
      case 'pricing':
        // Xizmat sozlamalari veb-kabinetda yakunlanadi — ilovada amal yo'q.
        return Text(l.sellerServicesV3SetupText, style: muted);
      default:
        return null;
    }
  }

  Widget _fill(AppLocalizations l, String route) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: InlineAction(label: l.sellerCabinetStepFill, onPressed: () => openRoute(context, route)),
  );
}

/// Qo'lda tekshiruv so'rovi (`POST /lawyers/me/verifications`): sarlavha,
/// izoh va bitta och amal.
class _ManualCheck extends ConsumerWidget {
  const _ManualCheck({required this.onRequest});

  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy = ref.watch(verificationRequestProvider);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.sellerCabinetVerifyTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(
            l.sellerCabinetVerifyLead,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InlineAction(
              label: l.sellerCabinetVerifyCta,
              icon: AppIcons.verified,
              chevron: false,
              busy: busy,
              onPressed: onRequest,
            ),
          ),
        ],
      ),
    );
  }
}

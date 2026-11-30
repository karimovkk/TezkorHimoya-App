import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_meta_provider.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_new_ticket_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_error_note.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_new_intro.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_urgent_switch.dart';

/// Yangi suhbat: mavzu (ixtiyoriy — tanlanmasa matndan aniqlanadi), muammo
/// matni va "Shoshilinch". Yuborilgach suhbat ekrani ochiladi (forma uning
/// o'rniga). Yozilgan matn bilan chiqishda tasdiq so'raladi.
///
/// `/support/new?kind=feedback` — «Xato va takliflar» ([SupportFeedbackScreen],
/// alohida forma; yo'l o'zgarmagan).
class SupportNewTicketScreen extends ConsumerStatefulWidget {
  const SupportNewTicketScreen({super.key});

  @override
  ConsumerState<SupportNewTicketScreen> createState() => _SupportNewTicketScreenState();
}

class _SupportNewTicketScreenState extends ConsumerState<SupportNewTicketScreen> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onText);
  }

  @override
  void dispose() {
    _text
      ..removeListener(_onText)
      ..dispose();
    super.dispose();
  }

  void _onText() {
    setState(() {});
    ref.read(supportNewTicketProvider.notifier).clearError();
  }

  bool get _dirty => _text.text.trim().isNotEmpty;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final l = AppLocalizations.of(context);
    // 2026-11-28 (15-band): "Yuborilmoqda…" → "Murojaat yuborildi" oynasi; xato — formaning o'zida (controller).
    final ticket = await runProcessSheet(
      context,
      task: () => ref.read(supportNewTicketProvider.notifier).submit(_text.text),
      failed: (t) => t == null,
      text: l.supportProcessText,
      doneTitle: l.supportDoneTitle,
      doneText: (t) => (t?.workId ?? '').isNotEmpty ? l.supportDoneText(t!.workId) : l.supportDoneTextPlain,
    );
    if (!mounted || ticket == null) return;
    setState(() => _leaving = true);
    if (ticket.id.isNotEmpty) {
      context.pushReplacement(Routes.supportTicket(ticket.id));
    } else {
      context.pop();
    }
  }

  /// Yozilgan matn bilan chiqish — yagona "Saqlanmagan o'zgarishlar" oynasi.
  Future<void> _confirmLeave() async {
    final ok = await showDiscardSheet(context);
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    context.pop();
  }

  String _errorText(AppLocalizations l, Object? error) =>
      error is ApiError && error.isRouteMissing ? l.supportUnavailable : errorText(context, error);

  @override
  Widget build(BuildContext context) {
    // «Xato va takliflar» (`/support/new?kind=feedback`, w3-account) — alohida forma.
    if (isSupportFeedbackRoute(context)) return const SupportFeedbackScreen();
    final l = AppLocalizations.of(context);
    final st = ref.watch(supportNewTicketProvider);
    final ctrl = ref.read(supportNewTicketProvider.notifier);
    final meta = ref.watch(supportMetaProvider).value;
    final topics = supportTopicsFor(
      seller: ref.watch(sessionProvider.select((s) => s.isSeller)),
      meta: meta ?? SupportMeta.fallback,
    );
    final text = _text.text.trim();
    final picked = topics.contains(st.category) ? st.category : '';
    // Mavzu tanlanmagan: matndan topilganini oldindan aytamiz (web `autoTopic`).
    final guess = picked.isEmpty && text.length >= supportMessageMin
        ? supportResolveCategory(picked: '', message: text, topics: topics)
        : 'general';
    final helper = picked.isNotEmpty
        ? null
        : guess != 'general'
        ? l.supportCategoryDetected(supportCategoryLabel(l, guess, meta: meta))
        : l.supportCategoryAutoHint;

    return PopScope(
      canPop: _leaving || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !st.submitting) unawaited(_confirmLeave());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.supportNewChat)),
        // Tugma yozish paytida klaviatura ustida turadi (ko'p qatorli matnda
        // "Tayyor" tugmasi yo'q).
        body: Column(
          children: [
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    const FadeSlideIn(child: SupportNewIntro()),
                    const SizedBox(height: 22),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 40),
                      child: AppSelectField<String>(
                        value: picked,
                        label: l.supportFieldCategory,
                        sheetTitle: l.supportFieldCategory,
                        helperText: helper,
                        prefixIcon: picked.isEmpty ? AppIcons.ai : supportCategoryIcon(picked),
                        options: [
                          SelectOption(value: '', label: l.supportCategoryAuto, icon: AppIcons.ai),
                          for (final k in topics)
                            SelectOption(
                              value: k,
                              label: supportCategoryLabel(l, k, meta: meta),
                              icon: supportCategoryIcon(k),
                            ),
                        ],
                        onChanged: st.submitting ? null : (v) => ctrl.setCategory(v ?? ''),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 80),
                      child: AppTextField(
                        controller: _text,
                        label: l.supportFieldMessage,
                        hint: l.supportMessageHint,
                        minLines: 5,
                        maxLines: 10,
                        maxLength: supportMessageMax,
                        enabled: !st.submitting,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (v) => (v ?? '').trim().length < supportMessageMin
                            ? l.supportMessageTooShort(supportMessageMin)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: SupportUrgentSwitch(value: st.urgent, onChanged: st.submitting ? null : ctrl.setUrgent),
                    ),
                    _ErrorSlot(
                      child: st.error == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: SupportErrorNote(text: _errorText(l, st.error), onClose: ctrl.clearError),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            SupportBottomBar(
              child: AppButton(
                label: l.supportSubmit,
                icon: AppIcons.paperPlane,
                loading: st.submitting,
                onPressed: text.isEmpty ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Xato izohi joyi: balandlik silliq o'zgaradi. "Harakatni kamaytirish"da
/// [AnimatedSize] ishlatilmaydi — nol muddatda u o'lchami o'zgarganda o'z
/// joylashuvi ichida o'zini qayta "iflos" qiladi (debug assertion).
class _ErrorSlot extends StatelessWidget {
  const _ErrorSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotionOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

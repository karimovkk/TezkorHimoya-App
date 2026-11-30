import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/register_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_feedback_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/balanced_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_option.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/register_channel_sheet_model.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/smooth_size.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';

/// Kod oynasini ochadi: ro'yxatdan o'tish formasidagi "Davom etish" va kod
/// qadamidagi "Kodni boshqa usulda olish". "Kod olish" — [onSend] (so'rovni
/// sahifa yuboradi, natija [model] ga yoziladi).
Future<void> showRegisterChannelSheet(
  BuildContext context, {
  required RegisterChannelSheetModel model,
  required ValueChanged<OtpChannel> onSend,
}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: reduce ? AnimationStyle.noAnimation : null,
    builder: (_) => RegisterChannelSheet(model: model, onSend: onSend),
  );
}

/// Kod oynasi (2026-11-20; avval alohida qadam edi): "Tasdiqlash kodini
/// qayerdan olasiz?", raqam (yashirilgan), ikki kanal — Telegram Verification
/// Codes (standart) va SMS, pastda mahkamlangan "Kod olish".
///
/// - Yuborilmoqda: tugmada aylana, kanallar xira va bosilmaydi, oyna "orqaga"
///   va tashqarisini bosish bilan yopilmaydi.
/// - Kanal ishlamayapti (503): xabar va boshqa kanal tugmasi — o'zimiz
///   almashtirmaymiz. 429, internet yo'q, boshqa xato — xabar oynada.
/// - Amal qilayotgan kod bor va boshqa kanal yoki boshqa ma'lumot tanlangan —
///   yangi kod 60 soniyalik kutish tugagach ("Kod olish: 0:42").
/// - Kod qadamidan ochilganda amal qilayotgan kod kanali tanlansa — "Davom
///   etish": so'rovsiz yopiladi.
///
/// Muvaffaqiyat, 409 va forma maydonlariga tegishli 422 da oynani sahifa yopadi
/// ([RegisterChannelSheetModel.close]).
class RegisterChannelSheet extends ConsumerStatefulWidget {
  const RegisterChannelSheet({super.key, required this.model, required this.onSend});

  final RegisterChannelSheetModel model;
  final ValueChanged<OtpChannel> onSend;

  @override
  ConsumerState<RegisterChannelSheet> createState() => _RegisterChannelSheetState();
}

class _RegisterChannelSheetState extends ConsumerState<RegisterChannelSheet> {
  static const _maxWidth = 440.0;

  /// Oyna ochilgandagi yopish belgisi: o'zgarsa — sahifa oynani yopdi.
  late int _token;

  @override
  void initState() {
    super.initState();
    _token = widget.model.closeToken;
    widget.model.addListener(_onModel);
  }

  @override
  void dispose() {
    widget.model.removeListener(_onModel);
    super.dispose();
  }

  void _onModel() {
    if (!mounted) return;
    final token = widget.model.closeToken;
    if (token != _token) {
      _token = token;
      // Oyna hali ochiq bo'lsa yopiladi (surib yopilgan bo'lsa — ostidagi sahifaga tegilmaydi).
      final route = ModalRoute.of(context);
      if (route != null && route.isCurrent) Navigator.of(context).pop();
      return;
    }
    setState(() {});
  }

  /// 503 dagi boshqa kanal: tanlanadi va kutish bo'lmasa darhol so'raladi
  /// (bo'lsa — tugma sanaydi).
  void _sendVia(OtpChannel c) {
    final ctrl = ref.read(registerControllerProvider.notifier);
    widget.model.select(c);
    if (ctrl.startWaitFor(c, DateTime.now()) == 0) widget.onSend(c);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final media = MediaQuery.of(context);
    final state = ref.watch(registerControllerProvider);
    final ctrl = ref.read(registerControllerProvider.notifier);
    final model = widget.model;
    final draft = ctrl.draft;
    final busy = state.starting;
    final f = model.feedback;
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _maxWidth, maxHeight: media.size.height * 0.9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Sarlavha o'zi katta: juda katta matnda ×1,3 bilan cheklanadi —
                        // kichik telefonda ham kanallar va tugma birga ko'rinsin.
                        MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.3,
                          child: Semantics(
                            header: true,
                            child: BalancedText(
                              l.authChannelPickerLabel,
                              textAlign: TextAlign.center,
                              style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              minScale: 0.7,
                            ),
                          ),
                        ),
                        if (draft != null) ...[
                          const SizedBox(height: 8),
                          BalancedText(
                            l.authChannelSubtitle(maskUzPhone(draft.phone)),
                            textAlign: TextAlign.center,
                            style: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
                              color: cs.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        for (final c in OtpChannel.offered) ...[
                          if (c != OtpChannel.offered.first) const SizedBox(height: 10),
                          OtpChannelOption(
                            channel: c,
                            selected: c == model.selected,
                            onTap: busy ? null : () => model.select(c),
                          ),
                        ],
                        const SizedBox(height: 12),
                        BalancedText(
                          l.authChannelPickerHint,
                          textAlign: TextAlign.center,
                          style: (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(color: cs.onSurfaceVariant),
                        ),
                        SmoothSize(
                          duration: const Duration(milliseconds: 200),
                          child: f == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: AuthMessage(
                                      text: authFeedbackText(context, f),
                                      actions: [
                                        // Kanal ishlamayapti: boshqasi taklif qilinadi (o'zimiz almashtirmaymiz).
                                        if (f.kind == AuthFeedbackKind.channelUnavailable)
                                          for (final c in OtpChannel.offered)
                                            if (c != f.channel)
                                              TextButton(
                                                onPressed: busy ? null : () => _sendVia(c),
                                                child: Text(
                                                  l.authSendVia(otpChannelName(l, c)),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                  child: TickingBuilder(
                    // Kutish sanog'i; kod qadamidan ochilganda — amal qilayotgan kod
                    // muddati ham: tugasa "Davom etish" o'rniga "Kod olish".
                    active: model.onCodeStep || ctrl.startWaitFor(model.selected, DateTime.now()) > 0,
                    builder: (context, now) => _button(l, ctrl, state, now),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Kod olish" (kutish bo'lsa — sanoq bilan) yoki amal qilayotgan kodga
  /// qaytuvchi "Davom etish".
  Widget _button(AppLocalizations l, RegisterController ctrl, RegisterState state, DateTime now) {
    final model = widget.model;
    final sel = model.selected;
    final draft = ctrl.draft;
    if (model.onCodeStep && sel == ctrl.requestedChannel && draft != null && ctrl.hasLiveCodeFor(draft, now)) {
      return AppButton(label: l.commonContinue, wrapLabel: true, loading: state.starting, onPressed: model.close);
    }
    final wait = ctrl.startWaitFor(sel, now);
    if (wait > 0) {
      return AppButton(label: l.authGetCodeIn(otpClockText(wait)), wrapLabel: true, onPressed: null);
    }
    return AppButton(
      label: l.authGetCode,
      wrapLabel: true,
      loading: state.starting,
      onPressed: () => widget.onSend(sel),
    );
  }
}

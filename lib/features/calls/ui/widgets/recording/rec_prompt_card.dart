import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart' show BalancedTitle;
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';

/// Menga kelgan yozib olish so'rovi kartasi — tasdiqlangan prototip
/// (`call_v1`, 12/13): qorong'i karta, tepada yozish belgisi (oq halqa va
/// qizil nuqta), o'rtada sarlavha va izoh, pastda ikki tugma va qolgan
/// soniyalar. OYNA EMAS (navigator va Overlay kerak emas — ilova qulfi
/// ustidagi qo'ng'iroqda ham ko'rinadi): qo'ng'iroq ekranining pastida,
/// boshqaruv ustida, orqasi xira. Javob berilsa, so'rov eskirsa yoki
/// qo'ng'iroq tugasa — o'zi yo'qoladi.
///
/// Navbat bilan bittasi (eng eskisi birinchi):
/// 1. advokatga — mijozning ruxsat so'rovi ([ApproverAsk]): "Rad etish" | "Ruxsat berish";
/// 2. mijozga — advokatning rozilik so'rovi ([ConsentRequest]): "Rozi emasman" | "Roziman".
///
/// O'zimning so'rovim kutilayotgani — `RecWaitingNotice` (xabarlar qatorida).
///
/// Ikki tugma yonma-yon (chapda kulrang, o'ngda ko'k); tor karta (< 340 pt),
/// katta matn (×1,3 dan) yoki nom bir qatorga sig'masa — ustma-ust, asosiysi
/// tepada. Balandligi cheklangan bo'lsa (past ekran, katta matn) — matn
/// suriladi, tugmalar doim ko'rinadi.
class RecPromptCard extends StatelessWidget {
  const RecPromptCard({
    super.key,
    required this.rec,
    required this.intents,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
  });

  final CallRecState rec;
  final RecIntents intents;

  /// Karta atrofidagi joy (qo'ng'iroq ekrani o'zi beradi — nol).
  final EdgeInsets padding;

  /// Karta ko'rinadimi (menga kelgan so'rov bor).
  static bool shows(CallRecState rec) => rec.prompts.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String nameOf(String n) => n.trim().isNotEmpty ? n.trim() : l.callsSomeone;
    final prompt = rec.prompts.isNotEmpty ? rec.prompts.first : null;
    final Widget card;
    final String key;
    switch (prompt) {
      case ApproverAsk():
        key = 'ask:${prompt.identity}';
        card = RecCard(
          title: l.callRecordingAskTitle(nameOf(prompt.name)),
          lead: l.callRecordingAskLead,
          seconds: l.callRecordingSeconds(prompt.left),
          primary: l.callRecordingAllow,
          onPrimary: () => unawaited(intents.answerApprover(prompt.identity, true)),
          secondary: l.callRecordingDeny,
          onSecondary: () => unawaited(intents.answerApprover(prompt.identity, false)),
        );
      case ConsentRequest():
        key = 'consent:${prompt.id}';
        card = RecCard(
          title: l.callRecordingConsentTitle(nameOf(prompt.name)),
          lead: l.callRecordingConsentLead,
          seconds: l.callRecordingSeconds(prompt.left),
          primary: l.callRecordingConsentYes,
          onPrimary: () => unawaited(intents.answerConsent(prompt.id, true)),
          secondary: l.callRecordingConsentNo,
          onSecondary: () => unawaited(intents.answerConsent(prompt.id, false)),
        );
      case null:
        return const SizedBox.shrink();
    }
    return Padding(
      padding: padding,
      child: Semantics(
        container: true,
        child: FadeSlideIn(key: ValueKey(key), child: card),
      ),
    );
  }
}

/// Qorong'i karta (prototipdagi oyna ko'rinishi): belgi, sarlavha, izoh,
/// tugmalar va soniyalar. `RecDoneCard` ham shu ko'rinishda.
class RecCard extends StatelessWidget {
  const RecCard({
    super.key,
    required this.title,
    required this.lead,
    required this.secondary,
    required this.onSecondary,
    this.seconds,
    this.primary,
    this.onPrimary,
  });

  final String title;
  final String lead;
  final String? seconds;
  final String? primary;
  final VoidCallback? onPrimary;
  final String secondary;
  final VoidCallback onSecondary;

  /// Bundan tor kartada (yoki katta matnda) tugmalar ustma-ust.
  static const stackBelow = 340.0;

  static const titleStyle = TextStyle(
    fontFamily: AppText.display,
    fontSize: 19,
    height: 1.24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: AppColors.callOnDark,
  );

  static TextStyle leadStyle({double alpha = 0.66}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: 14.5,
    height: 1.4,
    color: AppColors.callOnDark.withValues(alpha: alpha),
  );

  /// Karta foni va hoshiyasi.
  static BoxDecoration get decoration => BoxDecoration(
    color: AppColors.callSheet,
    borderRadius: BorderRadius.circular(30),
    border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.08), width: 0.8),
    boxShadow: [
      BoxShadow(color: AppColors.callShade.withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 8)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return DecoratedBox(
      decoration: decoration,
      child: LayoutBuilder(
        builder: (context, c) {
          final inner = c.maxWidth - 40;
          final first = primary == null ? null : RecCardButton(label: primary!, primary: true, onPressed: onPrimary);
          final second = RecCardButton(label: secondary, onPressed: onSecondary);
          final stacked =
              first != null &&
              (c.maxWidth < stackBelow ||
                  scale >= 1.3 ||
                  !RecCardButton.fitsHalf(context, primary!, inner) ||
                  !RecCardButton.fitsHalf(context, secondary, inner));
          final texts = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: RecGlyph()),
              const SizedBox(height: 14),
              // Yangi so'rov ekran o'quvchiga darhol aytiladi (soniyalar — har
              // soniyada emas).
              Semantics(liveRegion: true, child: _BalancedCenter(title, style: titleStyle)),
              const SizedBox(height: 8),
              Text(lead, textAlign: TextAlign.center, style: leadStyle()),
            ],
          );
          final buttons = first == null
              ? second
              : stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [first, const SizedBox(height: 10), second],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: second),
                    const SizedBox(width: 10),
                    Expanded(child: first),
                  ],
                );
          final bottom = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buttons,
              if (seconds != null) ...[const SizedBox(height: 12), _Seconds(seconds!)],
            ],
          );
          const pad = EdgeInsets.fromLTRB(20, 20, 20, 16);
          // Balandlik cheklangan (qo'ng'iroq ekrani): matn suriladi, tugmalar
          // pastda doim ko'rinadi. Cheklanmagan (ro'yxat ichida) — oddiy ustun.
          if (!c.maxHeight.isFinite) {
            return Padding(
              padding: pad,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [texts, const SizedBox(height: 18), bottom],
              ),
            );
          }
          return Padding(
            padding: pad,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(child: SingleChildScrollView(child: texts)),
                const SizedBox(height: 18),
                bottom,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// O'rtadagi sarlavha qatorlari teng bo'linadi (oxirgi qatorda yolg'iz so'z
/// qolmaydi; `BalancedTitle` qoidasi) — "Salim Nazarov suhbatni / yozib
/// olmoqchi". So'z bo'linmaydi.
class _BalancedCenter extends StatelessWidget {
  const _BalancedCenter(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (!c.hasBoundedWidth) return Text(text, textAlign: TextAlign.center, style: style);
      final fit = BalancedTitle.layout(
        text: text,
        style: style,
        width: c.maxWidth,
        scaler: MediaQuery.textScalerOf(context),
        direction: Directionality.of(context),
        locale: Localizations.maybeLocaleOf(context),
      );
      return Center(
        child: SizedBox(
          width: fit.width,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: style.copyWith(fontSize: (style.fontSize ?? 19) * fit.scale),
          ),
        ),
      );
    },
  );
}

/// Karta tugmasi (prototip `CallV1SheetButton`): ko'k — asosiy, oq-shaffof —
/// ikkinchi. Kamida 52 pt; nom "…" bilan kesilmaydi (sig'masa o'raladi).
class RecCardButton extends StatelessWidget {
  const RecCardButton({super.key, required this.label, required this.onPressed, this.primary = false});

  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  static const minHeight = 52.0;
  static const _padding = 14.0;

  static const style = TextStyle(
    fontFamily: AppText.display,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: AppColors.callOnDark,
  );

  /// [label] yarim enli tugmaga bir qatorda sig'adimi ([width] — ikkala tugma
  /// uchun joy).
  static bool fitsHalf(BuildContext context, String label, double width) {
    final half = (width - 10) / 2 - _padding * 2;
    final tp = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final ok = tp.width <= half;
    tp.dispose();
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final color = primary ? AppColors.dark.primary : AppColors.callOnDark.withValues(alpha: 0.12);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: minHeight),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: _padding, vertical: 10),
            child: Text(label, textAlign: TextAlign.center, style: style),
          ),
        ),
      ),
    );
  }
}

/// Yozish belgisi (prototip `CallV1RecGlyph`): oq halqa va qizil nuqta.
class RecGlyph extends StatelessWidget {
  const RecGlyph({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.9), width: size * 0.07),
      ),
      child: Container(
        width: size * 0.5,
        height: size * 0.5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.callMissed,
          boxShadow: [BoxShadow(color: AppColors.callMissed.withValues(alpha: 0.6), blurRadius: 14)],
        ),
      ),
    ),
  );
}

/// Qolgan soniyalar: soat belgisi va "28 s" (jadvaldagi raqamlar).
class _Seconds extends StatelessWidget {
  const _Seconds(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.callOnDark.withValues(alpha: 0.56);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ExcludeSemantics(child: Icon(AppIcons.timer, size: 16, color: color)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppText.body,
              fontSize: 13.5,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

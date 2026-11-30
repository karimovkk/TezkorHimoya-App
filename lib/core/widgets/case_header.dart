import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

/// Ish kartasi yozuvlari (bo'lim o'z tarjimasidan beradi).
class CaseLabels {
  const CaseLabels({required this.caseLabel, required this.specialist, required this.assigning, this.copy = ''});

  /// Raqam oldidagi yozuv: "ISH".
  final String caseLabel;

  /// O'ngdagi sarlavha: "Mutaxassis".
  final String specialist;

  /// Mutaxassis hali yo'q: "Tayinlanmoqda".
  final String assigning;

  /// Raqamni nusxalash amali (ekran o'quvchi uchun): "Nusxa olish".
  final String copy;
}

/// Ish kartasining boshi (foydalanuvchi tasdiqlagan "Jarayondagi ishlar"
/// kartasi, 2026-11-16): chapda tepada ish raqami (ko'k); o'ngda "Mutaxassis",
/// ismi va bosh harfli avatar ([CaseSpecialist]).
///
/// - [split] = false (bosh sahifa) — "ISH #MP-4821" bir qatorda, "Mutaxassis"
///   yozuvi bilan bir tayanch chizig'ida; raqam bo'lmasa — [fallbackTitle].
/// - [split] = true (Buyurtmalar, 2026-11-20) — "ISH" yozuvi raqam ustida
///   (haqiqiy raqam 16 belgili: `MP-YYYYMMDD-NNNN`). Raqam mutaxassis bilan
///   bir qatorga sig'masa (tor ekran, katta matn) — mutaxassis pastki qatorga
///   tushadi; raqam hech qachon bo'linmaydi.
/// - [onCopy] — raqam bosilsa nusxalanadi ("ISH" yonida kichik belgi; bosiladigan
///   joy ≥ 48 pt).
class CaseHeader extends StatelessWidget {
  const CaseHeader({
    super.key,
    required this.workId,
    required this.seller,
    required this.labels,
    this.split = true,
    this.onCopy,
    this.fallbackTitle = '',
    this.showSeller = true,
  });

  final String workId;

  /// Ko'rsatiladigan mutaxassis ismi ('' — tayinlanmagan).
  final String seller;
  final CaseLabels labels;
  final bool split;
  final VoidCallback? onCopy;

  /// Raqam bo'lmasa chap tomonda (bosh sahifa): xizmat nomi.
  final String fallbackTitle;

  /// false — mutaxassis bloki yo'q (masalan, mutaxassissiz yopilgan buyurtma:
  /// "Tayinlanmoqda" noto'g'ri bo'lardi).
  final bool showSeller;

  /// Mutaxassis bloki eng ko'pi bilan kartaning shu qismini egallaydi.
  static const sellerShare = 0.62;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) => split ? _split(context) : _inline(context);

  /// Bosh sahifa kartasi (tasdiqlangan ko'rinish): "ISH #MP-4821" va
  /// "Mutaxassis" bir tayanch chizig'ida. Raqam qatorga sig'masa — "ISH"
  /// ustida, raqam ostida (raqam defisdan bo'linmaydi); raqam chap ustunga
  /// umuman sig'masa (haqiqiy 16 belgili raqam, tor ekran) — mutaxassis
  /// pastki qatorga tushadi.
  Widget _inline(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final base = theme.textTheme.titleSmall;
    // Raqamlar bir xil enda: bir formatdagi raqamlar bir xil o'lchanadi (qo'shni kartalar
    // biri bir qatorda, biri ikki qatorda bo'lib "sakramaydi").
    final idStyle = TextStyle(
      color: cs.primary,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double width(InlineSpan span) {
          final p = TextPainter(text: span, textDirection: direction, textScaler: scaler, maxLines: 1)..layout();
          final w = p.width;
          p.dispose();
          return w;
        }

        final specNatural =
            math.max(
              width(TextSpan(text: seller.isEmpty ? labels.assigning : seller, style: theme.textTheme.titleSmall)),
              width(TextSpan(text: labels.specialist, style: theme.textTheme.bodySmall)),
            ) +
            10 +
            CaseSpecialist.avatarSize;
        final leftW = c.maxWidth - _gap - math.min(specNatural, c.maxWidth * sellerShare);
        double idWidth(String sep) => width(
          TextSpan(
            style: base,
            children: [
              if (sep.isNotEmpty) TextSpan(text: '${labels.caseLabel}$sep'),
              TextSpan(text: '#$workId', style: idStyle),
            ],
          ),
        );
        // "ISH" va raqam orasida — bo'sh joy (bir qatorga sig'sa) yoki yangi qator.
        final oneLine = workId.isEmpty || idWidth(' ') <= leftW;
        final sideBySide = oneLine || idWidth('') <= leftW;

        Widget left(String sep, {bool fit = false}) {
          final Widget id = workId.isNotEmpty
              ? Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${labels.caseLabel}$sep'),
                      TextSpan(text: '#$workId', style: idStyle),
                    ],
                  ),
                  style: base,
                )
              // Xizmat (paket) nomi — backend katalogi, ilova yozuvida.
              : Text(serverText(context, fallbackTitle), style: base);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              fit && workId.isNotEmpty
                  ? FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: id)
                  : id,
            ],
          );
        }

        if (sideBySide) {
          // ID "Mutaxassis" yozuvi bilan bir qatorda (tayanch chizig'i bo'yicha).
          return Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: left(oneLine ? ' ' : '\n')),
              const SizedBox(width: _gap),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * sellerShare),
                child: CaseSpecialist(name: seller, labels: labels),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: left(idWidth(' ') <= c.maxWidth ? ' ' : '\n', fit: true),
            ),
            const SizedBox(height: _gap),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CaseSpecialist(name: seller, labels: labels, alignEnd: false),
            ),
          ],
        );
      },
    );
  }

  Widget _split(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final idStyle = theme.textTheme.titleSmall?.copyWith(
      color: cs.primary,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final caption = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, letterSpacing: 0.6);
    final copyable = onCopy != null && workId.isNotEmpty;
    Widget left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (workId.isNotEmpty) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(labels.caseLabel, style: caption)),
              if (copyable) ...[const SizedBox(width: 6), Icon(AppIcons.copy, size: 15, color: cs.onSurfaceVariant)],
            ],
          ),
          const SizedBox(height: 2),
          // Raqam bo'linmaydi va kesilmaydi: juda tor joyda (×2 matn, 320 pt) biroz kichrayadi.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text('#$workId', style: idStyle, maxLines: 1, softWrap: false),
          ),
        ],
      ],
    );
    if (copyable) {
      // Ekran o'quvchi raqamni o'qiydi (ichki yozuvlar bitta tugmaga birlashadi).
      left = Semantics(
        button: true,
        label: '${labels.caseLabel} #$workId',
        hint: labels.copy,
        excludeSemantics: true,
        child: InkWell(
          onTap: onCopy,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(alignment: AlignmentDirectional.topStart, widthFactor: 1, heightFactor: 1, child: left),
          ),
        ),
      );
    }
    if (!showSeller) return Align(alignment: AlignmentDirectional.topStart, child: left);
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double width(String s, TextStyle? st) {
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

        final idW = workId.isEmpty ? 0.0 : width('#$workId', idStyle);
        final nameW = math.max(
          width(seller.isEmpty ? labels.assigning : seller, theme.textTheme.titleSmall),
          width(labels.specialist, theme.textTheme.bodySmall),
        );
        final specW = nameW + 10 + CaseSpecialist.avatarSize;
        if (idW + 16 + specW <= box.maxWidth) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Align(alignment: AlignmentDirectional.topStart, child: left),
              ),
              const SizedBox(width: _gap),
              CaseSpecialist(name: seller, labels: labels),
            ],
          );
        }
        // Sig'masa — mutaxassis pastki qatorda, chapda (avatar oldinda).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: AlignmentDirectional.topStart, child: left),
            const SizedBox(height: _gap),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CaseSpecialist(name: seller, labels: labels, alignEnd: false),
            ),
          ],
        );
      },
    );
  }
}

/// "Mutaxassis", ismi va bosh harfli avatar (tayinlanmagan — "Tayinlanmoqda"
/// va qum soat). [alignEnd] — kartaning o'ng tomonida (avatar o'ngda).
class CaseSpecialist extends StatelessWidget {
  const CaseSpecialist({super.key, required this.name, required this.labels, this.alignEnd = true});

  /// Bo'sh — hali tayinlanmagan.
  final String name;
  final CaseLabels labels;
  final bool alignEnd;

  static const avatarSize = 38.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final assigned = name.isNotEmpty;
    final align = alignEnd ? TextAlign.end : TextAlign.start;
    // Eng uzun so'z ham sig'adi: juda tor joyda (×2 matn) shrift biroz kichrayadi, so'z bo'linmaydi.
    final text = Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        FitText(
          labels.specialist,
          textAlign: align,
          style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        FitText(
          assigned ? name : labels.assigning,
          textAlign: align,
          style: assigned
              ? theme.textTheme.titleSmall!
              : theme.textTheme.titleSmall!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
        ),
      ],
    );
    const gap = SizedBox(width: 10);
    final avatar = PersonAvatar(name: name, size: avatarSize);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: alignEnd ? [Flexible(child: text), gap, avatar] : [avatar, gap, Flexible(child: text)],
    );
  }
}

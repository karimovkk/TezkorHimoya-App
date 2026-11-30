import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_ticks.dart';

/// Tezkor advokat so'rovining ish kartasi (2026-11-20 qayta dizayni; 2026-11-21
/// v3 — so'rov sahifasida holat qatori shu kartaning ichida): Buyurtmalar va
/// bosh sahifadagi tasdiqlangan "Jarayondagi ishlar" kartasining o'zi
/// ([CaseCard]) — ro'yxatda, sahifa tepasidagi faol so'rovda va so'rov
/// sahifasida bitta vidjet:
///
/// - chapda "ISH" va ko'k LGT raqami; o'ngda "Navbatchi advokat",
///   ismi va avatar (tayinlanmagan — "Tayinlanmoqda"); guruh ikkinchi fikrida
///   "Advokatlar" va "Ism +N" — hamma ism so'rov tafsilotlarida
///   ([UrgentLabels.cardLawyer]); raqam uzun bo'lsa advokat pastki qatorga tushadi.
///   Advokat qidirilayotganda blok yo'q — kartadagi holat qatorida qidirayotgan
///   lupa bor ([showLawyerOf]);
/// - xizmat nomi: "…" yo'q, chiziqchali uzun so'z ("Экспресс-видеоконсультация")
///   chiziqchadan bo'linadi ([HyphenWrapText]);
/// - 4 qadam o'z belgilari bilan ([UrgentGlyphs.stepsOf]): So'rov · Advokat ·
///   Jarayonda · Natija ([UrgentLabels.trackLabels]; konsultatsiya belgisi
///   kanalga qarab — telefon, video yoki chat). Bosqich — [UrgentLabels.step];
///   bekor qilingan va muddati o'tganda qadamlar yo'q. Yakunlangan so'rovni
///   baholash oynasi ochiq bo'lsa — "Natija" doirasi atrofida kamayuvchi
///   halqa (har soniyada yangilanadi, [rateWindow] ga nisbatan; sahifa
///   ko'rinmasa soat to'xtaydi); oyna yopilgach ([rateClosed] — shu ekranda
///   baholangan yoki backend "yopiq" degan) hamma qadam o'tilgan (to'q);
/// - [footer] — holatga qarab bitta pastki joy (sahifa beradi: holat qatori —
///   qidirayotgan lupa, qo'ng'iroq vaqti, belgilangan vaqt va h.k. — va bitta
///   amal: "Uchrashuvga kirish", "Chatni ochish"…).
///
/// [detail] — so'rov sahifasining boshi: raqam bosilsa nusxalanadi (bosiladigan
/// joy ≥ 48 pt): [onCopy], berilmasa — o'zi nusxalab, "Nusxa olindi" deydi.
/// [onTap] — karta bosilsa (ro'yxat: so'rov sahifasi).
///
/// [inline] — Tezkor advokat bosh sahifasidagi faol so'rov (egasi tasdiqlagan v3
/// `landing_2col.png`): bosh sahifadagi "Jarayondagi ishlar" kartasidagidek
/// "ISH #LGT-…" bir qatorda (sig'sa; `CaseHeader(split: false)`), advokat
/// bo'lmasa — faqat raqam; qolgani (nom, qadamlar, pastki joy) o'sha.
class UrgentCaseCard extends StatelessWidget {
  const UrgentCaseCard({
    super.key,
    required this.request,
    this.detail = false,
    this.footer,
    this.onTap,
    this.onCopy,
    this.showTitle = true,
    this.showLawyer,
    this.footerGap = 14,
    this.rateClosed = false,
    this.inline = false,
  });

  final UrgentRequest request;
  final bool detail;

  /// Pastki joy (bir nechta bo'lsa — `Column`).
  final Widget? footer;
  final VoidCallback? onTap;

  /// Raqam bosilsa (ro'yxatda ham berilsa — nusxalanadi).
  final VoidCallback? onCopy;

  /// false — xizmat nomi kartada yo'q (sahifa sarlavhasida bo'lsa).
  final bool showTitle;

  /// Advokat bloki; null — [showLawyerOf].
  final bool? showLawyer;
  final double footerGap;

  /// Baholash oynasi shu ekranda yopilgan (baho yuborildi, shikoyat ochildi
  /// yoki backend 409 — "oyna yopiq" dedi): yozuv hali yangilanmagan bo'lsa
  /// ham halqa yo'q, hamma qadam o'tilgan.
  final bool rateClosed;

  /// "ISH #LGT-…" bir qatorda (bosh sahifa kartasi kabi).
  final bool inline;

  /// Baholash oynasi (yakunlangandan keyin; backend boshqaradi, ~15 daqiqa):
  /// halqa shu vaqtga nisbatan kamayadi.
  static const rateWindow = Duration(minutes: 15);

  /// Faqat testlar uchun: "hozir" (halqa va baholash oynasi).
  @visibleForTesting
  static DateTime Function()? debugClock;

  /// Hozirgi vaqt (UTC).
  static DateTime now() => (debugClock ?? DateTime.now)().toUtc();

  /// Baholash oynasi ochiqmi: yakunlangan, backend ruxsat bergan
  /// (`rating.isOpen`) va muddati (ma'lum bo'lsa) hali o'tmagan.
  static bool rateOpenAt(UrgentRequest r, DateTime now) {
    final d = r.rating.deadlineAt;
    return r.status == 'completed' && r.rating.isOpen && (d == null || d.isAfter(now));
  }

  /// Baholashgacha qolgan vaqt (muddat noma'lum yoki o'tgan — 0).
  static Duration rateLeftAt(UrgentRequest r, DateTime now) {
    final d = r.rating.deadlineAt;
    if (d == null || !d.isAfter(now)) return Duration.zero;
    return d.difference(now);
  }

  /// "Natija" doirasi atrofidagi halqa: oynadan qolgan ulush (0..1); null —
  /// halqa yo'q (oyna yopiq yoki muddati noma'lum).
  static double? ringAt(UrgentRequest r, DateTime now) {
    if (!rateOpenAt(r, now) || r.rating.deadlineAt == null) return null;
    return (rateLeftAt(r, now).inMilliseconds / rateWindow.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Hamma qadam o'tilgan (to'q): yakunlangan va baholash oynasi yopiq.
  static bool allPassedAt(UrgentRequest r, DateTime now) => r.status == 'completed' && !rateOpenAt(r, now);

  /// Advokat bloki kerakmi: advokat bo'lsa — doim. Advokatsiz: advokat
  /// qidirilayotganda — yo'q (o'sha holat qidirayotgan lupa bilan ko'rsatiladi,
  /// "Tayinlanmoqda" uchinchi takror bo'lardi); bekor qilingan / muddati
  /// o'tganda — yo'q ("Tayinlanmoqda" noto'g'ri bo'lardi); qolganida —
  /// "Tayinlanmoqda".
  static bool showLawyerOf(UrgentRequest r) =>
      UrgentLabels.cardLawyer(r).isNotEmpty || UrgentLabels.step(r.status) >= 2;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    final step = UrgentLabels.step(r.status);
    final copy = onCopy ?? (detail && r.workId.isNotEmpty ? () => _copy(context, r.workId) : null);
    final lawyer = showLawyer ?? showLawyerOf(r);
    final labels = UrgentLabels.caseLabels(l, r);
    final seller = UrgentLabels.cardLawyer(r);
    final Widget header;
    if (inline && r.workId.isNotEmpty) {
      // `CaseHeader(split: false)` advokatsiz variantni bilmaydi — o'sha chap qism alohida.
      header = lawyer
          ? CaseHeader(workId: r.workId, seller: seller, labels: labels, split: false)
          : _IdLine(workId: r.workId, caseLabel: labels.caseLabel);
    } else {
      header = CaseHeader(workId: r.workId, seller: seller, labels: labels, onCopy: copy, showSeller: lawyer);
    }
    return CaseCard(
      onTap: onTap,
      header: header,
      title: showTitle
          ? HyphenWrapText(
              UrgentLabels.kind(l, r.serviceKind, r.serviceTitle),
              style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600),
            )
          : null,
      track: step == 0
          ? null
          : _RateClock(
              request: r,
              closed: rateClosed,
              builder: (now) => CaseStepTrack(
                step: step,
                labels: UrgentLabels.trackLabels(l),
                images: UrgentGlyphs.stepsOf(r),
                semanticsLabel: UrgentLabels.trackSemantics(l, r.status),
                ring: rateClosed ? null : ringAt(r, now),
                allPassed: rateClosed ? r.status == 'completed' : allPassedAt(r, now),
              ),
            ),
      footer: [?footer],
      footerGap: footerGap,
    );
  }

  static Future<void> _copy(BuildContext context, String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (context.mounted) showSnack(context, l.commonCopied);
  }
}

/// Baholash halqasi uchun soat: oyna ochiq va muddati ma'lum bo'lsa har
/// soniyada qayta quradi (faqat kuzatuv, butun karta emas; karta ko'rinmasa —
/// to'xtaydi); muddat o'tgach oxirgi marta qurib, to'xtaydi.
class _RateClock extends StatefulWidget {
  const _RateClock({required this.request, required this.builder, this.closed = false});

  final UrgentRequest request;
  final Widget Function(DateTime now) builder;

  /// Oyna shu ekranda yopilgan ([UrgentCaseCard.rateClosed]) — soat kerak emas.
  final bool closed;

  @override
  State<_RateClock> createState() => _RateClockState();
}

class _RateClockState extends State<_RateClock> with UrgentTicks {
  @override
  bool get ticking => !widget.closed && UrgentCaseCard.ringAt(widget.request, UrgentCaseCard.now()) != null;

  @override
  void didUpdateWidget(_RateClock old) {
    super.didUpdateWidget(old);
    syncTicks();
  }

  @override
  Widget build(BuildContext context) => widget.builder(UrgentCaseCard.now());
}

/// Advokatsiz bosh qism ([UrgentCaseCard.inline]; advokat qidirilmoqda): "ISH
/// #LGT-…" bir qatorda — sig'masa "ISH" ustida, raqam ostida (raqam
/// bo'linmaydi, juda tor joyda biroz kichrayadi).
/// `CaseHeader(split: false)` ning chap qismi.
class _IdLine extends StatelessWidget {
  const _IdLine({required this.workId, required this.caseLabel});

  final String workId;
  final String caseLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final base = theme.textTheme.titleSmall;
    final idStyle = TextStyle(
      color: cs.primary,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return LayoutBuilder(
      builder: (context, c) {
        final line = TextSpan(
          style: base,
          children: [
            TextSpan(text: '$caseLabel '),
            TextSpan(text: '#$workId', style: idStyle),
          ],
        );
        final painter = TextPainter(
          text: line,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fits = painter.width <= c.maxWidth;
        painter.dispose();
        return fits
            ? Text.rich(line)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caseLabel, style: base),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('#$workId', style: base?.merge(idStyle), maxLines: 1, softWrap: false),
                  ),
                ],
              );
      },
    );
  }
}

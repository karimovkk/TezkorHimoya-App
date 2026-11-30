import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_case_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/contact_sla_line.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/live_countdown.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_call_buttons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/rework_notice.dart';

/// Advokatning ish kartasi — mijozning tasdiqlangan "Jarayondagi ishlar"
/// kartasi (`CaseCard`) advokat yo'li bilan (2026-11-21, v3 "A"):
///
/// - boshi: "ISH" raqami, mijoz ismi va avatar (ism bo'lmasa — qator yo'q);
/// - ro'yxatda — xizmat nomi; sahifada ([detail]) — raqam bosilsa nusxalanadi
///   (≥ 48 pt);
/// - yo'l: Qabul → Boshlash → Bajarish → Topshirish ([SellerOrderCase.trackImages]);
///   hozirgi doira atrofida muddatdan qolgan ulush halqasi (javob yoki
///   topshirish); bekor qilinganda yo'l yo'q;
/// - pastki joy ([footer]) — holat qatori va bitta amal.
///
/// Sanoq ([OrderTiming.caseDeadline] — javob, topshirish, qayta bajarish
/// muddati yoki mijozning baholash oynasi) har soniyada yangilanadi
/// (`CaseCountdown`, ko'rinmasa to'xtaydi): 5 daqiqadan kam qolganda va
/// muddat o'tganda halqa, hozirgi doira va holat qatori qizil (egasi qarori —
/// faqat advokat sanoqlari; mijozning baholash oynasi — qizil emas). Muddat
/// ko'z oldida o'tganda [onExpired] bir marta chaqiriladi (ochilganda o'tib
/// bo'lgan muddat uchun — yo'q); sahifada ([detail]) berilmagan bo'lsa —
/// buyurtma jim qayta o'qiladi.
///
/// Sahifada ([detail], 2026-11-23) pastki joyga o'zi qo'shadi: holat
/// qatoridan keyin — qayta bajarish izohi ([ReworkNotice]) va mijoz bilan
/// bog'lanish muddati ([ContactSlaLine]); oxirida — qo'ng'iroq tugmalari
/// ([OrderCallButtons]). Ko'rinmaydiganlari joy olmaydi.
class SellerCaseCard extends ConsumerWidget {
  const SellerCaseCard({
    super.key,
    required this.c,
    this.detail = false,
    this.onTap,
    this.footer,
    this.onExpired,
    this.onChat,
    this.chatPrimary = false,
    this.headless = false,
  });

  /// Boshsiz (2026-11-28, buyurtma sahifasi — egasi namunasi): raqam, mijoz va qadamlar sahifa boshidagi odam kartasi
  /// va "Jarayon"da; qo'ng'iroq — pastki panelda. Bu kartada faqat holat qatori va holatga xos qatorlar (sanoq bilan).
  final bool headless;

  final SellerOrderCase c;
  final bool detail;
  final VoidCallback? onTap;

  /// Pastki joy: [left] — sanoqdan qolgan vaqt (null — sanoq yo'q),
  /// [warn] — qizil holat (5 daqiqadan kam yoki muddat o'tdi).
  final List<Widget> Function(BuildContext context, Duration? left, bool warn)? footer;
  final VoidCallback? onExpired;

  /// Sahifada chat ochiq va qo'ng'iroq tugmalari bor bo'lsa — Chat · Audio ·
  /// Video bitta qatorda ([OrderCallButtons.onChat]); chaqiruvchi o'z chat
  /// tugmasini chizmaydi.
  final VoidCallback? onChat;
  final bool chatPrimary;

  /// Yo'l nomlarining eng katta matn kattaligi: 320 pt ekranda tizim matni ×2
  /// bo'lganda ham eng uzun nom ("Топшириш") eng kichik shriftda bo'linmasin.
  static const trackMaxTextScale = 1.8;

  /// Ish kartasi yozuvlari: "ISH" va o'ngda "Mijoz".
  static CaseLabels labels(AppLocalizations l) =>
      CaseLabels(caseLabel: l.sellerOrdersCase, specialist: l.sellerWorkFactClient, assigning: '', copy: l.commonCopy);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = c.order;
    final deadline = OrderTiming.caseDeadline(c);
    // Sahifadagi qo'shimchalar (ro'yxat kartasida — yo'q).
    final extras = (
      rework: detail && OrderTiming.reworking(c),
      sla: detail && OrderTiming.contactShows(c),
      calls: detail && !headless && OrderCallButtons.shows(ref, o),
    );
    Widget card(BuildContext context, Duration? left) => _card(context, left, extras);
    if (deadline == null) return card(context, null);
    final expired =
        onExpired ??
        (detail
            ? () {
                if (ref.read(sellerOrderProvider(o.id).exists)) {
                  unawaited(ref.read(sellerOrderProvider(o.id).notifier).refresh().catchError((_) {}));
                }
              }
            : null);
    // Ochilganda o'tib bo'lgan muddat uchun qayta o'qish so'ralmaydi.
    return LiveCountdown(
      until: deadline,
      // Mijozning baholash oynasi — advokat muddati emas (qizil bo'lmaydi).
      warnBelow: OrderTiming.ratingOpen(c) ? null : CaseCountdown.lawyerWarn,
      onExpired: expired,
      builder: card,
    );
  }

  /// Chaqiruvchi bergan pastki joy va sahifa qo'shimchalari: holat qatoridan
  /// keyin qayta bajarish va bog'lanish, oxirida qo'ng'iroq.
  List<Widget> _footer(List<Widget> given, ({bool rework, bool sla, bool calls}) extras) {
    if (!extras.rework && !extras.sla && !extras.calls) return given;
    final o = c.order;
    final at = given.indexWhere((w) => w is StateBar);
    return [
      ...given.take(at + 1),
      if (extras.rework) ReworkNotice(order: o),
      if (extras.sla) ContactSlaLine(order: o),
      ...given.skip(at + 1),
      if (extras.calls) OrderCallButtons(order: o, onChat: onChat, chatPrimary: chatPrimary),
    ];
  }

  Widget _card(BuildContext context, Duration? left, ({bool rework, bool sla, bool calls}) extras) {
    if (headless) {
      final warn = left != null && CaseCountdown.warningOf(context);
      final items = _footer(footer?.call(context, left, warn) ?? const [], extras);
      if (items.isEmpty) return const SizedBox.shrink();
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, w) in items.indexed) ...[if (i > 0) const SizedBox(height: 14), w],
          ],
        ),
      );
    }
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = c.order;
    final warn = left != null && CaseCountdown.warningOf(context);
    final labels = SellerOrderCase.trackLabels(l);
    Widget? track;
    if (c.step > 0) {
      track = CaseStepTrack(
        step: c.step,
        labels: labels,
        images: SellerOrderCase.trackImages,
        semanticsLabel: l.sellerOrdersStepOf(c.step, labels[c.step - 1]),
        ring: c.ringAt(DateTime.now().toUtc()),
        allPassed: c.kind == SellerOrderKind.rated,
      );
      // Qadam nomlari tor ekranda ×2 matnda ham so'z bo'linmay sig'sin ("Топшириш" — eng keng nom).
      track = MediaQuery.withClampedTextScaling(maxScaleFactor: trackMaxTextScale, child: track);
      if (warn) {
        // 5 daqiqadan kam qoldi yoki muddat o'tdi: hozirgi doira, halqa va nomi qizil.
        track = Theme(
          data: theme.copyWith(
            colorScheme: cs.copyWith(primary: cs.error, onPrimary: cs.onError),
          ),
          child: track,
        );
      }
    }
    return CaseCard(
      onTap: onTap,
      // 2026-11-27 (A1–A2): advokat kartalarining yagona boshi — kichik kulrang raqam, nom va mijoz.
      header: SellerCaseHeader(
        workId: o.workId,
        client: o.clientName,
        title: detail ? '' : (o.title.isNotEmpty ? serverText(context, o.title) : l.sellerWorkOrderTitle),
        onCopy: detail && o.workId.isNotEmpty ? () => _copy(context, o.workId) : null,
      ),
      track: track,
      footer: _footer(footer?.call(context, left, warn) ?? const [], extras),
      footerGap: 14,
    );
  }

  static Future<void> _copy(BuildContext context, String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (context.mounted) showSnack(context, l.commonCopied);
  }
}

/// Buyurtma chati advokatga qanday ko'rinadi: `open` — yozish mumkin, `view`
/// — faqat o'qish (yopilgan ish tarixi), '' — chat tugmasi yo'q. Xabarlar
/// hisobga yopiq bo'lsa (tasdiqlanmagan yoki `secure_chat` yopiq) — chat
/// tugmalari chizilmaydi (bosh sahifa, "Faol" ro'yxati va buyurtma sahifasi —
/// bitta qoida; sababi sarlavhadagi "Xabarlar" tugmasining qulfli oynasida).
String sellerOrderChat(SessionState s, SellerOrderView v) => sellerChatsLock(s) != null ? '' : v.chat;

/// Faol ish kartasining BITTA amali (bosh sahifadagi "Jarayondagi ishlar" va
/// "Faol" ro'yxati — bitta qoida): chat ochiq bo'lsa — och ko'k "Chatni ochish",
/// aks holda bosqich amali (buyurtma sahifasida bajariladi): ishni boshlash;
/// yo'q bo'lsa — null.
Widget? sellerCaseAction(BuildContext context, SessionState s, SellerOrderCase c, {double height = 46}) {
  final l = AppLocalizations.of(context);
  final o = c.order;
  void open() => openRoute(context, Routes.sellerOrder(o.id));
  if (sellerOrderChat(s, c.view) == 'open') {
    // 2026-11-27 (A3): chat — yordamchi amal, och ko'k. To'liq ko'k faqat "navbat sizda" amallarida
    // (qaror, ishni boshlash) — ekranda bitta asosiy tugma ajralib tursin.
    return WideButton(
      label: l.sellerWorkOpenChat,
      icon: AppIcons.chat,
      height: height,
      kind: WideButtonKind.tonal,
      onPressed: () => openRoute(context, Routes.sellerChat(o.roomId)),
    );
  }
  if (c.kind == SellerOrderKind.start && c.view.showStart) {
    return WideButton(label: l.sellerWorkStartTitle, icon: AppIcons.rocket, height: height, onPressed: open);
  }
  return null;
}

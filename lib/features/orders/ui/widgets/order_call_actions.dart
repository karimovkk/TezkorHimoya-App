import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';

/// Buyurtmadan mutaxassisga audio va video qo'ng'iroq (2026-11-23, egasi:
/// mijoz buyurtmadan keyin advokat bilan video va audio qo'ng'iroq qila
/// olishi). Ish kartasining pastki joyida, "Chatni ochish" ostida: ikki
/// chegarali tugma — 📞 Audio va 🎥 Video (web `ContactAdvocate` ning
/// funksiyasi, dizayni emas).
///
/// Joylashuv: joy bo'lsa yonma-yon — avval to'liq nom ("Audio qo'ng'iroq"),
/// sig'masa qisqasi ("Audio" — belgi bilan); u ham sig'masa (tor ekran, katta
/// matn) — ustma-ust, to'liq nom bilan. Nom hech qachon "…" bilan kesilmaydi;
/// ekran o'quvchiga doim to'liq nom.
///
/// Bosilganda ([_start]):
/// - shu xonadagi qo'ng'iroq davom etayotgan bo'lsa — uning ekraniga qaytadi;
/// - boshqa qo'ng'iroq davom etayotgan bo'lsa — "Hozirgi qo'ng'iroq tugaydi"
///   pastki oynasi (bir vaqtda bitta qo'ng'iroq);
/// - [CallStarter.start] — xonada qo'ng'iroq (mutaxassis taklif qilinadi,
///   unga jiringlaydi) → qo'ng'iroq ekrani (`openCall`). Sahifa yopilib
///   qolgan bo'lsa ham ochiladi — foydalanuvchi o'zi boshlagan;
/// - rad etildi (403/422 …) — tugmalar shu sessiyada yo'qoladi
///   ([callRefusalsProvider]) va qisqa xabar: "chatda yozing"; internet yo'q
///   yoki boshqa xato — xabar, tugmalar qoladi.
///
/// Qachon ko'rinadi — [shows]. Qo'ng'iroq tugagach [onEnded] (sahifa
/// buyurtmani qayta o'qiydi).
class OrderCallActions extends ConsumerStatefulWidget {
  const OrderCallActions({super.key, required this.c, this.onEnded, this.round = false});

  final OrderCase c;
  final VoidCallback? onEnded;

  /// Dumaloq bitta tugma (2026-11-28, buyurtma sahifasining pastki paneli — egasi namunasi): ikkala tur ruxsat
  /// etilgan bo'lsa — "Qanday qo'ng'iroq qilamiz?" oynasi (Audio / Video), bittasi bo'lsa — darhol o'sha.
  final bool round;

  /// Qo'ng'iroq qatori chiqadigan holatlar: mutaxassis biriktirilgan va ish
  /// yopilmagan (tanlov va operator qarori paytida — yo'q; holatning
  /// o'z amali bor).
  static const kinds = {OrderCaseKind.awaiting, OrderCaseKind.starting, OrderCaseKind.working, OrderCaseKind.review};

  /// Buyurtmaning qo'ng'iroq faktlari — YAGONA joy: modeldagi bayroqlar
  /// ([MarketOrder.callFacts] — `can_create_call`, `calls_allowed`,
  /// `allowed_call_types`; web `normMarketOrder`). Backend bayroq bermasa —
  /// zaxira qoidasi (rasmiylashtirilgan va himoyalangan chat ochiq); backend rad etsa —
  /// tugmalar yashiriladi.
  static OrderCallFacts factsOf(MarketOrder o) => o.callFacts;

  /// Ish kartasida qo'ng'iroq qatori ko'rinadimi: holat [kinds] da,
  /// mutaxassis ma'lum, qo'ng'iroq mumkin ([OrderCallFacts.gate]) va bu
  /// xonada backend rad etmagan ([refused]).
  static bool shows(OrderCase c, {bool refused = false}) {
    final o = c.order;
    if (refused || !kinds.contains(c.kind) || o.lawyerUserId.trim().isEmpty) return false;
    final f = factsOf(o);
    return f.allows(video: false) || f.allows(video: true);
  }

  @override
  ConsumerState<OrderCallActions> createState() => _OrderCallActionsState();
}

class _OrderCallActionsState extends ConsumerState<OrderCallActions> {
  /// Boshlanayotgan qo'ng'iroq turi (null — hech qaysi): shu tugmada aylana,
  /// ikkalasi nofaol (takroriy bosish ikkinchi qo'ng'iroq yaratmasin).
  bool? _starting;

  static const _gap = 10.0;
  static const _iconSize = 20.0;
  static const _iconGap = 8.0;
  static const _padding = 40.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final facts = OrderCallActions.factsOf(widget.c.order);
    final audio = facts.allows(video: false);
    final video = facts.allows(video: true);
    if (widget.round) {
      return RoundCallButton(
        key: const ValueKey('order-call-round'),
        tooltip: l.ordersCallRound,
        busy: _starting != null,
        onPressed: () => unawaited(_roundTap(audio: audio, video: video)),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        bool fit(bool short, double width) =>
            _fits(context, short ? l.ordersCallAudioShort : l.ordersCallAudio, width) &&
            _fits(context, short ? l.ordersCallVideoShort : l.ordersCallVideo, width);
        // Bitta tur ruxsat etilgan — bitta to'liq enli tugma.
        if (!audio || !video) {
          final full = _fits(context, video ? l.ordersCallVideo : l.ordersCallAudio, box.maxWidth);
          final short = _fits(context, video ? l.ordersCallVideoShort : l.ordersCallAudioShort, box.maxWidth);
          return _button(l, video: video, short: !full && short);
        }
        // Yonma-yon: to'liq nom, sig'masa qisqasi (belgi bilan bir qatorda).
        final half = (box.maxWidth - _gap) / 2;
        for (final short in const [false, true]) {
          if (fit(short, half)) {
            return Row(
              children: [
                Expanded(child: _button(l, video: false, short: short)),
                const SizedBox(width: _gap),
                Expanded(child: _button(l, video: true, short: short)),
              ],
            );
          }
        }
        // Ustma-ust: belgi bilan bir qatorga sig'adigan eng to'liq nom; hech
        // biri sig'masa — to'liq nom o'raladi (WideButton belgini o'zi tashlaydi).
        final short = !fit(false, box.maxWidth) && fit(true, box.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _button(l, video: false, short: short),
            const SizedBox(height: 8),
            _button(l, video: true, short: short),
          ],
        );
      },
    );
  }

  Widget _button(AppLocalizations l, {required bool video, required bool short}) {
    final full = video ? l.ordersCallVideo : l.ordersCallAudio;
    final label = short ? (video ? l.ordersCallVideoShort : l.ordersCallAudioShort) : full;
    final busy = _starting != null;
    final onPressed = busy ? null : () => unawaited(_start(video: video));
    // Ekran o'quvchiga doim to'liq nom ("Audio qo'ng'iroq"), qisqa yozuv emas.
    return Semantics(
      button: true,
      enabled: !busy,
      label: full,
      onTap: onPressed,
      excludeSemantics: true,
      child: WideButton(
        key: ValueKey(video ? 'order-call-video' : 'order-call-audio'),
        label: label,
        icon: video ? AppIcons.video : AppIcons.call,
        kind: WideButtonKind.secondary,
        busy: _starting == video,
        onPressed: onPressed,
      ),
    );
  }

  /// [label] belgi bilan bir qatorga [width] ichida sig'adimi ([WideButton]
  /// ichki chetlari bilan).
  static bool _fits(BuildContext context, String label, double width) {
    final theme = Theme.of(context);
    final style =
        theme.outlinedButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
        theme.textTheme.labelLarge;
    final p = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w + _iconSize + _iconGap + _padding <= width;
  }

  Future<void> _start({required bool video}) async {
    if (_starting != null) return;
    final c = widget.c;
    final o = c.order;
    final room = o.roomId;
    final calls = ref.read(activeCallProvider.notifier);
    final current = ref.read(activeCallProvider);
    // Shu xonadagi qo'ng'iroq davom etmoqda (kapsula holatida) — ekraniga qaytiladi.
    if (current != null && current.session.roomId == room) {
      calls.showScreen();
      return;
    }
    // Boshqa qo'ng'iroq davom etmoqda — yangisi boshlansa, u tugaydi: avval so'raladi.
    if (current != null && !await _confirmEndCurrent()) return;
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final starter = ref.read(callStarterProvider);
    final refusals = ref.read(callRefusalsProvider.notifier);
    final me = ref.read(sessionProvider).user?.id ?? '';
    setState(() => _starting = video);
    try {
      final session = await starter.start(
        roomId: room,
        video: video,
        title: CallStarter.orderCallTitle(serviceTitle: o.serviceTitle, workId: o.workId),
        peerName: c.seller.isNotEmpty ? c.seller : l.ordersCallPeer,
        invite: [o.lawyerUserId],
        me: me,
      );
      // Qo'ng'iroq ekrani ildiz navigatorida; tugagach sahifa yangilanadi.
      unawaited(
        calls.open(session).then((_) {
          if (mounted) widget.onEnded?.call();
        }),
      );
    } catch (e) {
      final failure = CallStartFailure.of(e);
      if (failure == CallStartFailure.refused) refusals.refuse(room);
      if (!mounted) return;
      showSnack(context, switch (failure) {
        CallStartFailure.refused || CallStartFailure.unavailable => l.ordersCallUnavailable,
        CallStartFailure.offline => errorText(context, e),
        CallStartFailure.aborted => '',
        CallStartFailure.failed => l.ordersCallFailed,
      });
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  /// Dumaloq tugma: ikkala tur bo'lsa — tanlov oynasi, bittasi — darhol.
  Future<void> _roundTap({required bool audio, required bool video}) async {
    if (_starting != null) return;
    var pick = video && !audio;
    if (audio && video) {
      final l = AppLocalizations.of(context);
      final chosen = await showSelectSheet<bool>(
        context,
        title: l.ordersCallChoose,
        options: [
          SelectOption(value: false, label: l.ordersCallAudio, icon: AppIcons.call),
          SelectOption(value: true, label: l.ordersCallVideo, icon: AppIcons.video),
        ],
      );
      if (chosen == null || !mounted) return;
      pick = chosen;
    }
    await _start(video: pick);
  }

  /// "Hozirgi qo'ng'iroq tugaydi" — bir vaqtda bitta qo'ng'iroq.
  Future<bool> _confirmEndCurrent() async {
    final l = AppLocalizations.of(context);
    final ok = await showActionSheet<bool>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoPhone,
        title: l.ordersCallEndCurrentTitle,
        lead: l.ordersCallEndCurrentText,
        confirmLabel: l.ordersCallEndCurrentConfirm,
        onConfirm: () => Navigator.of(sheet).pop(true),
        cancelLabel: l.ordersKeep,
        onCancel: () => Navigator.of(sheet).pop(false),
      ),
    );
    return ok == true;
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/seller_lock_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_call_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

/// Buyurtmadan mijozga qo'ng'iroq — ish kartasining pastida, chat tugmasidan
/// keyin: ikkita och ko'k tugma "Audio" · "Video" (ruxsat etilgan turlar;
/// bittasi bo'lsa — to'liq enli). Bosilganda `POST /secure-chats/{room}/calls`
/// (mijoz taklif qilinadi) va qo'ng'iroq ekrani ochiladi (chaqiruvchi).
///
/// - Boshqa qo'ng'iroq davom etayotgan bo'lsa — avval pastki oynada so'raladi
///   (bir vaqtda bitta qo'ng'iroq); o'sha chatdagi qo'ng'iroq — ekraniga qaytiladi.
/// - 403 — shu buyurtmada tugmalar yashiriladi (sababi qisqa xabarda); xona
///   umumiy ro'yxatga ham yoziladi ([callRefusalsProvider]) — chatda ham
///   tugma yo'q. Chatda (yoki boshqa joyda) rad etilgan xona — bu yerda ham.
/// - Buyurtma tasdiqlanmagan — tugmalar o'rnida qulf izohi.
///
/// Ko'rinishi — [OrderCalls.viewOf] (karta qo'shish-qo'shmasligini o'zi
/// hal qiladi — [shows]). Web: `components/marketplace/order/OrderActions.tsx`.
class OrderCallButtons extends ConsumerStatefulWidget {
  const OrderCallButtons({super.key, required this.order, this.onChat, this.chatPrimary = false, this.round = false});

  final SellerOrder order;

  /// Dumaloq bitta tugma (2026-11-28, buyurtma sahifasining pastki paneli — egasi namunasi): ikkala tur bo'lsa —
  /// tanlov oynasi (Audio / Video), bittasi bo'lsa — darhol o'sha. Qo'ng'iroq mumkin bo'lmasa — hech narsa.
  final bool round;

  /// Chat ham ochiq bo'lsa (2026-11-27, dizayn tahlili A3): Chat · Audio · Video
  /// bitta qatorda — uch teng ixcham tugma (belgi ustida, nom ostida). null —
  /// faqat qo'ng'iroqlar (avvalgidek).
  final VoidCallback? onChat;

  /// Pastda yopishgan asosiy amal yo'q — chat to'liq ko'k (navbat sizda).
  final bool chatPrimary;

  /// [o] uchun qaysi ko'rinish (rad etilganlar va xabarlar qulfi bilan).
  static OrderCallView viewOf(WidgetRef ref, SellerOrder o) {
    final room = o.roomId;
    final refused =
        ref.watch(orderCallRefusalsProvider.select((s) => s.contains(o.id))) ||
        ref.watch(callRefusalsProvider.select((r) => room.isNotEmpty && r.contains(room)));
    final locked = ref.watch(sessionProvider.select((s) => sellerChatsLock(s) != null));
    return OrderCalls.viewOf(o, refused: refused, chatLocked: locked);
  }

  /// Kartada joy oladimi.
  static bool shows(WidgetRef ref, SellerOrder o) => viewOf(ref, o) != OrderCallView.none;

  @override
  ConsumerState<OrderCallButtons> createState() => _OrderCallButtonsState();
}

class _OrderCallButtonsState extends ConsumerState<OrderCallButtons> {
  /// Ulanayotgan tur: `audio`, `video` yoki null.
  String? _busy;

  Future<void> _start({required bool video}) async {
    if (_busy != null) return;
    final l = AppLocalizations.of(context);
    final o = widget.order;
    final active = ref.read(activeCallProvider);
    if (active != null) {
      // O'sha chatdagi qo'ng'iroq — ekraniga qaytiladi.
      if (active.session.roomId == o.roomId) {
        ref.read(activeCallProvider.notifier).showScreen();
        return;
      }
      // Bir vaqtda bitta qo'ng'iroq: yangisi boshlansa, hozirgisi tugaydi.
      final ok = await showActionSheet<bool>(
        context,
        builder: (ctx) => ActionSheet(
          icon: AppIcons.duoPhone,
          title: l.sellerOrdersCallEndTitle,
          lead: l.sellerOrdersCallEndText,
          confirmLabel: l.sellerOrdersCallEndConfirm,
          onConfirm: () => Navigator.of(ctx).pop(true),
          cancelLabel: l.commonBack,
          onCancel: () => Navigator.of(ctx).pop(false),
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = video ? 'video' : 'audio');
    try {
      final name = personName(o.clientName);
      final session = await ref
          .read(orderCallStarterProvider)
          .start(o, video: video, title: name.isNotEmpty ? name : o.title);
      if (!mounted) return;
      if (!session.canJoin) {
        showSnack(context, l.sellerOrdersCallFailed);
        return;
      }
      unawaited(openCall(ref, session));
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isForbidden) {
        // Server bu buyurtmada qo'ng'iroqni rad etdi — tugmalar yashiriladi
        // (shu xona chatida ham).
        ref.read(orderCallRefusalsProvider.notifier).refuse(o.id);
        if (o.roomId.isNotEmpty) ref.read(callRefusalsProvider.notifier).refuse(o.roomId);
        showSnack(context, workRefusalText(context, e, l.sellerOrdersCallRefused));
        return;
      }
      if (!e.isAborted) showSnack(context, l.sellerOrdersCallFailed);
    } catch (_) {
      if (mounted) showSnack(context, l.sellerOrdersCallFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// Dumaloq tugma: ikkala tur bo'lsa — tanlov oynasi, bittasi — darhol.
  Future<void> _roundTap({required bool audio, required bool video}) async {
    if (_busy != null) return;
    var pick = video && !audio;
    if (audio && video) {
      final l = AppLocalizations.of(context);
      final chosen = await showSelectSheet<bool>(
        context,
        title: l.ordersCallChoose,
        options: [
          SelectOption(value: false, label: l.sellerOrdersCallAudio, icon: AppIcons.call),
          SelectOption(value: true, label: l.sellerOrdersCallVideo, icon: AppIcons.video),
        ],
      );
      if (chosen == null || !mounted) return;
      pick = chosen;
    }
    await _start(video: pick);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = widget.order;
    switch (OrderCallButtons.viewOf(ref, o)) {
      case OrderCallView.none:
        return const SizedBox.shrink();
      case OrderCallView.notYet when widget.round:
        return const SizedBox.shrink();
      case OrderCallView.notYet:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: TintedGlyph(icon: AppIcons.lock, size: 16, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.sellerOrdersCallNotYet,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
              ),
            ),
          ],
        );
      case OrderCallView.buttons:
        break;
    }
    final f = o.callFlags;
    if (widget.round) {
      return RoundCallButton(
        key: const ValueKey('order-call-round'),
        tooltip: l.ordersCallRound,
        busy: _busy != null,
        onPressed: () => unawaited(_roundTap(audio: f.audio, video: f.video)),
      );
    }
    Widget button({required bool video}) => Semantics(
      label: video ? l.sellerOrdersCallVideoHint : l.sellerOrdersCallAudioHint,
      child: WideButton(
        label: video ? l.sellerOrdersCallVideo : l.sellerOrdersCallAudio,
        icon: video ? AppIcons.video : AppIcons.call,
        kind: WideButtonKind.tonal,
        busy: _busy == (video ? 'video' : 'audio'),
        onPressed: _busy == null ? () => _start(video: video) : null,
      ),
    );
    final chat = widget.onChat;
    if (chat != null) {
      return _CommRow(
        actions: [
          (
            key: 'order-comm-chat',
            label: l.sellerOrdersCommChat,
            icon: AppIcons.chat,
            primary: widget.chatPrimary,
            busy: false,
            onTap: chat,
            hint: l.sellerWorkOpenChat,
          ),
          if (f.audio)
            (
              key: 'order-comm-audio',
              label: l.sellerOrdersCallAudio,
              icon: AppIcons.call,
              primary: false,
              busy: _busy == 'audio',
              onTap: _busy == null ? () => _start(video: false) : null,
              hint: l.sellerOrdersCallAudioHint,
            ),
          if (f.video)
            (
              key: 'order-comm-video',
              label: l.sellerOrdersCallVideo,
              icon: AppIcons.video,
              primary: false,
              busy: _busy == 'video',
              onTap: _busy == null ? () => _start(video: true) : null,
              hint: l.sellerOrdersCallVideoHint,
            ),
        ],
      );
    }
    final buttons = [if (f.audio) button(video: false), if (f.video) button(video: true)];
    if (buttons.length == 1) return buttons.first;
    // Yonma-yon — nomlar yarim enga sig'sa; sig'masa (tor ekran, katta matn) — ustma-ust.
    final labels = [l.sellerOrdersCallAudio, l.sellerOrdersCallVideo];
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ?? theme.textTheme.labelLarge;
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        var widest = 0.0;
        for (final s in labels) {
          final p = TextPainter(
            text: TextSpan(text: s, style: style),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          if (p.width > widest) widest = p.width;
          p.dispose();
        }
        // Tugma ichki chetlari (20 + 20) va zaxira.
        if (widest + 48 > (c.maxWidth - _gap) / 2) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buttons[0],
              const SizedBox(height: _gap),
              buttons[1],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: buttons[0]),
            const SizedBox(width: _gap),
            Expanded(child: buttons[1]),
          ],
        );
      },
    );
  }

  static const _gap = 10.0;
}

typedef _CommAction = ({
  String key,
  String label,
  IconData icon,
  bool primary,
  bool busy,
  VoidCallback? onTap,
  String hint,
});

/// Chat · Audio · Video — teng enli ixcham tugmalar (belgi ustida, nom
/// ostida, ≥ 64 pt). Nom sig'masa shrift biroz kichrayadi, bo'linmaydi.
class _CommRow extends StatelessWidget {
  const _CommRow({required this.actions});

  final List<_CommAction> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final tonalBg = dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.08);
    final tonalFg = dark ? cs.onPrimaryContainer : cs.primary;
    Widget tile(_CommAction a) {
      final fg = a.primary ? cs.onPrimary : tonalFg;
      return Semantics(
        button: true,
        enabled: a.onTap != null,
        label: a.hint,
        excludeSemantics: true,
        child: Material(
          key: ValueKey(a.key),
          color: a.primary ? cs.primary : tonalBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: a.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    a.busy
                        ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                        : Icon(a.icon, size: 22, color: fg),
                    const SizedBox(height: 6),
                    FitText(
                      a.label,
                      textAlign: TextAlign.center,
                      minScale: 0.6,
                      style: theme.textTheme.labelLarge!.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Hamma tugmada bitta tuzilma (belgi va bir qatorli nom) — balandliklar teng.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: tile(a))],
      ],
    );
  }
}

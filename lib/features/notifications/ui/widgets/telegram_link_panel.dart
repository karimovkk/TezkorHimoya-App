import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import '../../logic/telegram_link_controller.dart';
import 'notification_pref_tile.dart';

/// Kanallar guruhidagi Telegram qatori. Ulangan (yoki holati noma'lum) —
/// odatdagi kalit; ulanmagani aniq bo'lsa kalit o'rnida «Ulash» tugmasi
/// (ulanmagan Telegram'ga xabar yetmaydi). Tugma nom yoniga sig'masa — nom
/// ostida o'ng tomonda (tor ekran, katta matn): hech narsa kesilmaydi.
class TelegramChannelRow extends ConsumerWidget {
  const TelegramChannelRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onToggle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;

  /// Sozlamadagi qiymat (kalit uchun).
  final bool value;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final linked = ref.watch(sessionProvider.select((s) => telegramLinkedOf(s.user)));
    final seller = ref.watch(sessionProvider.select((s) => s.user?.isSeller ?? false));
    final link = ref.watch(telegramLinkProvider);
    final notLinked = linked == false;
    final subtitle = switch (linked) {
      true => l.notificationsTgLinkedBadge,
      false => seller ? l.notificationsTgHintSeller : l.notificationsTgHintClient,
      null => null,
    };

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, color: cs.onSurface),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
        ],
      ],
    );

    if (!notLinked) {
      return NotificationPrefTile(
        icon: icon,
        iconColor: iconColor,
        title: title,
        subtitle: subtitle,
        value: value,
        onToggle: onToggle,
      );
    }

    final button = _ConnectButton(
      label: l.notificationsTgConnect,
      busy: link.busy,
      onPressed: link.busy || link.link != null ? null : () => _connect(context, ref),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: LayoutBuilder(
        builder: (context, box) {
          // Tugma nom yoniga sig'adimi: nomning eng uzun so'zi ham to'liq qolishi kerak.
          final scaler = MediaQuery.textScalerOf(context);
          final titlePainter = TextPainter(
            text: TextSpan(
              text: title,
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          // Tugma yozuvi temadagi uslubda (FilledButton), ichki joy 20 + 20, zaxira 8.
          final buttonStyle =
              theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ?? theme.textTheme.labelLarge;
          final buttonPainter = TextPainter(
            text: TextSpan(text: l.notificationsTgConnect, style: buttonStyle),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final buttonWidth = buttonPainter.width + 48;
          final side = box.maxWidth - 38 - 14 - 8;
          final inline = titlePainter.width + buttonWidth <= side;
          titlePainter.dispose();
          buttonPainter.dispose();
          final head = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, size: 38, color: iconColor),
              const SizedBox(width: 14),
              Expanded(child: texts),
              if (inline) ...[const SizedBox(width: 8), button],
            ],
          );
          if (inline) return head;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              const SizedBox(height: 10),
              Align(alignment: AlignmentDirectional.centerEnd, child: button),
            ],
          );
        },
      ),
    );
  }
}

/// «Ulash» — ixcham ko'k tugma (bosiladigan joy ≥ 48 pt).
class _ConnectButton extends StatelessWidget {
  const _ConnectButton({required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      onPressed: onPressed,
      child: busy
          ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: cs.onPrimary))
          : Text(label, maxLines: 1, softWrap: false),
    );
  }
}

/// «Ulash» bosildi: havola so'raladi; kelsa — Telegram darhol ochiladi.
Future<void> _connect(BuildContext context, WidgetRef ref) async {
  final ctrl = ref.read(telegramLinkProvider.notifier);
  await ctrl.start();
  final url = ref.read(telegramLinkProvider).link?.url ?? '';
  if (url.isEmpty) return;
  final opened = await Links.openTelegram(url);
  if (opened) ctrl.markOpened();
}

/// Telegram'ni ulash jarayoni (kanallar guruhi ostida): berilgan havola —
/// «Telegram'ni ochish», nusxa olish, boshqa qurilma izohi, qolgan vaqt va
/// kutish holati; muddati tugagan — «Yangi havola olish»; havola so'rovi
/// xatosi va 429 kutishi. Ulangan hisobda — «Boshqa Telegram hisobini ulash».
/// Havola yo'q va xato bo'lmasa — hech narsa chizilmaydi.
///
/// Sanoq faqat havola ko'rinib turganda (soniyada bir marta) yuradi; ilovaga
/// qaytilganda (Telegram'dan) `/auth/me` darhol tekshiriladi.
class TelegramLinkPanel extends ConsumerStatefulWidget {
  const TelegramLinkPanel({super.key});

  @override
  ConsumerState<TelegramLinkPanel> createState() => _TelegramLinkPanelState();
}

class _TelegramLinkPanelState extends ConsumerState<TelegramLinkPanel> with WidgetsBindingObserver {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(telegramLinkProvider.notifier).resumed();
  }

  /// Soniya sanog'i faqat kerak bo'lganda: havola amal qilayotgan yoki 429 kutishi.
  void _syncTick(TelegramLinkState s, DateTime now) {
    final wait = s.waitUntil;
    final need = (s.link != null && !s.link!.expiredAt(now)) || (wait != null && now.isBefore(wait));
    if (need && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!need) {
      _tick?.cancel();
      _tick = null;
    }
  }

  Future<void> _open(String url) async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(telegramLinkProvider.notifier);
    final opened = await Links.openTelegram(url);
    if (opened) {
      ctrl.markOpened();
    } else if (mounted) {
      showSnack(context, l.notificationsTgOpenFailed);
    }
  }

  Future<void> _copy(String url) async {
    final l = AppLocalizations.of(context);
    ref.read(telegramLinkProvider.notifier).markOpened();
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showSnack(context, l.notificationsTgCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    ref.listen<int>(telegramLinkProvider.select((s) => s.linkedSeq), (prev, next) {
      if (prev != null && next > prev) showSnack(context, l.notificationsTgLinkedMsg);
    });
    final s = ref.watch(telegramLinkProvider);
    final linked = ref.watch(sessionProvider.select((st) => telegramLinkedOf(st.user)));
    final now = ref.watch(telegramLinkClockProvider)();
    _syncTick(s, now);
    final ctrl = ref.read(telegramLinkProvider.notifier);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final link = s.link;
    final wait = s.waitUntil;
    final waitLeft = wait == null ? 0 : wait.difference(now).inSeconds;
    final error = s.error;

    final notes = <Widget>[
      if (error != null) ...[
        const SizedBox(height: 10),
        Text(telegramLinkErrorText(context, error), style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
      ],
      if (waitLeft > 0) ...[
        const SizedBox(height: 8),
        Text(l.notificationsTgRetryIn(formatCountdown(waitLeft)), style: muted),
      ],
    ];

    if (link == null) {
      // Ulangan hisob: boshqa Telegram hisobiga o'tkazish (web «relink»). Holati noma'lum
      // (`/auth/me` aytmaydi) — web kabi «Telegram'ni ulash» (kalit o'z joyida qoladi).
      if (linked != false) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: s.busy || waitLeft > 0 ? null : () => _connect(context, ref),
                icon: s.busy
                    ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(AppIcons.telegram, size: 18),
                label: Text(linked == true ? l.notificationsTgRelink : l.notificationsTgConnectFull),
              ),
            ),
            ...notes,
          ],
        );
      }
      if (notes.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: notes),
      );
    }

    final expired = s.showExpired(now);
    final left = link.expiresAt.difference(now).inSeconds;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: expired ? AppIcons.timerOff : AppIcons.telegram, size: 40, selected: !expired),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expired ? l.notificationsTgExpiredTitle : l.notificationsTgLinkTitle,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      expired
                          ? l.notificationsTgExpiredText
                          : (link.relink ? l.notificationsTgRelinkHint : l.notificationsTgLinkText),
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (expired)
            WideButton(
              label: l.notificationsTgRegenerate,
              icon: AppIcons.refresh,
              busy: s.busy,
              onPressed: s.busy || waitLeft > 0 ? null : () => _connect(context, ref),
            )
          else ...[
            WideButton(label: l.notificationsTgOpen, icon: AppIcons.telegram, onPressed: () => _open(link.url)),
            const SizedBox(height: 8),
            WideButton(
              label: l.notificationsTgCopy,
              icon: AppIcons.copy,
              kind: WideButtonKind.secondary,
              onPressed: () => _copy(link.url),
            ),
            const SizedBox(height: 12),
            Text(l.notificationsTgOtherDevice, style: muted),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(AppIcons.timer, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l.notificationsTgTimeLeft(formatCountdown(left)),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            if (s.waiting) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  // "Harakatni kamaytirish"da aylana o'rnida harakatsiz belgi.
                  SizedBox.square(
                    dimension: 14,
                    child: reduceMotionOf(context)
                        ? Icon(AppIcons.hourglass, size: 14, color: cs.primary)
                        : CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.notificationsTgWaiting, style: muted)),
                ],
              ),
            ],
          ],
          ...notes,
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: ctrl.cancel,
              child: Text(link.relink && !expired ? l.notificationsTgDone : l.notificationsTgCancel),
            ),
          ),
        ],
      ),
    );
  }
}

/// Havola so'rovi xatosi matni (web `startError`): 429 — serverning o'z
/// matni yoki umumiy; 503 — bot ishlamayapti; internet yo'q / 502 — oflayn;
/// rad etilgan (400/403/409 — masalan, boshqa hisobga ulangan) — serverniki.
String telegramLinkErrorText(BuildContext context, Object error) {
  final l = AppLocalizations.of(context);
  if (error is TelegramLinkFailure) return l.notificationsTgErrStart;
  if (error is! ApiError) return l.notificationsTgErrStart;
  if (error.isProviderUnavailable) return l.notificationsTgErrUnavailable;
  if (error.status == 0 || error.status == 502) return l.commonOffline;
  if (error.isRateLimited || const {400, 403, 409}.contains(error.status)) {
    final text = errorText(context, error);
    return text.isNotEmpty ? text : l.notificationsTgErrStart;
  }
  return l.notificationsTgErrStart;
}

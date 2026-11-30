import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_call_ring.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_call_controller.dart';

/// Operator qo'ng'irog'i kartasi (murojaat sahifasi tepasida, web
/// `supchat__ring`): «Kiruvchi qo'ng'iroq», turi (audio / video), yashil
/// «Qo'shilish» (qo'ng'iroqni qabul qilish — yashil, ilova qoidasi) va "×".
/// Qo'shilishda join-token olinadi va qo'ng'iroq ekrani ochiladi
/// ([openCall]); karta o'zi yopiladi. Ilovaga qaytilganda qo'ng'iroq holati
/// qayta tekshiriladi. Karta yo'q bo'lsa — hech narsa chizilmaydi.
class SupportCallRingCard extends ConsumerStatefulWidget {
  const SupportCallRingCard({super.key, required this.ticketId, this.callerName = ''});

  final String ticketId;

  /// Operator ismi (qo'ng'iroq ekrani sarlavhasi uchun); '' — jamoa nomi.
  final String callerName;

  @override
  ConsumerState<SupportCallRingCard> createState() => _SupportCallRingCardState();
}

class _SupportCallRingCardState extends ConsumerState<SupportCallRingCard> with WidgetsBindingObserver {
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(supportCallRingProvider(widget.ticketId).notifier).recheck();
    }
  }

  Future<void> _join(SupportCallRing ring) async {
    final l = AppLocalizations.of(context);
    if (_joining) return;
    setState(() => _joining = true);
    try {
      final title = widget.callerName.isNotEmpty ? widget.callerName : l.supportTeamName;
      final session = await ref.read(supportCallRingProvider(widget.ticketId).notifier).join(title: title);
      if (!mounted) return;
      if (!session.canJoin) {
        showSnack(context, l.supportCallJoinFailed);
        return;
      }
      // Qo'ng'iroq ilova bo'yi yashaydi; sahifa shu yerda qoladi.
      openCall(ref, session);
    } catch (e) {
      if (mounted) showSnack(context, l.supportCallJoinFailed);
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ring = ref.watch(supportCallRingProvider(widget.ticketId));
    final child = ring == null ? const SizedBox(width: double.infinity) : _card(context, ring);
    // "Harakatni kamaytirish"da AnimatedSize yo'q (nol davomiylikda u o'z joylashuvi ichida qayta chiziladi).
    if (reduceMotionOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: child,
    );
  }

  Widget _card(BuildContext context, SupportCallRing ring) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final kind = ring.isVideo ? l.supportCallVideo : l.supportCallAudio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.primary.withValues(alpha: 0.45)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconTile(icon: ring.isVideo ? AppIcons.videoFill : AppIcons.callFill, size: 36, selected: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.supportCallIncoming,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(kind, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l.supportCallDismiss,
                      onPressed: ref.read(supportCallRingProvider(widget.ticketId).notifier).dismiss,
                      icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  // Yorug' yordam chatida — bitta brend ko'ki (yashil faqat
                  // qorong'i qo'ng'iroq ekranlarida).
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _joining ? null : () => _join(ring),
                    icon: _joining
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: cs.onPrimary),
                          )
                        : Icon(ring.isVideo ? AppIcons.videoFill : AppIcons.callFill, size: 20),
                    // Bitta uzun so'z ("Присоединиться") tor ekranda ham bo'linmasin — shrift kichrayadi.
                    label: FitText(
                      l.supportCallJoin,
                      textAlign: TextAlign.center,
                      style:
                          (theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
                                  theme.textTheme.labelLarge!)
                              .copyWith(color: cs.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

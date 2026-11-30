import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/answer_blocks.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_routes.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_state.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_action_card.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_reply_frame.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_text.dart';

/// TH AI javobi: matn, eslatmalar (cheklangan rejim, ba'zi ma'lumot
/// yuklanmadi), takliflar ([LawyerAiActionCard] — qoralama sifatida saqlash
/// faqat tasdiqdan keyin), "Ochish: …" (faqat ruxsat ro'yxatidagi va hisob
/// ocha oladigan sahifa — o'zi hech qachon ochilmaydi), "Asoslangan:"
/// manbalar, pastda "Baholash" (yoki berilgan baho) va "Nusxa olish".
class LawyerAiAnswerView extends ConsumerWidget {
  const LawyerAiAnswerView({
    super.key,
    required this.reply,
    this.saves = const {},
    this.feedback,
    this.entityId = '',
    this.onSave,
    this.onDrafts,
    this.onRate,
  });

  final LawyerAiReply reply;

  /// Takliflarni saqlash holati (taklif id si → natija).
  final Map<String, LawyerAiSave> saves;

  /// Berilgan baho (null — baholanmagan).
  final LawyerAiFeedback? feedback;

  /// Savol bog'langan ish id si ('' — ishsiz). Taklif boshqa ishga tegishli
  /// bo'lsagina kartada "Bog'liq: …" (o'z ishi — sarlavha ostida allaqachon bor).
  final String entityId;

  /// Taklifni saqlash (tasdiqdan keyin); null — saqlab bo'lmaydi.
  final ValueChanged<LawyerAiAction>? onSave;

  /// "Qoralamalarni ko'rish".
  final VoidCallback? onDrafts;

  /// "Baholash" oynasi; null — baholash yo'q.
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final session = ref.watch(sessionProvider);
    String openable(String route) => lawyerAiCanOpen(session, route) ? route : '';
    final nav = reply.navigation;
    final navRoute = nav == null
        ? ''
        : openable(lawyerAiRoute(route: nav.route, pageId: nav.pageId, params: nav.params));
    final sources = [
      for (final s in reply.sources)
        (source: s, route: openable(lawyerAiRoute(route: s.route, pageId: s.type == 'system_page' ? s.id : ''))),
    ];
    final answer = reply.answer.trim();
    final muted = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.45);
    final fb = feedback;

    return LawyerAiReplyFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (reply.limited) ...[_Note(icon: AppIcons.info, text: l.lawyerAiLimited), const SizedBox(height: 10)],
          if (answer.isEmpty) Text(l.lawyerAiEmptyAnswer, style: muted) else LawyerAiText(answer),
          if (answer.isNotEmpty) ...[const SizedBox(height: 10), const LawyerAiMadeLabel()],
          if (reply.partial) ...[const SizedBox(height: 10), _Note(icon: AppIcons.warning, text: l.lawyerAiPartial)],
          for (final a in reply.actions) ...[
            const SizedBox(height: 12),
            LawyerAiActionCard(
              key: ValueKey('action-${a.id}'),
              action: a,
              save: saves[a.id],
              related: a.entityId.isNotEmpty && a.entityId != entityId
                  ? LawyerAiLabels.entityType(l, a.entityType)
                  : '',
              openRoute: openable(lawyerAiRoute(route: a.route)),
              onSave: onSave == null ? null : () => onSave!(a),
              onDrafts: onDrafts ?? () {},
            ),
          ],
          if (navRoute.isNotEmpty) ...[
            const SizedBox(height: 14),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                style: AppButton.tonalStyle(
                  context,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: () => openRoute(context, navRoute),
                icon: const Icon(AppIcons.arrowUpRight, size: 18),
                label: Text(
                  nav!.title.isEmpty ? l.commonOpen : l.lawyerAiOpenTo(serverText(context, nav.title)),
                  textAlign: TextAlign.start,
                ),
              ),
            ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
            const SizedBox(height: 10),
            Text(l.lawyerAiBasedOn, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 2),
            for (final s in sources) _SourceRow(title: s.source.title, route: s.route),
          ],
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: onRate == null
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: fb == null ? cs.onSurfaceVariant : cs.onSurface,
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: onRate,
                          icon: Icon(
                            fb == null ? AppIcons.star : AppIcons.starFill,
                            size: 18,
                            color: fb == null ? null : AppColors.rating(cs),
                          ),
                          label: Text(fb == null ? l.lawyerAiRate : l.lawyerAiRated(fb.rating)),
                        ),
                      ),
              ),
              IconButton(
                tooltip: l.commonCopy,
                style: IconButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
                icon: const Icon(AppIcons.copy, size: 19),
                onPressed: () => _copy(context, answer.isEmpty ? l.lawyerAiEmptyAnswer : answerPlain(answer)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _copy(BuildContext context, String text) async {
    final copied = AppLocalizations.of(context).commonCopied;
    // Ekrandagidek — ilova yozuvida.
    final plain = serverText(context, text);
    await HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: plain));
    if (context.mounted) showSnack(context, copied);
  }
}

/// "AI tayyorlagan" belgisi (kichik, kulrang): javob va qoralama matni AI'niki
/// — yakuniy yuridik qaror emas.
class LawyerAiMadeLabel extends StatelessWidget {
  const LawyerAiMadeLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Icon(AppIcons.aiFill, size: 14, color: cs.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            AppLocalizations.of(context).lawyerAiAiMade,
            style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Kichik eslatma qatori (kulrang): belgi va matn.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FitText(text, minScale: 0.6, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// "Asoslangan:" manbasi: ilova ocha oladigan sahifa bo'lsa — bosiladigan
/// qator (≥ 48 pt, "↗"), aks holda oddiy matn.
class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.title, required this.route});

  final String title;
  final String route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final open = route.isNotEmpty;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: open ? 48 : 36),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(open ? AppIcons.link : AppIcons.document, size: 16, color: open ? cs.primary : cs.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                serverText(context, title),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: open ? cs.primary : cs.onSurface,
                  fontWeight: open ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (open) ...[const SizedBox(width: 8), Icon(AppIcons.arrowUpRight, size: 16, color: cs.primary)],
          ],
        ),
      ),
    );
    if (!open) return row;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => openRoute(context, route), child: row),
    );
  }
}

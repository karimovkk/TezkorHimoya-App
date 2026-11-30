import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_contract.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/agent_answer_kind.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/agent_markdown.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/source_title.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_answer_card.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_contract_tile.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_label_view.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_markdown_view.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_sources_view.dart';

/// AI javobi: avatar sarlavhasi ostida karta — matn, manbalar, shartnomalar,
/// amallar ("Qayta urinish", "Hujjat so'rovi") va pastda "AI yaratgan"
/// belgisi bilan "Nusxa olish".
class AiAnswerView extends StatelessWidget {
  const AiAnswerView({
    super.key,
    required this.content,
    required this.sources,
    required this.contracts,
    required this.interactive,
    required this.onAsk,
    required this.onRetry,
    required this.loadContract,
    this.showDocumentAction = true,
  });

  final String content;
  final List<AiSource> sources;
  final List<AiContract> contracts;

  /// Faqat oxirgi javob: qo'shimcha savollar va "Qayta urinish" faol.
  final bool interactive;
  final ValueChanged<String> onAsk;
  final VoidCallback onRetry;
  final Future<DownloadedFile> Function(AiContract contract) loadContract;

  /// "Hujjat so'rovi yaratish" tugmasi (mehmonda yashirin).
  final bool showDocumentAction;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final kind = classifyAgentAnswer(content);
    final cited = <String, int>{};
    for (var i = 0; i < sources.length; i++) {
      final url = sources[i].url;
      if (url != null && url.trim().isNotEmpty) cited.putIfAbsent(normSourceUrl(url), () => i + 1);
    }
    final body = AiMarkdownView(
      blocks: parseAgentMarkdown(content),
      cited: cited,
      onAsk: interactive ? onAsk : null,
    );
    final tone = kind.canRetry
        ? AppTone.danger
        : kind == AgentAnswerKind.notFound
            ? AppTone.info
            : null;
    final fg = tone?.colors(cs).$2;
    final retry = interactive && kind.canRetry;
    final docAction = kind == AgentAnswerKind.documentRequest && showDocumentAction;
    // "Och" tugma (dizayn tizimi): qorong'i temada ham kontrast yetarli.
    final tonal = AppButton.tonalStyle(
      context,
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
    ).copyWith(textStyle: WidgetStatePropertyAll(theme.textTheme.labelLarge));

    return AiAnswerCard(
      tone: tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tone != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(kind.canRetry ? AppIcons.warning : AppIcons.info, size: 20, color: fg),
                ),
                const SizedBox(width: 10),
                Expanded(child: body),
              ],
            )
          else
            body,
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 4),
            Divider(height: 20, color: cs.outlineVariant.withValues(alpha: 0.7)),
            AiSourcesView(sources: sources, checkedOnly: kind == AgentAnswerKind.notFound),
          ],
          for (final c in contracts)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AiContractTile(contract: c, load: loadContract),
            ),
          if (retry || docAction)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (retry)
                    FilledButton.icon(
                      style: tonal,
                      onPressed: onRetry,
                      icon: const Icon(AppIcons.refresh, size: 18),
                      label: Text(l.commonRetry),
                    ),
                  if (docAction)
                    FilledButton.icon(
                      style: tonal,
                      onPressed: () => context.push(Routes.documents),
                      icon: const Icon(AppIcons.documentAdd, size: 18),
                      label: Text(l.aiCreateDocRequest),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: kind.isNotice ? const SizedBox.shrink() : const AiLabelView()),
              const SizedBox(width: 4),
              IconButton(
                tooltip: l.commonCopy,
                style: IconButton.styleFrom(foregroundColor: fg ?? cs.onSurfaceVariant),
                icon: const Icon(AppIcons.copy, size: 19),
                onPressed: () => _copy(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    final copied = AppLocalizations.of(context).commonCopied;
    // Ekrandagidek — ilova yozuvida.
    final text = serverText(context, mdPlain(content));
    await HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showSnack(context, copied);
  }
}

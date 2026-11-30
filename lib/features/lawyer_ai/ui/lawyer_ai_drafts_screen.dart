import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/answer_blocks.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_drafts_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_labels.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_action_card.dart' show LawyerAiFoldedText;
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_answer_view.dart' show LawyerAiMadeLabel;
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_share.dart';

/// "Qoralamalar" (2026-11-23, web `CopilotDrafts.tsx`): TH AI suhbatida
/// tasdiqlab saqlangan qoralamalar — sahifadagi ish bo'yicha ([entity]; null —
/// hammasi): nomi, turi va sanasi, holati, matni (yig'ilgan — "To'liq
/// ko'rish"), "AI tayyorlagan" va "Nusxa olish". TH AI ustida oddiy sahifa
/// (ildiz navigatorida). To'rt holat: skelet, xato ("Qayta urinish"), bo'sh,
/// ro'yxat; pastga tortib yangilanadi.
class LawyerAiDraftsScreen extends ConsumerWidget {
  const LawyerAiDraftsScreen({super.key, this.entity, this.label = ''});

  /// Ish (null — hamma qoralamalar).
  final LawyerAiEntity? entity;

  /// Ish nomi (sarlavha ostidagi "… uchun qoralamalar").
  final String label;

  /// TH AI sahifasidan ochadi (ildiz navigatorida, menyu ustida).
  static Future<void> open(BuildContext context, {LawyerAiEntity? entity, String label = ''}) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => LawyerAiDraftsScreen(entity: entity, label: label),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = lawyerAiDraftsProvider(entity?.key ?? 'none');
    final value = ref.watch(provider);
    Future<void> refresh() async {
      try {
        await ref.read(provider.notifier).refresh();
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    Widget body;
    if (value.isLoading && !value.hasValue) {
      body = const _Skeleton();
    } else if (value.hasError && !value.hasValue) {
      body = ErrorView(error: value.error, onRetry: () => ref.invalidate(provider));
    } else {
      final items = value.requireValue;
      body = RefreshIndicator.adaptive(
        onRefresh: refresh,
        child: items.isEmpty ? _Empty(entity: entity) : _List(items: items, header: _header(context)),
      );
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.lawyerAiDrafts, maxLines: 1)),
      ),
      body: body,
    );
  }

  String _header(BuildContext context) {
    final l = AppLocalizations.of(context);
    return entity == null || label.isEmpty ? l.lawyerAiDraftsAll : l.lawyerAiDraftsFor(serverText(context, label));
  }
}

class _List extends StatelessWidget {
  const _List({required this.items, required this.header});

  final List<LawyerAiArtifact> items;
  final String header;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottom),
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 2),
            child: Text(header, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          );
        }
        final card = Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _DraftCard(key: ValueKey('draft-${items[i - 1].id}-$i'), draft: items[i - 1]),
        );
        return i <= 6
            ? FadeSlideIn(
                delay: Duration(milliseconds: 40 * i),
                child: card,
              )
            : card;
      },
    );
  }
}

/// Bitta qoralama: belgi, nom, "tur · sana", holat, matn va amallar.
class _DraftCard extends StatefulWidget {
  const _DraftCard({super.key, required this.draft});

  final LawyerAiArtifact draft;

  @override
  State<_DraftCard> createState() => _DraftCardState();
}

class _DraftCardState extends State<_DraftCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = widget.draft;
    final type = d.type.isEmpty ? '' : LawyerAiLabels.actionType(l, d.type);
    final title = d.title.isNotEmpty
        ? serverText(context, d.title)
        : (type.isNotEmpty ? type : l.lawyerAiDraftsUntitled);
    final meta = [if (type.isNotEmpty && type != title) type, formatDateTime(d.at)].where((s) => s.isNotEmpty);
    final long = d.content.length > 260;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: LawyerAiLabels.actionIcon(d.type), size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3)),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(meta.join(' · '), style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      LawyerAiLabels.draftStatus(l, d.status),
                      style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (d.content.isNotEmpty) ...[
            const SizedBox(height: 12),
            LawyerAiFoldedText(text: d.content, folded: long && !_open, lines: 5),
            const SizedBox(height: 10),
            const LawyerAiMadeLabel(),
          ],
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              if (d.content.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => copyLawyerAiText(context, answerPlain(d.content)),
                  icon: const Icon(AppIcons.copy, size: 18),
                  label: Text(l.commonCopy),
                ),
              if (long)
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => setState(() => _open = !_open),
                  icon: Icon(_open ? AppIcons.collapse : AppIcons.expand, size: 18),
                  label: Text(_open ? l.lawyerAiShowLess : l.lawyerAiShowAll),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.entity});

  final LawyerAiEntity? entity;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (c.maxHeight - bottom).clamp(0.0, double.infinity)),
          child: EmptyView(
            icon: AppIcons.duoDocument,
            title: entity == null ? l.lawyerAiDraftsEmpty : l.lawyerAiDraftsEmptyCtx,
            message: l.lawyerAiDraftsEmptyHint,
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    children: [
      const Skeleton(width: 180, height: 14),
      const SizedBox(height: 16),
      for (var i = 0; i < 3; i++) ...[
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Skeleton(width: 36, height: 36, radius: 10),
                  SizedBox(width: 12),
                  Expanded(child: Skeleton(height: 16)),
                ],
              ),
              SizedBox(height: 14),
              Skeleton(height: 12),
              SizedBox(height: 8),
              Skeleton(width: 220, height: 12),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    ],
  );
}

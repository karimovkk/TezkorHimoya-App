import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_source.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_source_tile.dart';

/// Javob ostidagi manbalar: sarlavha va soni, dastlab 4 tasi, qolgani
/// tugma bilan ochiladi (yumshoq kengayib).
class AiSourcesView extends StatefulWidget {
  const AiSourcesView({super.key, required this.sources, this.checkedOnly = false});

  final List<AiSource> sources;

  /// "Aniq modda topilmadi" javobida — "Tekshirilgan hujjatlar".
  final bool checkedOnly;

  @override
  State<AiSourcesView> createState() => _AiSourcesViewState();
}

class _AiSourcesViewState extends State<AiSourcesView> {
  static const _limit = 4;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final sources = widget.sources;
    final shown = _all ? sources : sources.take(_limit).toList();
    final rest = sources.length - shown.length;
    return MotionSize(
      duration: const Duration(milliseconds: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(AppIcons.scales, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(widget.checkedOnly ? l.aiCheckedDocs : l.aiSources, style: theme.textTheme.titleSmall),
              ),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(
                    '${sources.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: dark ? cs.onPrimaryContainer : cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (var i = 0; i < shown.length; i++) AiSourceTile(source: shown[i], number: i + 1),
          if (rest > 0)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                onPressed: () => setState(() => _all = true),
                icon: const Icon(AppIcons.expand, size: 18),
                label: Text(l.aiMoreSources(rest)),
              ),
            ),
        ],
      ),
    );
  }
}

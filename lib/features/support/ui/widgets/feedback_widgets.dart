import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/support/logic/feedback_form.dart';

/// Murojaat turi nomi va izohi (web `kinds.*`).
({String title, String sub, IconData icon}) feedbackKindText(AppLocalizations l, FeedbackKind k) => switch (k) {
  FeedbackKind.bug => (title: l.supportFbKindBug, sub: l.supportFbKindBugSub, icon: AppIcons.warning),
  FeedbackKind.idea => (title: l.supportFbKindIdea, sub: l.supportFbKindIdeaSub, icon: AppIcons.lightbulb),
  FeedbackKind.other => (title: l.supportFbKindOther, sub: l.supportFbKindOtherSub, icon: AppIcons.chatText),
};

/// Bo'lim nomi ilova tilida ([seller] — advokat/yurist menyusidagi nomlar).
String feedbackModuleLabel(AppLocalizations l, String key, {required bool seller}) => switch (key) {
  'dashboard' => l.supportFbModDashboard,
  'sos' => l.supportFbModSos,
  'urgent' => seller ? l.supportFbModUrgentSeller : l.supportFbModUrgent,
  'services' => seller ? l.supportFbModServicesSeller : l.supportFbModServices,
  'lawyers' => l.supportFbModLawyers,
  'ai' => l.supportFbModAi,
  'works' => l.supportFbModWorks,
  'marketplaceOrders' => l.supportFbModOrders,
  'documentRequests' => seller ? l.supportFbModDocRequestsSeller : l.supportFbModDocRequests,
  'messages' => l.supportFbModMessages,
  'support' => l.supportFbModSupport,
  'profile' => l.supportFbModProfile,
  'newOrders' => l.supportFbModNewOrders,
  'cases' => l.supportFbModCases,
  'clients' => l.supportFbModClients,
  'calendar' => l.supportFbModCalendar,
  'tasks' => l.supportFbModTasks,
  'files' => l.supportFbModFiles,
  'organization' => l.supportFbModOrganization,
  'documents' => l.supportFbModDocuments,
  'meetings' => l.supportFbModMeetings,
  _ => key,
};

/// Murojaat turi tanlovi: uchta karta ustma-ust (belgi, nom, izoh, o'ngda
/// tanlov doirasi). Tanlangani — ko'k chegara va och ko'k fon. Har biri ≥ 48 pt.
class FeedbackKindPicker extends StatelessWidget {
  const FeedbackKindPicker({super.key, required this.value, required this.onChanged});

  final FeedbackKind value;

  /// null — o'chirilgan (yuborilmoqda).
  final ValueChanged<FeedbackKind>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.supportFbKind,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, k) in FeedbackKind.values.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _KindCard(kind: k, selected: k == value, onTap: onChanged == null ? null : () => onChanged!(k)),
          ],
        ],
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({required this.kind, required this.selected, required this.onTap});

  final FeedbackKind kind;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final t = feedbackKindText(l, kind);
    final duration = motionDurationOf(context, const Duration(milliseconds: 180));
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
            decoration: BoxDecoration(
              color: selected ? cs.primary.withValues(alpha: 0.08) : (dark ? cs.surfaceContainerLow : cs.surface),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 1.6 : 1),
            ),
            child: Row(
              children: [
                IconTile(icon: t.icon, size: 36, selected: selected),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(t.title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 1),
                      FitText(t.sub, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? AppIcons.radioOn : AppIcons.radioOff,
                  size: 22,
                  color: selected ? cs.primary : cs.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skrinshot maydoni: tanlanmagan — izoh va «Rasm tanlash»; tanlangan —
/// kichik ko'rinish, fayl nomi va «Olib tashlash»; tayyorlanmoqda — aylana.
class FeedbackShotField extends StatelessWidget {
  const FeedbackShotField({
    super.key,
    required this.shot,
    required this.busy,
    required this.error,
    required this.onPick,
    required this.onRemove,
  });

  final FeedbackShot? shot;

  /// Rasm o'qilmoqda / siqilmoqda.
  final bool busy;

  /// Rasmni qabul qilib bo'lmadi ('' — yo'q).
  final String error;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = shot;
    Widget preview;
    if (busy) {
      preview = const SizedBox.square(
        dimension: 44,
        child: Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    } else if (s != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          _bytesOf(s.dataUrl),
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const IconTile(icon: AppIcons.image, size: 44),
        ),
      );
    } else {
      preview = const IconTile(icon: AppIcons.addPhoto, size: 44);
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              preview,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Fayl nomi bitta bo'lak — sig'masa shrift kichrayadi ("…" yo'q).
                    FitText(
                      s != null ? s.name : l.supportFbShotPick,
                      minScale: 0.35,
                      style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      error.isNotEmpty ? error : l.supportFbShotHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: error.isNotEmpty ? cs.error : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: s != null
                ? TextButton.icon(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: onRemove,
                    icon: const Icon(AppIcons.close, size: 18),
                    label: Text(l.supportFbShotRemove),
                  )
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: busy ? null : onPick,
                    icon: const Icon(AppIcons.gallery, size: 18),
                    label: Text(l.supportFbShotChoose),
                  ),
          ),
        ],
      ),
    );
  }

  static final _cache = <String, Uint8List>{};

  /// Data URL baytlari (bir marta ochiladi).
  static Uint8List _bytesOf(String dataUrl) => _cache.putIfAbsent(dataUrl, () {
    if (_cache.length > 4) _cache.clear();
    try {
      return UriData.parse(dataUrl).contentAsBytes();
    } catch (_) {
      return Uint8List(0);
    }
  });
}

/// "Yaxshi murojaat qanday yoziladi": uchta raqamli maslahat.
class FeedbackTips extends StatelessWidget {
  const FeedbackTips({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tips = [l.supportFbTip1, l.supportFbTip2, l.supportFbTip3];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.supportFbTipsTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final (i, tip) in tips.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tip, style: theme.textTheme.bodyMedium?.copyWith(height: 1.35))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

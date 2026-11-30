import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';

/// "Natija" kapsulasining ichi (yakunlangan so'rovda ochiq): advokat xulosasi
/// (och fonda, doim to'liq — xizmat natijasi, oxiridagi tavsiyalar
/// kesilmaydi; sahifa suriladi), keyingi qadam (lampochka qatori) va natija
/// fayllari — bosilsa Bearer bilan yuklanib ochiladi ([onOpen]). Xulosa va
/// keyingi qadam — advokat yozgani, ilova yozuviga o'girilmaydi.
class UrgentResultView extends StatelessWidget {
  const UrgentResultView({super.key, required this.request, required this.onOpen, this.opening, this.enabled = true});

  final UrgentRequest request;
  final ValueChanged<UrgentAttachment> onOpen;

  /// Hozir ochilayotgan fayl (o'sha qatorda aylana).
  final UrgentAttachment? opening;

  /// false — boshqa amal bajarilmoqda (fayllar vaqtincha bosilmaydi).
  final bool enabled;

  /// Kapsula kerakmi: xulosa, keyingi qadam yoki fayl bor.
  static bool shows(UrgentRequest r) =>
      r.resultSummary.isNotEmpty || r.resultFiles.isNotEmpty || r.nextAction.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = request;
    final summary = r.resultSummary;
    final items = <Widget>[
      if (summary.isNotEmpty)
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(summary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
          ),
        ),
      if (r.nextAction.isNotEmpty) StateBar(icon: AppIcons.lightbulb, title: l.urgentNextAction, text: r.nextAction),
      for (final f in r.resultFiles)
        UrgentFileRow(
          file: f,
          busy: UrgentFileRow.same(f, opening),
          onOpen: enabled && opening == null ? () => onOpen(f) : null,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(height: 8), items[i]],
      ],
    );
  }
}

/// Fayl yoki ovozli xabar qatori: tur belgisi (fonsiz), to'liq nom (hech
/// qachon "…" bilan kesilmaydi — "_" dan keyin keyingi qatorga o'tadi, juda
/// uzun bo'lak biroz kichrayadi) va yuklab olish belgisi. Butun qator bitta
/// tugma (≥ 56 pt); ochilayotganda — aylana.
class UrgentFileRow extends StatelessWidget {
  const UrgentFileRow({super.key, required this.file, required this.onOpen, this.busy = false, this.voice = false});

  final UrgentAttachment file;

  /// null — nofaol.
  final VoidCallback? onOpen;
  final bool busy;

  /// Ovozli xabar (mikrofon belgisi, davomiyligi).
  final bool voice;

  static const minHeight = 56.0;

  /// O'sha fayl (yozuv qayta o'qilsa ham — havola va nom bo'yicha).
  static bool same(UrgentAttachment a, UrgentAttachment? b) => b != null && a.url == b.url && a.name == b.name;

  IconData get _icon {
    if (voice) return AppIcons.mic;
    final n = '${file.name} ${file.contentType}'.toLowerCase();
    if (n.contains('pdf')) return AppIcons.filePdf;
    if (n.contains('.doc') || n.contains('word')) return AppIcons.fileDoc;
    if (n.contains('image') || RegExp(r'\.(png|jpe?g|webp|heic)\b').hasMatch(n)) return AppIcons.image;
    return AppIcons.file;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = file.name.isNotEmpty ? file.name : (voice ? l.urgentVoiceMessage : l.commonFile);
    final length = voice && file.durationSeconds > 0 ? formatCountdown(file.durationSeconds) : '';
    final enabled = onOpen != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [name, if (length.isNotEmpty) length].join(', '),
      hint: l.ordersResultDownload,
      excludeSemantics: true,
      child: Material(
        color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onOpen : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
              child: Row(
                children: [
                  IconTile(icon: _icon, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FileName(
                          name: name,
                          style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (length.isNotEmpty)
                          Text(length, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (busy)
                    SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: cs.primary),
                    )
                  else
                    Icon(AppIcons.download, size: 22, color: cs.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fayl nomi to'liq: "_" dan keyin keyingi qatorga o'tishi mumkin (bo'laklar
/// alohida), juda uzun bo'lak sig'masa — uning shrifti biroz kichrayadi.
class _FileName extends StatelessWidget {
  const _FileName({required this.name, required this.style});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = name.split('_');
    return Wrap(
      children: [
        for (var i = 0; i < parts.length; i++) FitText(i < parts.length - 1 ? '${parts[i]}_' : parts[i], style: style),
      ],
    );
  }
}

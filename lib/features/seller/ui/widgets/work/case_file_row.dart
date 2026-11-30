import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_icons.dart';

/// Fayl qatori (advokat ish sahifalari, 2026-11-21): fonsiz belgi, nom,
/// ixtiyoriy izoh va yuklab olish belgisi. Bosilsa fayl Bearer bilan
/// yuklanadi va tizim ilovasida ochiladi (yuklanayotganda — aylana);
/// [download] null qaytarsa — havola backendga tegishli emas.
///
/// Nom hech qachon "…" bilan kesilmaydi va harf o'rtasidan bo'linmaydi
/// ([CaseFileName]). Bosiladigan joy ≥ 48 pt.
class CaseFileRow extends StatefulWidget {
  const CaseFileRow({super.key, required this.name, required this.download, this.icon, this.subtitle = ''});

  final String name;
  final Future<DownloadedFile?> Function() download;

  /// Standart: fayl nomidan (PDF, DOCX, rasm…).
  final IconData? icon;
  final String subtitle;

  /// [name] bir qatorga [maxWidth] da sig'masa — `_`, `-`, `.` dan keyin
  /// qatorlarga bo'linadi (bo'laklar bir qatorga sig'guncha birga qoladi:
  /// "ishonchnoma_" / "shablon.docx"). Matn dvigateli ko'rinmas bo'shliqni
  /// (ZWSP) so'z chegarasi deb o'lchamaydi — shuning uchun haqiqiy qator
  /// ko'chirish. Sig'adigan nom o'zgarmaydi.
  static String breakName(
    String name,
    TextStyle style, {
    required double maxWidth,
    required TextScaler scaler,
    required TextDirection direction,
  }) {
    final parts = RegExp(r'[^_\-.]+[_\-.]*|[_\-.]+').allMatches(name).map((m) => m[0]!).toList();
    if (parts.length < 2 || !maxWidth.isFinite) return name;
    final painter = TextPainter(textDirection: direction, textScaler: scaler, maxLines: 1);
    double width(String s) {
      painter
        ..text = TextSpan(text: s, style: style)
        ..layout();
      return painter.width;
    }

    if (width(name) <= maxWidth) {
      painter.dispose();
      return name;
    }
    final lines = <String>[];
    var line = '';
    for (final p in parts) {
      if (line.isEmpty || width(line + p) <= maxWidth) {
        line += p;
      } else {
        lines.add(line);
        line = p;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    painter.dispose();
    return lines.join('\n');
  }

  @override
  State<CaseFileRow> createState() => _CaseFileRowState();
}

class _CaseFileRowState extends State<CaseFileRow> {
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final file = await widget.download();
      if (!mounted) return;
      if (file == null) {
        showSnack(context, l.sellerWorkFileUnavailable);
        return;
      }
      final ok = await FileOpener.open(file, fallbackName: widget.name.isNotEmpty ? widget.name : 'file');
      if (!ok && mounted) showSnack(context, l.commonOpenFailed);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = widget.name.isNotEmpty ? widget.name : l.commonFile;
    final sub = widget.subtitle;
    return Semantics(
      button: true,
      label: '${l.commonDownload}: $name',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              children: [
                IconTile(icon: widget.icon ?? WorkIcons.file(name), size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CaseFileName(
                        name,
                        style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                      ),
                      if (sub.isNotEmpty)
                        Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox.square(
                  dimension: 24,
                  child: AnimatedSwitcher(
                    duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                    child: _busy
                        ? const Padding(
                            key: ValueKey('busy'),
                            padding: EdgeInsets.all(2),
                            child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round),
                          )
                        : Icon(AppIcons.download, key: const ValueKey('idle'), size: 20, color: cs.onSurfaceVariant),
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

/// Fayl nomi: bir qatorga sig'masa `_`, `-`, `.` dan keyin keyingi qatorga
/// o'tadi ([CaseFileRow.breakName]); bo'lak shunda ham sig'masa (tor ekran,
/// katta matn) shrift biroz kichrayadi ([FitText]). "…" yo'q.
class CaseFileName extends StatelessWidget {
  const CaseFileName(this.name, {super.key, required this.style});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, c) => FitText(
        CaseFileRow.breakName(
          name,
          effective,
          maxWidth: c.maxWidth,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
        ),
        style: effective,
      ),
    );
  }
}

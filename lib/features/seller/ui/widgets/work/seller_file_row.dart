import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Fayl qatori (natija va nazorat ro'yxati dalillari; mijozdagi natija fayli
/// tilida): och fon, fonsiz bir rangli belgi (PDF yoki hujjat), to'liq nom
/// va yuklab olish. Bosilsa fayl Bearer bilan yuklanadi ([download]) va
/// ilovada yoki tizimda ochiladi; yuklanayotganda — aylana. [download] null
/// qaytarsa — havola backendga tegishli emas.
class SellerFileRow extends StatefulWidget {
  const SellerFileRow({super.key, required this.name, required this.download});

  final String name;
  final Future<DownloadedFile?> Function() download;

  @override
  State<SellerFileRow> createState() => _SellerFileRowState();
}

class _SellerFileRowState extends State<SellerFileRow> {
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
    final pdf = name.toLowerCase().endsWith('.pdf');
    return Semantics(
      button: true,
      label: '${l.commonDownload}: $name',
      excludeSemantics: true,
      child: Material(
        color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : _open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
              child: Row(
                children: [
                  IconTile(icon: pdf ? AppIcons.filePdf : AppIcons.fileDoc, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FileName(name: name, style: theme.textTheme.titleSmall!),
                  ),
                  const SizedBox(width: 8),
                  SizedBox.square(
                    dimension: 24,
                    child: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(2),
                            child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round),
                          )
                        : Icon(AppIcons.download, size: 22, color: cs.primary),
                  ),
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
/// Hech narsa kesilmaydi va harf o'rtasidan bo'linmaydi.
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

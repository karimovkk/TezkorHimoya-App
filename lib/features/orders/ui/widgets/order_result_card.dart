import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_result_file.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';

/// Ish natijasi — sahifadagi boshqa qatorlar kabi kapsula ([InfoCapsule]),
/// yakunlangan buyurtmada ochiq turadi: matn (och fonda) va fayllar — bosilsa
/// Bearer bilan yuklab olinib, tizim ilovasida ochiladi.
class OrderResultCard extends ConsumerStatefulWidget {
  const OrderResultCard({super.key, required this.order});

  final MarketOrder order;

  static bool shows(MarketOrder o) => o.resultText.isNotEmpty || o.resultFiles.isNotEmpty;

  @override
  ConsumerState<OrderResultCard> createState() => _OrderResultCardState();
}

class _OrderResultCardState extends ConsumerState<OrderResultCard> {
  final _busy = <int>{};

  Future<void> _download(int index, OrderResultFile f) async {
    final l = AppLocalizations.of(context);
    if (!_busy.add(index)) return;
    setState(() {});
    try {
      final file = await ref.read(orderDetailProvider(widget.order.id).notifier).downloadResult(f);
      if (!mounted) return;
      if (file == null) {
        showSnack(context, l.ordersResultFailed);
        return;
      }
      final ok = await FileOpener.open(file, fallbackName: f.fileName.isNotEmpty ? f.fileName : 'natija');
      if (!ok && mounted) showSnack(context, l.ordersFileOpenFailed);
    } catch (e) {
      if (!mounted) return;
      final detail = e is ApiError && e.isAborted ? '' : errorText(context, e);
      showSnack(context, detail.isEmpty ? l.ordersResultFailed : '${l.ordersResultFailed}\n$detail');
    } finally {
      _busy.remove(index);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = widget.order;
    if (!OrderResultCard.shows(o)) return const SizedBox.shrink();
    final text = o.resultText.length > 4000 ? o.resultText.substring(0, 4000) : o.resultText;
    return InfoCapsule(
      icon: AppIcons.documentDone,
      title: l.ordersResultTitle,
      initiallyOpen: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (text.isNotEmpty)
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
              ),
            ),
          for (var i = 0; i < o.resultFiles.length; i++) ...[
            if (i > 0 || text.isNotEmpty) const SizedBox(height: 8),
            _FileRow(
              file: o.resultFiles[i],
              busy: _busy.contains(i),
              onDownload: o.resultFiles[i].downloadUrl.isEmpty ? null : () => _download(i, o.resultFiles[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// Natija fayli qatori: tur belgisi, nom va yuklab olish.
class _FileRow extends StatelessWidget {
  const _FileRow({required this.file, required this.busy, required this.onDownload});

  final OrderResultFile file;
  final bool busy;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = file.fileName.isNotEmpty ? file.fileName : l.ordersResultFile;
    final pdf = name.toLowerCase().endsWith('.pdf');
    return Material(
      color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onDownload,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
          child: Row(
            children: [
              IconTile(icon: pdf ? AppIcons.filePdf : AppIcons.fileDoc, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: _FileName(name: name, style: theme.textTheme.titleSmall!),
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                IconButton(
                  tooltip: l.ordersResultDownload,
                  icon: Icon(AppIcons.download, color: cs.primary),
                  onPressed: onDownload,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fayl nomi to'liq: "_" dan keyin keyingi qatorga o'tishi mumkin (bo'laklar
/// alohida), juda uzun bo'lak sig'masa — uning shrifti biroz kichrayadi.
/// Hech narsa kesilmaydi va harf o'rtasidan bo'linmaydi; ekran o'quvchi
/// nomni butun o'qiydi.
class _FileName extends StatelessWidget {
  const _FileName({required this.name, required this.style});

  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = name.split('_');
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Wrap(
        children: [
          for (var i = 0; i < parts.length; i++)
            FitText(i < parts.length - 1 ? '${parts[i]}_' : parts[i], style: style),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_choice_card.dart';

/// Ulashish ko'rinishi.
enum ScanShareFormat { pdf, images }

/// "Ulashish" (CamScanner'dagidek, 2026-11-24): tepada belgi va sarlavha, ikki
/// karta — «PDF fayl» (bitta fayl va hajmi) yoki «Rasmlar (JPG)» (sahifalar
/// soni), pastda bitta asosiy «Ulashish». Standart — PDF. Natija: tanlangani
/// yoki null (yopildi).
Future<ScanShareFormat?> showScanShareSheet(BuildContext context, {required int pages, required String size}) =>
    showActionSheet<ScanShareFormat>(
      context,
      builder: (_) => ScanShareSheet(pages: pages, size: size),
    );

class ScanShareSheet extends StatefulWidget {
  const ScanShareSheet({super.key, required this.pages, required this.size});

  final int pages;

  /// PDF hajmi (taxminan, "1.8 MB").
  final String size;

  @override
  State<ScanShareSheet> createState() => _ScanShareSheetState();
}

class _ScanShareSheetState extends State<ScanShareSheet> {
  var _format = ScanShareFormat.pdf;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.duoDocument,
      title: l.scannerShare,
      lead: l.scannerShareLead,
      confirmLabel: l.scannerShare,
      onConfirm: () => Navigator.of(context).pop(_format),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        ScanChoiceCard(
          icon: AppIcons.filePdf,
          title: l.scannerSharePdf,
          subtitle: l.scannerSharePdfHint(widget.size),
          selected: _format == ScanShareFormat.pdf,
          onTap: () => setState(() => _format = ScanShareFormat.pdf),
        ),
        const SizedBox(height: 10),
        ScanChoiceCard(
          icon: AppIcons.gallery,
          title: l.scannerShareImages,
          subtitle: l.scannerShareImagesHint(widget.pages),
          selected: _format == ScanShareFormat.images,
          onTap: () => setState(() => _format = ScanShareFormat.images),
        ),
      ],
    );
  }
}

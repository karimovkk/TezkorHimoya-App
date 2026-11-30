import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_choice_card.dart';

/// Sahifa qayerdan qo'shiladi.
enum ScanAddSource { camera, gallery }

/// "Sahifa qo'shish" (iPhone — kamera yoki galereya, 2026-11-24): tepada
/// belgi va sarlavha, ikki amal kartasi (bosilgani darhol tanlanadi) va
/// "Orqaga". Natija: tanlangani yoki null.
Future<ScanAddSource?> showScanAddSheet(BuildContext context) =>
    showActionSheet<ScanAddSource>(context, builder: (_) => const ScanAddSheet());

class ScanAddSheet extends StatelessWidget {
  const ScanAddSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final safe = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + safe),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: IconBadge(icon: AppIcons.duoDocument, size: 64)),
          const SizedBox(height: 8),
          SheetTitle(l.scannerAddPage, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          ScanChoiceCard(
            icon: AppIcons.camera,
            title: l.scannerAddCamera,
            subtitle: l.scannerAddCameraHint,
            onTap: () => Navigator.of(context).pop(ScanAddSource.camera),
          ),
          const SizedBox(height: 10),
          ScanChoiceCard(
            icon: AppIcons.gallery,
            title: l.scannerAddGallery,
            subtitle: l.scannerAddGalleryHint,
            onTap: () => Navigator.of(context).pop(ScanAddSource.gallery),
          ),
          const SizedBox(height: 18),
          WideButton(label: l.commonBack, kind: WideButtonKind.secondary, onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}

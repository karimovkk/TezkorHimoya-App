import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

/// Rasmni ilova ichida to'liq ekranda ko'rish (qorong'i fon, yaqinlashtirish
/// bilan). Rasm Bearer bilan yuklangan baytlardan yoki qurilmadagi fayldan keladi.
/// Ildiz navigatorida `fullscreenDialog` sahifa sifatida ochiladi ("×" — yopish);
/// fayl nomi "…" bilan kesilmaydi (2 qatorgacha, kerak bo'lsa kichrayadi).
class ChatImageViewer extends StatelessWidget {
  const ChatImageViewer({super.key, required this.image, required this.title, this.onDownload});

  final ImageProvider image;
  final String title;

  /// Tizim ilovasida ochish / saqlash.
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Rasm temadan qat'i nazar qorong'i fonda ko'rsatiladi.
    return Theme(
      data: AppTheme.dark(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: LineFitText(
              title,
              maxLines: 2,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            actions: [
              if (onDownload != null)
                IconButton(tooltip: l.chatAttachDownload, onPressed: onDownload, icon: const Icon(AppIcons.download)),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              maxScale: 5,
              child: Image(
                image: image,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(AppIcons.brokenImage, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

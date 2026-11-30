import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_fact_list.dart';

/// "Xizmat haqida batafsil" — pastdan chiqadigan oyna: xizmat nomi, katalog
/// tavsifi (pasport, ilova yozuvida), format va kim bajarishi, mutaxassis
/// sahifasida — uning shu xizmatga izohi (o'zi yozgan matn, o'girilmaydi).
///
/// Oyna balandligi — mazmuniga qarab (bo'sh joy qolmaydi); uzun matn ekranning
/// 90 % idan oshsa, ichida suriladi.
class ServiceAboutSheet extends StatelessWidget {
  const ServiceAboutSheet({super.key, required this.title, this.passport, this.sellerNote = ''});

  /// Xizmat nomi (tayyor — `serverText` bilan).
  final String title;
  final ServicePassport? passport;
  final String sellerNote;

  /// Oynani ochadi (pastdan; tortib yopiladi).
  static Future<void> show(
    BuildContext context, {
    required String title,
    ServicePassport? passport,
    String sellerNote = '',
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      child: ServiceAboutSheet(title: title, passport: passport, sellerNote: sellerNote),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = passport;
    // Xom kod ko'rinmaydi (GM, 2026-11-23): ma'lum tur — nomi bilan ("multi" —
    // "Bir nechta mutaxassis"), noma'lum kod — qator yashirinadi.
    final executors = passportExecutorsLabel(l, p?.executorTypes ?? const []);
    final facts = <(String, String)>[
      if (passportFormatLabel(l, p?.format ?? '') case final f when f.isNotEmpty) (l.lawyersServiceFormat, f),
      if (executors.isNotEmpty) (l.lawyersServiceExecutor, executors),
    ];
    final description = serverText(context, p?.description);
    final body = theme.textTheme.bodyMedium?.copyWith(height: 1.5);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.lawyersServiceAboutTitle,
            style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3)),
          ),
          if (description.isNotEmpty) ...[const SizedBox(height: 12), Text(description, style: body)],
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
            const SizedBox(height: 8),
            ServiceFactList(facts: facts),
          ],
          if (sellerNote.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
            const SizedBox(height: 14),
            Text(l.lawyersServiceSellerNote, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(sellerNote, style: body),
          ],
        ],
      ),
    );
  }
}

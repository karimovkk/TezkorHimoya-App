import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/account_deletion.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';

/// "Huquqiy va maxfiylik" guruhi: huquqiy hujjatlar va "Mening
/// ma'lumotlarim".
///
/// Backendda o'z-o'zidan eksport endpointi hali yo'q: yuklab olish "hali
/// mavjud emas" deb ko'rsatiladi. "Hisobni o'chirish" (2026-11-18 da olib
/// tashlangan, 2026-11-27 da egasi talabi bilan qaytgan — App Store) —
/// tushuntirish oynasi, so'ng web sahifasi ([showAccountDeletionSheet]).
class LegalDataGroup extends StatelessWidget {
  const LegalDataGroup({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    // 2026-11-28 (egasi namunasi): sarlavhasiz, chiziqli belgilar; "yuklab olish" — bitta kulrang qator (bosilmaydi),
    // «Hisobni o'chirish» — qizil, izohi oynaning o'zida (advokat profilidagidek).
    return MenuGroup(
      line: true,
      children: [
        MenuTile(
          icon: AppIcons.policy,
          line: true,
          title: l.profileMenuLegal,
          onTap: () => context.push(Routes.settingsLegal),
        ),
        MenuTile(
          key: const ValueKey('profile-data-download'),
          icon: AppIcons.download,
          line: true,
          color: cs.onSurfaceVariant,
          title: l.profileDataDownloadTitle,
          subtitle: l.profileDataSoon,
        ),
        MenuTile(
          key: const ValueKey('profile-delete-account'),
          icon: AppIcons.delete,
          line: true,
          title: l.profileDataDeleteButton,
          destructive: true,
          onTap: () => showAccountDeletionSheet(context),
        ),
      ],
    );
  }
}

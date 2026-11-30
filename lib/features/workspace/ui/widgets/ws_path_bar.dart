import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Yo'l bitta bo'lagi: papka id'si ('' — eng yuqori daraja) va nomi.
typedef WsCrumb = ({String id, String name});

/// Joylashuv — joriy papkaning ota papkalari: "Fayllar › Sud ishlari ›"
/// (joriy papka nomi sahifa sarlavhasida). Hamma bo'lak to'liq ko'rinadi:
/// sig'masa keyingi qatorga o'tadi (gorizontal surish yo'q — chetda yarim
/// kesilgan bo'lak qolmaydi), juda uzun nom o'zi ham qatorlarga bo'linadi.
/// Nomlar "…" bilan kesilmaydi; bo'lak bosilsa — o'sha papka. Har bo'lak
/// bosiladigan joyi 48 pt.
class WsPathBar extends StatelessWidget {
  const WsPathBar({super.key, required this.crumbs, required this.onTap});

  final List<WsCrumb> crumbs;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final link = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final style = theme.textTheme.labelLarge!.copyWith(color: link, fontWeight: FontWeight.w600);
    return Semantics(
      container: true,
      label: l.workspacePathLabel,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final c in crumbs)
              // Bo'lak va undan keyingi "›" birga ko'chadi — qator boshida
              // yolg'iz "›" qolmaydi.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        key: ValueKey('ws-crumb-${c.id}'),
                        customBorder: const StadiumBorder(),
                        onTap: () => onTap(c.id),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Center(widthFactor: 1, child: Text(c.name, style: style)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ExcludeSemantics(child: Icon(AppIcons.chevronRight, size: 16, color: cs.onSurfaceVariant)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

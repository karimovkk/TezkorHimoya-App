import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';

import '../../data/models/notification_item.dart';
import '../../logic/notification_filter.dart';
import '../../logic/notification_filter_controller.dart';
import 'notification_text.dart';

/// Yuklangan bildirishnomalardan [query] ga moslari (tartib saqlanadi).
/// Ekranda ko'rinadigan sarlavha va matn ([notificationText] — shablon,
/// kirill/yangi lotin) hamda serverning asl matni bo'yicha qidiriladi.
List<NotificationItem> notificationsMatching(AppLocalizations l, List<NotificationItem> items, String query) {
  if (normalizeSearchText(query).isEmpty) return items;
  return [
    for (final n in items)
      if (_matches(l, n, query)) n,
  ];
}

bool _matches(AppLocalizations l, NotificationItem n, String query) {
  final shown = notificationText(l, n);
  return notificationTextMatches(query, [shown.title, shown.body, n.title, n.body]);
}

/// Bildirishnomalar qidiruvi (filtr qatori ostida): yozilganda ro'yxat
/// darhol toraytiriladi ([notificationSearchProvider]); "×" — tozalash.
class NotificationSearchField extends ConsumerStatefulWidget {
  const NotificationSearchField({super.key});

  @override
  ConsumerState<NotificationSearchField> createState() => _NotificationSearchFieldState();
}

class _NotificationSearchFieldState extends ConsumerState<NotificationSearchField> {
  late final _text = TextEditingController(text: ref.read(notificationSearchProvider));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Tashqaridan tozalansa ("Qidiruvni tozalash") — maydon ham bo'shaydi.
    ref.listen<String>(notificationSearchProvider, (_, next) {
      if (next != _text.text) _text.text = next;
    });
    final query = ref.watch(notificationSearchProvider);
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: side);
    return TextField(
      controller: _text,
      onChanged: ref.read(notificationSearchProvider.notifier).set,
      textInputAction: TextInputAction.search,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: l.notificationsSearchHint,
        hintMaxLines: 2,
        isDense: true,
        filled: true,
        fillColor: dark ? cs.surfaceContainerLow : cs.surface,
        prefixIcon: Icon(AppIcons.search, size: 20, color: cs.onSurfaceVariant),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: l.notificationsSearchClear,
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: () {
                  _text.clear();
                  ref.read(notificationSearchProvider.notifier).clear();
                },
              ),
        border: border(),
        enabledBorder: dark ? border(BorderSide(color: cs.outlineVariant)) : border(),
        focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

/// Qidiruvga mos bildirishnoma yo'q: izoh va "Qidiruvni tozalash".
class NotificationSearchEmpty extends ConsumerWidget {
  const NotificationSearchEmpty({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.duoSearch,
      title: l.notificationsSearchEmptyTitle,
      message: l.notificationsSearchEmptyText,
      action: OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: ref.read(notificationSearchProvider.notifier).clear,
        child: Text(l.notificationsSearchClear),
      ),
    );
  }
}

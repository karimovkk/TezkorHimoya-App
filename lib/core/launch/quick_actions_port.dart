import 'package:quick_actions/quick_actions.dart';

import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';

/// Ilova belgisidagi tezkor menyu (platforma qismi). Testlarda soxtasi
/// qo'yiladi; ilovada — [PluginQuickActions] (`quick_actions`, flutter.dev).
abstract interface class QuickActionsPort {
  /// Bosilgan band turini [onAction] ga uzatadi (sovuq ishga tushishdagisi ham).
  Future<void> initialize(void Function(String type) onAction);

  /// Menyuni [items] bilan almashtiradi.
  Future<void> setItems(List<QuickLaunchItem> items);

  /// Menyuni tozalaydi.
  Future<void> clear();
}

/// `quick_actions` plagini orqali (iOS `UIApplicationShortcutItem`, Android
/// dinamik shortcut'lar, API 25+).
class PluginQuickActions implements QuickActionsPort {
  const PluginQuickActions([this._plugin = const QuickActions()]);

  final QuickActions _plugin;

  @override
  Future<void> initialize(void Function(String type) onAction) => _plugin.initialize(onAction);

  @override
  Future<void> setItems(List<QuickLaunchItem> items) => _plugin.setShortcutItems([
    for (final i in items)
      ShortcutItem(type: i.type, localizedTitle: i.title, localizedSubtitle: i.subtitle, icon: i.icon),
  ]);

  @override
  Future<void> clear() => _plugin.clearShortcutItems();
}

/// Tezkor menyusiz platforma (testlar, web, desktop): hech narsa qilmaydi.
class NoQuickActions implements QuickActionsPort {
  const NoQuickActions();

  @override
  Future<void> initialize(void Function(String type) onAction) async {}

  @override
  Future<void> setItems(List<QuickLaunchItem> items) async {}

  @override
  Future<void> clear() async {}
}

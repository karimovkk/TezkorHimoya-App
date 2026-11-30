import 'package:material_ui/material_ui.dart';

/// Ochilgan boshlash/to'xtatish oynasini eslab, u ma'nosiz bo'lib qolsa
/// (qo'ng'iroq tugadi, yozuv o'zi to'xtadi) bir marta yopadi.
///
/// Sabab: qo'ng'iroq ekrani ustida oyna turganda u o'zi yopilmaydi
/// (`CallScreen._close` — "ustida oyna bo'lsa kutadi"), tugagan qo'ng'iroq
/// oyna ortida qolib ketardi.
mixin RecSheetGuard<T extends StatefulWidget> on State<T> {
  Route<Object?>? _sheet;

  /// Oyna ochilganda (builder) chaqiriladi.
  void trackSheet(Route<Object?> route) => _sheet = route;

  /// Oyna o'zi yopildi (natija keldi).
  void sheetClosed() => _sheet = null;

  bool get sheetOpen => _sheet != null;

  /// [stillValid] false bo'lsa — ochiq oynani yopadi (faqat bir marta).
  void closeSheetUnless(bool stillValid) {
    final route = _sheet;
    if (route == null || stillValid) return;
    _sheet = null;
    if (!route.isActive) return;
    final nav = route.navigator;
    if (nav == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) nav.removeRoute(route);
    });
  }
}

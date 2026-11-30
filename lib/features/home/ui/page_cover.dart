import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// Bosh sahifa ustida boshqa sahifa yoki oyna (dialog, pastki oyna, yon menyu,
/// tanishtiruv oynasi va ko'rsatkichi) bormi — bezak harakati (AI maydonidagi
/// yorug'lik, bannerlar) shu paytda to'xtaydi (2026-11-21, unumdorlik tekshiruvi:
/// tanishtiruv oynasi ostida ham ikkalasi yurib turardi).
///
/// Nega `TickerMode` yetmaydi: u faqat to'liq yopuvchi (shaffof bo'lmagan)
/// sahifa ostida o'chadi; oyna ostida sahifa chizilib turadi. Bosh sahifa qobiq
/// tabida (ichma-ich navigator), oynalar esa odatda ildiz navigatorda ochiladi
/// — shuning uchun o'z sahifasi va uni ichiga olgan sahifalar (`ModalRoute`lar
/// zanjiri) birga tekshiriladi.
///
/// Kuzatuv: o'z sahifasi o'zgarsa — vidjetning `didChangeDependencies` i
/// ([attach] `ModalRoute.of` ga bog'lanadi); tashqi navigatordagi oyna ochilsa
/// yoki yopilsa fokus ko'chadi (`FocusManager`); zaxira — ustida oyna turganda
/// har [poll] da bitta tekshiruv (kadr so'ralmaydi; sahifa butunlay yashirin
/// bo'lsa — `TickerMode` o'chiq, masalan, ustida to'liq sahifa — yo'q: u yopilganda
/// `TickerMode` o'zi xabar beradi). Harakat paytida egasi [check] ni o'zi ham
/// chaqiradi.
class PageCover {
  PageCover({required this.onChange});

  /// [covered] o'zgarganda.
  final VoidCallback onChange;

  /// Ustida oyna turganda zaxira tekshiruv oralig'i.
  static const poll = Duration(seconds: 1);

  List<ModalRoute<Object?>> _chain = const [];
  ValueListenable<TickerModeData>? _mode;
  bool _covered = false;
  bool _listening = false;
  Timer? _timer;

  /// Ustida boshqa sahifa yoki oyna bor.
  bool get covered => _covered;

  /// Zanjirni [context] dan qayta o'qiydi (`didChangeDependencies` dan). Bu
  /// yerda [onChange] chaqirilmaydi — egasi [covered] ni o'zi o'qiydi.
  void attach(BuildContext context) {
    _chain = _routeChain(context);
    if (!_listening) {
      _listening = true;
      FocusManager.instance.addListener(check);
    }
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _mode)) {
      _mode?.removeListener(check);
      _mode = mode..addListener(check);
    }
    _apply(_compute(), notify: false);
  }

  /// Qayta tekshiradi: o'zgargan bo'lsa — [onChange].
  void check() {
    if (_listening) _apply(_compute(), notify: true);
  }

  void dispose() {
    if (_listening) FocusManager.instance.removeListener(check);
    _listening = false;
    _mode?.removeListener(check);
    _mode = null;
    _timer?.cancel();
    _timer = null;
    _chain = const [];
  }

  bool _compute() {
    for (final route in _chain) {
      if (!route.isCurrent) return true;
    }
    return false;
  }

  void _apply(bool next, {required bool notify}) {
    if (next && (_mode?.value.enabled ?? true)) {
      _timer ??= Timer.periodic(poll, (_) => check());
    } else {
      _timer?.cancel();
      _timer = null;
    }
    if (next == _covered) return;
    _covered = next;
    if (notify) onChange();
  }

  /// O'z sahifasi, so'ng uning navigatorini ichiga olgan sahifa va h.k.
  static List<ModalRoute<Object?>> _routeChain(BuildContext context) {
    final chain = <ModalRoute<Object?>>[];
    var route = ModalRoute.of(context);
    while (route != null && chain.length < 6) {
      chain.add(route);
      final navigator = route.navigator;
      if (navigator == null || !navigator.mounted) break;
      route = ModalRoute.of(navigator.context);
    }
    return chain;
  }
}

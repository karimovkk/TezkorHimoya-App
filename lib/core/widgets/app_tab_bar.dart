import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/app_lock_gate.dart';

/// Bosilganda belgining o'ziga mos animatsiyasi.
enum TabFx {
  /// Yengil sakraydi (uy, ish).
  bounce,

  /// Tarozi kabi chayqalib, muvozanatga keladi.
  wiggle,

  /// Aylanib, yarqirab kattalashadi (AI).
  spin,

  /// Yangi xabar kelgandek titraydi.
  shake,

  /// Biroz botib, keyin "otilib" chiqadi.
  pop,
}

/// Pastki menyudagi bitta bo'lim.
class AppTabItem {
  const AppTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.fx = TabFx.pop,
    this.badge = 0,
    this.locked = false,
  });

  final String label;

  /// Oddiy holatda kontur, tanlanganda to'ldirilgan (Phosphor) — native
  /// iOS menyusida ham, Android'da ham.
  final IconData icon;
  final IconData activeIcon;

  /// Bosilgandagi animatsiya.
  final TabFx fx;

  /// O'qilmagan soni (0 — belgi yo'q).
  final int badge;

  /// Bo'lim yopiq (cheklangan rejim): qulf belgisi.
  final bool locked;
}

/// Pastki menyu (foydalanuvchi qarori, 2026-11-14/15):
///
/// - **iOS 26+:** tizimning o'z `UITabBar`'i — Liquid Glass, App Store'dagi
///   kabi (`cupertino_native_better`, native platform view). Sahifa
///   kontenti uning ostidan o'tadi va shisha orqali xiralashib ko'rinadi:
///   qobiq `Scaffold(extendBody: AppTabBar.native)` bilan ishlatadi.
///   Belgilar ilovaning o'z belgilari (Phosphor), standartdan kichikroq
///   ([_iconSize]) — nomlar ularga tiqilib qolmasin (foydalanuvchi
///   so'rovi). Shisha, linza va joylashuv — tizimniki. Nomlar o'zgarmaydi;
///   tor ekranda tanlangan bo'lim linzasi qo'shni nomni yopadigan bo'lsa,
///   faqat shunda nomlar shrifti biroz kichrayadi ([nativeLabelSize]).
///   Bosilganda belgi o'z animatsiyasini o'ynaydi ([TabFx]): buni ilovaning
///   iOS qismi qiladi (`ios/Runner/AppDelegate.swift`, `TabBarFx`).
/// - **Android va eski iOS:** oddiy Material `NavigationBar` (Phosphor
///   belgilar), xuddi shu animatsiyalar Flutter'da.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.items, required this.currentIndex, required this.onTap});

  final List<AppTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Native (Liquid Glass) menyu ishlatiladimi: faqat iOS 26 va undan yangi.
  static bool get native => !kIsWeb && Platform.isIOS && PlatformVersion.shouldUseNativeGlass;

  /// Belgi o'lchami (tizim standarti ≈27 pt — nomlar belgiga tiqilib qolardi).
  static const _iconSize = 22.0;

  static const _fxChannel = MethodChannel('tezkor/tab_bar_fx');

  /// Material menyu nomi shu masshtabgacha kichrayadi: 320 pt va katta matnda
  /// ham nom oddiy matndagi o'lchamda bir qatorda qoladi.
  static const _minLabelScale = 0.55;

  /// Material menyu nomidagi matn kattalashuvi chegarasi (`NavigationBar` ichidagi kabi).
  static const _maxLabelTextScale = 1.3;

  /// Shisha menyu nomlari shrifti (tizim standarti) va eng kichigi.
  static const nativeLabelMax = 10.0;
  static const nativeLabelMin = 8.0;

  // UIKit'ning suzuvchi menyusi (iOS 26/27; 2026-11-21 da simulyatorda tugma
  // va yozuv joylari o'lchangan — kenglik × til × shrift jadvali): shisha
  // menyu chetidan 21 pt ichkarida, tugmalar undan yana 4 pt ichkarida;
  // qo'shni tugmalar 20 pt ga ustma-ust; nomi uzun tugma — mazmun (nom yoki
  // belgi, kamida 43 pt) + hammaga teng qo'shimcha joy. Tanlangan bo'lim
  // linzasi — tugmaning o'zi, ya'ni qo'shni tugmaga 20 pt kiradi.
  static const _platterInset = 25.0;
  static const _buttonOverlap = 20.0;
  static const _minContent = 43.0;

  /// Linza qo'shni nomga shuncha kirsa ham ko'rinmaydi: linza chetlari
  /// yumaloq — nom qatori balandligida yoy chetdan ~3 pt ichkarida
  /// (simulyatorda: 4,5 pt — "X" yopiladi, 2,2 pt — ochiq; tizimning teng
  /// tugmali joylashuvi ham 3 pt gacha kiradi).
  static const _lensTolerance = 2.75;

  /// SF Pro Text'ning kichik o'lchamdagi harf oralig'i (pt, Apple jadvali):
  /// UIKit uni o'zi qo'shadi, Flutter o'lchovida yo'q.
  static double _sfTracking(double size) => size <= 8
      ? 0.21
      : size <= 9
      ? 0.17
      : size <= 10
      ? 0.12
      : 0.06;

  @override
  Widget build(BuildContext context) {
    if (native) return _nativeBar(context);
    final bar = NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: [
        for (final (i, item) in items.indexed)
          NavigationDestination(
            icon: _badged(item, Icon(item.locked ? AppIcons.lock : item.icon)),
            selectedIcon: _badged(
              item,
              _FxIcon(
                fx: item.fx,
                active: i == currentIndex && !item.locked,
                child: Icon(item.locked ? AppIcons.lock : item.activeIcon),
              ),
            ),
            label: item.label,
          ),
      ],
    );
    // Nom bir qatorda turadi: tor ekranda (320 pt) "Buyurtmalar" so'z o'rtasidan
    // bo'linib ketardi — hamma nomlar birdek biroz kichrayadi.
    return LayoutBuilder(
      builder: (context, c) {
        final theme = Theme.of(context);
        final nav = theme.navigationBarTheme;
        final scale = labelScale(
          labels: [for (final i in items) i.label],
          style: nav.labelTextStyle?.resolve({WidgetState.selected}) ?? theme.textTheme.labelMedium,
          slotWidth: c.maxWidth / items.length,
          scaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _maxLabelTextScale),
        );
        if (scale >= 1) return bar;
        return Theme(
          data: theme.copyWith(
            navigationBarTheme: nav.copyWith(
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final s = nav.labelTextStyle?.resolve(states) ?? theme.textTheme.labelMedium;
                return s?.copyWith(fontSize: (s.fontSize ?? 12) * scale);
              }),
            ),
          ),
          child: bar,
        );
      },
    );
  }

  /// Eng uzun nom (tanlangan — qalin uslubda) bir bo'lak kengligiga sig'adigan
  /// shrift koeffitsienti: 1 — sig'adi, kamida [_minLabelScale].
  @visibleForTesting
  static double labelScale({
    required List<String> labels,
    required TextStyle? style,
    required double slotWidth,
    required TextScaler scaler,
  }) {
    if (style == null || !slotWidth.isFinite || slotWidth <= 0) return 1;
    // Bo'lak chetlaridan ozgina joy qoladi.
    final room = slotWidth - 6;
    var widest = 0.0;
    final painter = TextPainter(textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1);
    for (final label in labels) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    if (widest <= room) return 1;
    // Shrift chiziqli kichraymaydi (harflar orasi) — ozgina zaxira bilan.
    return math.max(_minLabelScale, room / widest * 0.97);
  }

  // Nishon soni katta matnda belgini yopib qo'ymasin (`ChatsButton` dagidek ≤ 1,3×).
  Widget _badged(AppTabItem item, Widget icon) => item.badge > 0 && !item.locked
      ? Badge(
          label: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Text(_count(item.badge))),
          child: icon,
        )
      : icon;

  static String _count(int n) => n > 99 ? '99+' : '$n';

  Widget _nativeBar(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Paket yorug'/qorong'i uslubni eski `cupertino` nusxasining temasidan
    // oladi — u bizning temamizni ko'rmaydi va tizim rejimiga qaytadi
    // (`MediaQuery.platformBrightness`). Telefon qorong'i rejimda, ilova esa
    // yorug' temada bo'lsa, menyu qorong'i shisha va oq yozuv bilan chiqardi
    // (haqiqiy qurilmada, 2026-11-16). Shuning uchun menyuga ilova temasi beriladi.
    return lockAware(
      context,
      MediaQuery(
        data: MediaQuery.of(context).copyWith(platformBrightness: theme.brightness),
        child: _cnBar(cs),
      ),
    );
  }

  /// Ilova qulfi yopib turganda native menyu chizilmaydi (UiKitView sahnadan
  /// chiqadi) — qulf paneli ustida shisha menyu ko'rinmasin. Holat saqlanadi;
  /// menyu qulf ochila boshlaganda (panel hali shaffof emas) kontent bilan
  /// birga qaytadi, parda olingach ham (`AppLockScope`).
  static Widget lockAware(BuildContext context, Widget bar) => Visibility(
    visible: !AppLockScope.coveringOf(context),
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: bar,
  );

  /// Tanlangan bo'lim linzasining qo'shni bo'lim nomi (yoki belgisi)ga eng ko'p
  /// kirishi (pt; ≤ 0 — kirmaydi): [labelWidths] — nomlar eni, [barWidth] —
  /// menyu eni. Nomi uzun bo'limlarda UIKit qo'shimcha joyni hammaga teng
  /// bo'ladi (`pad`); linza esa tugma chetigacha — qo'shni tugmaga 20 pt.
  @visibleForTesting
  static double nativeLensOverlap(List<double> labelWidths, double barWidth) {
    final n = labelWidths.length;
    if (n < 2) return 0;
    final content = [for (final w in labelWidths) math.max(w, _iconSize)];
    final inner = barWidth - 2 * _platterInset;
    final used = content.fold<double>(0, (a, c) => a + math.max(c, _minContent));
    final pad = (inner + _buttonOverlap * (n - 1) - used) / n;
    var worst = double.negativeInfinity;
    for (final c in content) {
      worst = math.max(worst, _buttonOverlap - (pad + math.max(c, _minContent) - c) / 2);
    }
    return worst;
  }

  /// Shisha menyu nomlari shrifti (pt): odatda [nativeLabelMax]; tanlangan
  /// bo'lim linzasi qo'shni nomni yopadigan bo'lsa (375 pt ekranda "Bosh
  /// sahifa" — "Xizmatlar"ni) — sig'guncha 0,5 pt qadam bilan kichrayadi,
  /// [nativeLabelMin] dan kichik emas. Nomlar o'zgarmaydi. [widthOf] — nom
  /// eni shu shriftda (UIKit'dagi oddiy — o'rta qalinlikdagi — nom).
  @visibleForTesting
  static double nativeLabelSize(
    List<String> labels,
    double barWidth,
    double Function(String label, double size) widthOf,
  ) {
    for (var size = nativeLabelMax; size > nativeLabelMin; size -= 0.5) {
      final widths = [for (final l in labels) widthOf(l, size)];
      if (nativeLensOverlap(widths, barWidth) <= _lensTolerance) return size;
    }
    return nativeLabelMin;
  }

  /// Oxirgi hisob (nomlar va en o'zgarmasa — qayta o'lchanmaydi).
  static ({String key, double size})? _labelSizeCache;

  /// Shu menyu nomlari uchun shrift ([nativeLabelSize]; nom eni — tizim
  /// shrifti SF Pro Text bilan, UIKit qo'shadigan harf oralig'i bilan).
  static double _labelSizeFor(List<String> labels, double barWidth) {
    final key = '${barWidth.toStringAsFixed(1)}|${labels.join('\u0001')}';
    final cached = _labelSizeCache;
    if (cached != null && cached.key == key) return cached.size;
    final painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);
    double widthOf(String label, double size) {
      painter
        ..text = TextSpan(
          text: label,
          style: TextStyle(fontFamily: 'CupertinoSystemText', fontSize: size, fontWeight: FontWeight.w500),
        )
        ..layout();
      return painter.width + _sfTracking(size) * label.characters.length;
    }

    final size = nativeLabelSize(labels, barWidth, widthOf);
    painter.dispose();
    _labelSizeCache = (key: key, size: size);
    return size;
  }

  Widget _cnBar(ColorScheme cs) {
    return LayoutBuilder(
      builder: (context, c) => _cnBarSized(
        cs,
        c.maxWidth.isFinite ? _labelSizeFor([for (final i in items) i.label], c.maxWidth) : nativeLabelMax,
      ),
    );
  }

  Widget _cnBarSized(ColorScheme cs, double labelSize) {
    return CNTabBar(
      currentIndex: currentIndex,
      onTap: (i) {
        if (i >= 0 && i < items.length && !items[i].locked) {
          // iOS qismi menyudagi shu belgini harakatlantiradi; xato bo'lsa jim.
          _fxChannel.invokeMethod<bool>('animate', {'index': i, 'effect': items[i].fx.name}).catchError((_) => false);
        }
        onTap(i);
      },
      tint: cs.primary,
      iconSize: _iconSize,
      labelFontSize: labelSize,
      items: [
        for (final (i, item) in items.indexed)
          CNTabBarItem(
            label: item.label,
            // Belgi rasm sifatida beriladi: iOS 26+ tab bar SF Symbol'larni
            // o'z standart o'lchamiga (≈27 pt) kattalashtiradi, rasmni esa yo'q.
            customIcon: item.locked ? AppIcons.lock : item.icon,
            activeCustomIcon: item.locked ? AppIcons.lock : item.activeIcon,
            badge: item.badge > 0 && !item.locked ? _count(item.badge) : null,
            // Yopiq bo'lim — "amal": native bar uni tanlamaydi (tanlov joyida
            // qoladi), bosilganda qobiq izoh ko'rsatadi.
            onPressed: item.locked ? () => onTap(i) : null,
          ),
      ],
    );
  }
}

/// Android va eski iOS: bo'lim tanlanganda belgi o'z animatsiyasini o'ynaydi
/// (iOS'dagi `TabBarFx` bilan bir xil harakatlar).
class _FxIcon extends StatefulWidget {
  const _FxIcon({required this.fx, required this.active, required this.child});

  final TabFx fx;
  final bool active;
  final Widget child;

  @override
  State<_FxIcon> createState() => _FxIconState();
}

class _FxIconState extends State<_FxIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void didUpdateWidget(_FxIcon old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active && !reduceMotionOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        if (t == 0 || t == 1) return child!;
        final fade = 1 - t;
        var dx = 0.0;
        var dy = 0.0;
        var angle = 0.0;
        var scale = 1.0;
        switch (widget.fx) {
          case TabFx.bounce:
            final h = t < 0.55 ? math.sin(math.pi * t / 0.55) : 0.35 * math.sin(math.pi * (t - 0.55) / 0.45);
            dy = -6 * h;
            scale = 1 + 0.08 * h;
          case TabFx.wiggle:
            angle = 0.3 * math.sin(3 * 2 * math.pi * t) * fade;
          case TabFx.spin:
            angle = math.pi * Curves.easeInOutCubic.transform(t);
            scale = 1 + 0.22 * math.sin(math.pi * t);
          case TabFx.shake:
            dx = 3.5 * math.sin(4 * 2 * math.pi * t) * fade;
            angle = 0.1 * math.sin(4 * 2 * math.pi * t) * fade;
          case TabFx.pop:
            scale = 1 - 0.18 * math.sin(2 * math.pi * t) * fade;
        }
        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

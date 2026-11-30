import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Amal oynasini pastdan ochadi (ilova uslubi — oddiy Material `AlertDialog`
/// o'rniga, 2026-11-20). Hamma ilova oynalari shu yerdan o'tadi (2026-11-23,
/// egasi: "bottom modalkalar dizaynini to'g'irlab chiq"):
///
/// - ildiz navigatorida ([useRootNavigator]): tab ildizidan ochilsa ham
///   pastki menyuni yopadi — menyu oyna ostida bosilmaydi, iOS 26 shisha
///   menyusi oyna ustiga chiqmaydi (`CNTabBarRouteObserver` uni ko'radi);
/// - tepada 48 pt ([SheetFrame]); sudraladigan oynada o'rtasida tutqich;
/// - pastki xavfsiz hudud ([padBottom], uy chizig'i ustida; klaviatura
///   chiqsa — yo'q, oyna klaviatura ustiga ko'tariladi).
///
/// [enableDrag] = false — oynani sudrab yopib bo'lmaydi (tutqich ham
/// chizilmaydi): matn yoziladigan oynalar (yozilgan matn yo'qolmasin).
/// Sudrash `PopScope` ni chetlab o'tadi (`Navigator.pop` to'g'ridan-to'g'ri),
/// shuning uchun so'rov ketayotganda ([ActionSheet.busy] yoki
/// [ActionSheet.canPop] = false) butun oyna — tutqich bilan birga —
/// sudrashni o'zi yutadi ([SheetBusy]).
///
/// [padBottom] = false — tarkib xavfsiz hududni o'zi hisoblaydi (ro'yxat uy
/// chizig'i ostidan surilib o'tadi: tanlash oynasi, katalog).
///
/// Harakat (2026-11-24, egasi: "modalkalar juda oddiy, animatsiyalari
/// g'alati"): oyna silliq ko'tariladi ([sheetMotionOf]: 320 ms, `easeOutCubic`) va
/// tezroq tushadi; tarkib oyna joyiga yetayotganda yengil
/// so'nib, pastdan ko'tarilib chiqadi ([SheetFrame]). "Harakatni
/// kamaytirish"da — darhol.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool enableDrag = true,
  bool useRootNavigator = true,
  bool padBottom = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: useRootNavigator,
  enableDrag: enableDrag,
  // Tutqichni [SheetFrame] o'zi chizadi (so'rov paytida u ham sudralmasin).
  showDragHandle: false,
  sheetAnimationStyle: sheetMotionOf(context),
  builder: (context) => SheetFrame(draggable: enableDrag, padBottom: padBottom, child: builder(context)),
);

/// Hamma ilova oynalarining harakati: ochilish [SheetFrame.openDuration],
/// yopilish [SheetFrame.closeDuration], ikkalasi `easeOutCubic` (yopilishda —
/// sekin boshlanib, tezlashib ketadi). "Harakatni kamaytirish"da — harakatsiz.
/// O'z `showModalBottomSheet` ini ochadigan bo'limlar ham shuni beradi
/// (`sheetAnimationStyle: sheetMotionOf(context)`).
AnimationStyle sheetMotionOf(BuildContext context) => reduceMotionOf(context)
    ? AnimationStyle.noAnimation
    : const AnimationStyle(
        duration: SheetFrame.openDuration,
        reverseDuration: SheetFrame.closeDuration,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOutCubic,
      );

/// "Saqlanmagan o'zgarishlar" — yagona oyna (formadan chiqishda, 2026-11-23):
/// qizil ogohlantirish belgisi, "O'zgarishlar saqlanmasinmi?", izoh, qizil
/// "Saqlamasdan yopish" va "Orqaga". Natija: true — chiqish.
Future<bool> showDiscardSheet(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final ok = await showActionSheet<bool>(
    context,
    builder: (sheet) => ActionSheet(
      icon: AppIcons.duoWarning,
      title: l.commonDiscardTitle,
      lead: l.commonDiscardText,
      danger: true,
      confirmLabel: l.commonDiscardConfirm,
      onConfirm: () => Navigator.of(sheet).pop(true),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(sheet).pop(false),
    ),
  );
  return ok ?? false;
}

/// Pastki amal oynasining tarkibi (tasdiqlash, sabab so'rash): tepada jonli
/// belgi ([icon] — `AppIcons.duo*`), sarlavha va izoh (o'rtada), [children]
/// (summa, matn maydoni), xato matni, pastda to'liq enli asosiy tugma va
/// "Orqaga". Matn joyga sig'masa suriladi, hech narsa kesilmaydi: sarlavha
/// tor ekran va katta matnda so'z o'rtasidan bo'linmaydi (shrift kichrayadi).
/// Tugmalar uy chizig'i ustida (xavfsiz hudud — [SheetFrame] yoki shu yerda).
///
/// [danger] — qaytarib bo'lmaydigan amal: belgi ([dangerIcon]) va asosiy tugma qizil.
/// [busy] — amal bajarilmoqda (asosiy tugmada aylana). [canPop] = false —
/// oynani "orqaga" yoki fonni bosib yopib bo'lmaydi (so'rov ketayotganda).
/// [busy] yoki [canPop] = false paytida oyna sudrab ham yopilmaydi ([SheetBusy]).
class ActionSheet extends StatelessWidget {
  const ActionSheet({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.icon,
    this.lead = '',
    this.children = const [],
    this.error = '',
    this.danger = false,
    this.dangerIcon,
    this.busy = false,
    this.canPop = true,
  });

  final IconData? icon;
  final String title;
  final String lead;
  final List<Widget> children;
  final String error;
  final String confirmLabel;

  /// null — asosiy tugma nofaol.
  final VoidCallback? onConfirm;
  final String cancelLabel;

  /// null — "Orqaga" nofaol.
  final VoidCallback? onCancel;
  final bool danger;

  /// Belgi ham qizilmi (standart — [danger]); masalan, qaytarishda hamyon ko'k qoladi.
  final bool? dangerIcon;
  final bool busy;
  final bool canPop;

  /// Tepadagi jonli belgi o'lchami (fonsiz glif).
  static const iconSize = 76.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final badge = icon;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Uy chizig'i: klaviatura yo'q bo'lsa (oyna [SheetFrame] da bo'lsa — u
    // allaqachon hisoblagan, bu yerda 0).
    final safe = keyboard > 0 ? 0.0 : MediaQuery.paddingOf(context).bottom;
    return SheetBusy(
      busy: busy || !canPop,
      child: PopScope(
        canPop: canPop,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + safe),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (badge != null) ...[
                  Center(
                    child: IconBadge(icon: badge, size: iconSize, color: (dangerIcon ?? danger) ? cs.error : null),
                  ),
                  const SizedBox(height: 12),
                ],
                Semantics(
                  header: true,
                  child: FitText(title, textAlign: TextAlign.center, style: SheetTitle.styleOf(theme)),
                ),
                if (lead.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    lead,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.45),
                  ),
                ],
                if (children.isNotEmpty) ...[const SizedBox(height: 20), ...children],
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(error, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
                ],
                const SizedBox(height: 24),
                WideButton(
                  label: confirmLabel,
                  kind: danger ? WideButtonKind.danger : WideButtonKind.primary,
                  busy: busy,
                  onPressed: busy ? null : onConfirm,
                ),
                const SizedBox(height: 8),
                WideButton(label: cancelLabel, kind: WideButtonKind.secondary, onPressed: busy ? null : onCancel),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Oyna sarlavhasi (ro'yxatli oynalar: tanlash, til, katalog, tarix):
/// chapda, `titleLarge` w700; tor ekran va katta matnda so'z o'rtasidan
/// bo'linmaydi (shrift kichrayadi). Chekkadan joyni chaqiruvchi beradi (20 pt).
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.textAlign = TextAlign.start});

  final String text;
  final TextAlign textAlign;

  /// Amal oynasining ([ActionSheet]) o'rtadagi sarlavhasi: Onest, 20 pt, w700.
  static TextStyle styleOf(ThemeData theme) =>
      theme.textTheme.titleLarge!.copyWith(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: FitText(
      text,
      textAlign: textAlign,
      style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

/// Pastki oyna qobig'i — hamma ilova oynalarida bitta ([showActionSheet]):
///
/// - tepada 48 pt; sudraladigan oynada ([draggable]) o'rtasida 32×4 tutqich
///   (tepadan 22 pt; ekran o'quvchida — "yopish");
/// - [padBottom] — pastki xavfsiz hudud (klaviatura yo'q bo'lsa): tarkib uni
///   ikkinchi marta qo'shmasin, `MediaQuery` dan olib tashlanadi;
/// - tarkibdagi [SheetBusy] yoqilganda butun oyna, tutqich bilan birga,
///   sudrashni yutadi — so'rov ketayotganda oyna sudrab yopilmaydi;
/// - tarkib oyna joyiga yetayotganda yengil so'nib, 14 pt pastdan
///   ko'tariladi (oyna yo'lining oxirgi qismida; o'z taymeri yo'q, oyna
///   joyiga yetgach — kadr yo'q). Yopilishda va sudrashda tarkib joyida.
class SheetFrame extends StatefulWidget {
  const SheetFrame({super.key, required this.child, this.draggable = true, this.padBottom = true});

  final Widget child;
  final bool draggable;
  final bool padBottom;

  /// Tepadagi joy (tutqich zonasi) — hamma oynada bir xil.
  static const top = 48.0;

  /// Oyna ochilishi (sekinroq, silliq to'xtaydi).
  static const openDuration = Duration(milliseconds: 320);

  /// Oyna yopilishi (tezroq).
  static const closeDuration = Duration(milliseconds: 220);

  @override
  State<SheetFrame> createState() => _SheetFrameState();
}

class _SheetFrameState extends State<SheetFrame> {
  final _lock = _DragLock();

  static void _noStart(DragStartDetails _) {}
  static void _noUpdate(DragUpdateDetails _) {}
  static void _noEnd(DragEndDetails _) {}

  @override
  Widget build(BuildContext context) {
    var child = widget.child;
    var bottom = 0.0;
    if (widget.padBottom) {
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      bottom = keyboard > 0 ? 0.0 : MediaQuery.paddingOf(context).bottom;
      child = MediaQuery.removePadding(context: context, removeBottom: true, child: child);
    }
    final body = Padding(
      padding: EdgeInsets.only(top: SheetFrame.top, bottom: bottom),
      child: _SheetEntrance(child: child),
    );
    if (!widget.draggable) return _SheetScope(lock: _lock, child: body);
    return _SheetScope(
      lock: _lock,
      child: RawGestureDetector(
        behavior: HitTestBehavior.translucent,
        gestures: {
          _LockedDrag: GestureRecognizerFactoryWithHandlers<_LockedDrag>(
            () => _LockedDrag(_lock),
            (r) => r
              ..onStart = _noStart
              ..onUpdate = _noUpdate
              ..onEnd = _noEnd,
          ),
        },
        // Material'dagidek: tutqich 48×48 zonada, tarkib undan pastda.
        child: Stack(alignment: Alignment.topCenter, children: [const _SheetHandle(), body]),
      ),
    );
  }
}

/// Tarkibning kirishi: oyna yo'lining oxirgi qismida ([_curve]) shaffoflik
/// 0 → 1 va [_rise] pt pastdan joyiga. Oyna joyiga bir marta yetgach (yoki
/// "Harakatni kamaytirish", oynadan tashqarida) — doim joyida: yopilishda,
/// sudrashda harakatsiz. Daraxt tuzilishi o'zgarmaydi — tarkib holati
/// (matn maydoni, "band") saqlanadi.
class _SheetEntrance extends StatefulWidget {
  const _SheetEntrance({required this.child});

  final Widget child;

  @override
  State<_SheetEntrance> createState() => _SheetEntranceState();
}

class _SheetEntranceState extends State<_SheetEntrance> {
  static const _curve = Interval(0.4, 1, curve: Curves.easeOutCubic);
  static const _rise = 14.0;

  Animation<double>? _route;
  var _landed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context)?.animation;
    if (!identical(route, _route)) {
      _detach();
      _route = route;
      if (!_landed) route?.addListener(_tick);
    }
    if (route == null || route.status == AnimationStatus.completed || reduceMotionOf(context)) {
      // Qurish oldidan: `setState` kerak emas.
      _detach();
      _landed = true;
    }
  }

  void _tick() {
    final route = _route;
    if (route == null || route.status == AnimationStatus.completed) {
      _land();
      return;
    }
    // Yopilish oyna ochilib bo'lmasdan boshlandi — tarkib joyida.
    if (route.status == AnimationStatus.reverse) {
      _land();
      return;
    }
    setState(() {});
  }

  void _land() {
    if (_landed) return;
    _detach();
    if (mounted) setState(() => _landed = true);
  }

  void _detach() => _route?.removeListener(_tick);

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _landed ? 1.0 : _curve.transform((_route?.value ?? 1).clamp(0.0, 1.0));
    return Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, _rise * (1 - t)), child: widget.child),
    );
  }
}

/// Oyna tarkibi band (so'rov ketmoqda): [busy] yoqilganda eng yaqin
/// [SheetFrame] oynani sudrab yopishni to'xtatadi (tutqichdan boshlangan
/// sudrash ham). Oynadan tashqarida (sahifada, testda) hech narsa qilmaydi.
class SheetBusy extends StatefulWidget {
  const SheetBusy({super.key, required this.busy, required this.child});

  final bool busy;
  final Widget child;

  @override
  State<SheetBusy> createState() => _SheetBusyState();
}

class _SheetBusyState extends State<SheetBusy> {
  _DragLock? _lock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.getInheritedWidgetOfExactType<_SheetScope>()?.lock;
    if (!identical(next, _lock)) {
      _lock?.hold(this, on: false);
      _lock = next;
    }
    _lock?.hold(this, on: widget.busy);
  }

  @override
  void didUpdateWidget(SheetBusy oldWidget) {
    super.didUpdateWidget(oldWidget);
    _lock?.hold(this, on: widget.busy);
  }

  @override
  void dispose() {
    _lock?.hold(this, on: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Oynani band qilganlar (bittasi bo'lsa ham — sudrash yutiladi). Oddiy
/// maydon: sudrash boshlanganda o'qiladi, qayta chizish kerak emas.
class _DragLock {
  final _holders = <Object>{};

  bool get locked => _holders.isNotEmpty;

  void hold(Object who, {required bool on}) => on ? _holders.add(who) : _holders.remove(who);
}

class _SheetScope extends InheritedWidget {
  const _SheetScope({required this.lock, required super.child});

  final _DragLock lock;

  @override
  bool updateShouldNotify(_SheetScope oldWidget) => !identical(lock, oldWidget.lock);
}

/// Oyna band bo'lsagina bahsga qo'shiladigan tik sudrash: u oynaning o'z
/// sudrash aniqlagichidan ichkarida — birinchi qabul qiladi va sudrashni
/// hech narsa qilmay yutadi (oyna joyida qoladi). Band bo'lmasa — qatnashmaydi.
class _LockedDrag extends VerticalDragGestureRecognizer {
  _LockedDrag(this.lock) : super(debugOwner: lock);

  final _DragLock lock;

  @override
  bool isPointerAllowed(PointerEvent event) => lock.locked && super.isPointerAllowed(event);
}

/// Tutqich: 48×48 zona o'rtasida 32×4 chiziq (Material o'lchamlari); ekran
/// o'quvchida "yopish" (oyna band bo'lsa — `PopScope` yopishga qo'ymaydi).
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.bottomSheetTheme.dragHandleColor ?? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4);
    return Semantics(
      label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      container: true,
      onTap: () => Navigator.of(context).maybePop(),
      child: SizedBox(
        width: SheetFrame.top,
        height: SheetFrame.top,
        child: Center(
          child: Container(
            key: const ValueKey('sheet-handle'),
            width: 32,
            height: 4,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
        ),
      ),
    );
  }
}

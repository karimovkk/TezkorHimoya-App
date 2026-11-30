import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Qo'ng'iroq ustidagi oynani ochadi — tasdiqlangan "iPhone" uslubi
/// (prototip `call_v1`, audit 16-band): suzuvchi, qorong'i, chetlardan 8 pt.
/// Ilova temasidan qat'i nazar qorong'i ([AppTheme.dark]) — qo'ng'iroq ekrani
/// doim qorong'i.
///
/// [enableDrag] = false — sudrab yopib bo'lmaydi va tutqich chizilmaydi
/// ([CallFloatingSheet.handle] ni o'zingiz false qiling): pul so'rovi,
/// so'rov ketayotgan oyna. Klaviatura chiqsa oyna yuqoriga ko'tariladi.
Future<T?> showCallFloatingSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool enableDrag = true,
  bool isDismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: AppColors.callShade.withValues(alpha: 0),
  barrierColor: AppColors.callShade.withValues(alpha: 0.42),
  // O'z tutqichi va soyasi bor (ilova temasidagi tutqich chiqmasin).
  showDragHandle: false,
  elevation: 0,
  isScrollControlled: true,
  // Oyna status bar va orol ostiga kirmaydi (pastki chet — oynaning o'zida).
  useSafeArea: true,
  enableDrag: enableDrag,
  isDismissible: isDismissible,
  builder: (sheet) => Theme(data: AppTheme.dark(), child: builder(sheet)),
);

/// Qo'ng'iroq oynasining o'zi: suzuvchi qorong'i kartochka (radius 34,
/// [AppColors.callSheet]), tepada 38×5 tutqich, ichida [child].
///
/// - [expand] — oyna ekranning katta qismini egallaydi (chat, ro'yxatlar):
///   [child] qolgan joyni to'ldiradi (o'zi suriladi);
/// - aks holda oyna tarkibi balandligida, sig'masa — [child] o'zi surilishi
///   kerak (`SingleChildScrollView`).
class CallFloatingSheet extends StatelessWidget {
  const CallFloatingSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 18),
    this.expand = false,
    this.handle = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool expand;

  /// Tutqich (sudrab yopiladigan oynada).
  final bool handle;

  static const radius = 34.0;
  static const margin = 8.0;

  /// [expand] dagi balandlik — joyning shuncha qismi.
  static const expandFraction = 0.9;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _layout);

  Widget _layout(BuildContext context, BoxConstraints box) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final bottom = keyboard > 0 ? keyboard + margin : math.max(margin, mq.padding.bottom - 18);
    // Joy: oyna yo'li bergan balandlik (status bar ostidan), cheklanmagan
    // bo'lsa (ro'yxat ichida) — ekran balandligi.
    final avail = box.hasBoundedHeight ? box.maxHeight : mq.size.height - mq.padding.top;
    final room = math.max(160.0, avail - bottom - 10);
    final top = handle
        ? Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 14),
            child: Center(
              child: Container(
                width: 38,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.callOnDark.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          )
        : const SizedBox(height: 26);
    final body = Padding(padding: padding, child: child);
    final column = Column(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        top,
        if (expand) Expanded(child: body) else Flexible(child: body),
      ],
    );
    // Oyna o'z tarkibi balandligida: tashqarisi (xira fon) bosilsa — yopiladi.
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, 0, margin, bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: room),
          child: SizedBox(
            height: expand ? room * expandFraction : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.callSheet,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.07), width: 0.8),
                boxShadow: [BoxShadow(color: AppColors.callShade.withValues(alpha: 0.4), blurRadius: 30)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Material(type: MaterialType.transparency, child: column),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Qo'ng'iroq oynalaridagi matn uslublari.
abstract final class CallSheetText {
  static const title = TextStyle(
    fontFamily: AppText.display,
    fontSize: 20,
    height: 1.24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: AppColors.callOnDark,
  );

  static TextStyle lead({double alpha = 0.7}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: 15,
    height: 1.42,
    color: AppColors.callOnDark.withValues(alpha: alpha),
  );

  static TextStyle row({FontWeight weight = FontWeight.w500, Color color = AppColors.callOnDark}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: 17,
    height: 1.3,
    fontWeight: weight,
    letterSpacing: -0.2,
    color: color,
  );

  static TextStyle small({double alpha = 0.6, Color color = AppColors.callOnDark}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: 13.5,
    height: 1.35,
    color: color.withValues(alpha: alpha),
  );

  static const button = TextStyle(
    fontFamily: AppText.display,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: AppColors.callOnDark,
  );
}

/// Oyna tugmasi turi.
enum CallSheetButtonKind {
  /// Ko'k — asosiy amal.
  primary,

  /// Oq-shaffof — ikkinchi darajali ("Orqaga").
  glass,

  /// Qizil — qaytarib bo'lmaydigan amal (chiqarish, hamma uchun tugatish).
  danger,
}

/// Qo'ng'iroq oynasidagi to'liq enli tugma (yozib olish kartasi tugmasi
/// uslubida): kamida 52 pt, nom "…" bilan kesilmaydi (sig'masa o'raladi).
/// [busy] — nom o'rnida aylana, bosilmaydi.
class CallSheetButton extends StatelessWidget {
  const CallSheetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = CallSheetButtonKind.primary,
    this.busy = false,
    this.icon,
  });

  final String label;

  /// null — nofaol (xira).
  final VoidCallback? onPressed;
  final CallSheetButtonKind kind;
  final bool busy;
  final IconData? icon;

  static const minHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      CallSheetButtonKind.primary => AppColors.dark.primary,
      CallSheetButtonKind.glass => AppColors.callOnDark.withValues(alpha: 0.12),
      CallSheetButtonKind.danger => AppColors.callDecline,
    };
    final enabled = onPressed != null && !busy;
    final glyph = icon;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null && !busy ? 0.45 : 1,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: minHeight),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: busy
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.callOnDark),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (glyph != null) ...[
                          Icon(glyph, size: 20, color: AppColors.callOnDark),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: FitText(
                            label,
                            textAlign: TextAlign.center,
                            style: CallSheetText.button,
                            minScale: 0.6,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menyu qatori ("Yana" oynasi): belgi, nom, ostida izoh (yoki xato), o'ngda
/// [trailing] ("›" — boshqa oyna ochiladi). Kamida 58 pt, matn kesilmaydi.
class CallSheetRow extends StatelessWidget {
  const CallSheetRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.error = '',
    this.onTap,
    this.danger = false,
    this.busy = false,
    this.chevron = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Xato matni (bo'sh emas — izoh o'rnida qizil; qatorni bosish — qayta urinish).
  final String error;

  /// null — nofaol (xira).
  final VoidCallback? onTap;
  final bool danger;
  final bool busy;

  /// Boshqa oyna ochiladi ("›").
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.callMissed : AppColors.callOnDark;
    final enabled = onTap != null && !busy;
    final Widget? tail = busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.callOnDark),
          )
        : error.isNotEmpty
        ? Icon(AppIcons.refresh, size: 20, color: AppColors.callOnDark.withValues(alpha: 0.8))
        : chevron
        ? Icon(AppIcons.chevronRight, size: 20, color: AppColors.callOnDark.withValues(alpha: 0.5))
        : null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  child: ExcludeSemantics(child: Icon(icon, size: 24, color: fg)),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FitText(title, style: CallSheetText.row(color: fg), minScale: 0.6),
                        if (error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: FitText(
                              error,
                              style: CallSheetText.small(alpha: 1, color: AppColors.callMissed),
                              minScale: 0.6,
                            ),
                          )
                        else if (subtitle.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: FitText(subtitle, style: CallSheetText.small(), minScale: 0.6),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 44, child: tail == null ? null : Center(child: tail)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Qatorlar orasidagi ingichka chiziq (belgi ustunidan keyin).
class CallSheetDivider extends StatelessWidget {
  const CallSheetDivider({super.key, this.indent = 52});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: indent),
    child: Divider(height: 1, thickness: 0.6, color: AppColors.callOnDark.withValues(alpha: 0.1)),
  );
}

/// Tasdiq oynasining tarkibi — ilovadagi `ActionSheet` qoidalari, qo'ng'iroq
/// ranglarida: tepada jonli belgi ([icon], `AppIcons.duo*`) yoki [glyph],
/// o'rtada sarlavha va izoh, [children], xato matni, pastda to'liq enli
/// asosiy tugma va "Orqaga". Sig'masa matn suriladi, tugmalar doim ko'rinadi.
///
/// [danger] — qaytarib bo'lmaydigan amal: belgi va asosiy tugma qizil.
/// [busy] — asosiy tugmada aylana; "Orqaga" va oynani yopish to'xtaydi.
class CallSheetBody extends StatelessWidget {
  const CallSheetBody({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.icon,
    this.glyph,
    this.lead = '',
    this.children = const [],
    this.error = '',
    this.danger = false,
    this.busy = false,
  });

  final IconData? icon;
  final Widget? glyph;
  final String title;
  final String lead;
  final List<Widget> children;
  final String error;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final String cancelLabel;
  final VoidCallback? onCancel;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final badge = icon;
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (glyph != null) ...[Center(child: glyph), const SizedBox(height: 14)],
        if (badge != null && glyph == null) ...[
          Center(
            child: IconBadge(icon: badge, size: 64, color: danger ? AppColors.callMissed : AppColors.callBlueOnDark),
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          header: true,
          child: FitText(title, textAlign: TextAlign.center, style: CallSheetText.title, minScale: 0.6),
        ),
        if (lead.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(lead, textAlign: TextAlign.center, style: CallSheetText.lead()),
        ],
        if (children.isNotEmpty) ...[const SizedBox(height: 16), ...children],
        if (error.isNotEmpty) ...[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: CallSheetText.small(alpha: 1, color: AppColors.callMissed),
            ),
          ),
        ],
      ],
    );
    return PopScope(
      canPop: !busy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(child: SingleChildScrollView(child: texts)),
          const SizedBox(height: 18),
          CallSheetButton(
            label: confirmLabel,
            kind: danger ? CallSheetButtonKind.danger : CallSheetButtonKind.primary,
            busy: busy,
            onPressed: onConfirm,
          ),
          const SizedBox(height: 10),
          CallSheetButton(label: cancelLabel, kind: CallSheetButtonKind.glass, onPressed: busy ? null : onCancel),
        ],
      ),
    );
  }
}

/// Oyna sarlavhasi (o'rtada; uzun so'z sig'guncha kichrayadi — bo'linmaydi).
class CallSheetHeader extends StatelessWidget {
  const CallSheetHeader(this.text, {super.key, this.size = 18});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: FitText(
      text,
      textAlign: TextAlign.center,
      style: CallSheetText.title.copyWith(fontSize: size),
      minScale: 0.6,
    ),
  );
}

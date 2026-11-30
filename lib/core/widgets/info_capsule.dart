import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Ochiladigan "kapsula" qator (xizmat sahifasi namunasi — `image copy 38.png`,
/// 2026-11-19; 2026-11-20 dan Buyurtma sahifasida ham): ingichka chegarali
/// yumaloq qator, chapda belgi (fonsiz, bir rangli), nomi va ostida qisqa
/// qiymati ([summary] — muddat, holat), o'ngda "⌄". Bosilsa ostida
/// [child] silliq ochiladi, "⌄" aylanadi, chegara ko'kka moyil bo'ladi.
///
/// - Qiymat doim nom ostida — qatorlar bir xil ko'rinadi; uzun nom o'raladi,
///   hech narsa kesilmaydi.
/// - [child] yo'q — qator ochilmaydi va "⌄" ko'rinmaydi (faqat ma'lumot).
/// - Ichki qism birinchi marta ochilganda quriladi: undagi so'rovlar
///   (masalan, tafsilotlar ro'yxati) sahifa ochilganda emas, qator ochilganda
///   yuboriladi. Yopilgach ham daraxtda qoladi (ko'rinmaydi, bosilmaydi,
///   ekran o'quvchiga yo'q) — qayta ochilganda o'sha javob ishlatiladi.
/// - [initiallyOpen] — sahifa ochilganda ochiq turadi.
/// - "Harakatni kamaytirish"da (Android ham, iOS ham) hammasi darhol.
class InfoCapsule extends StatefulWidget {
  const InfoCapsule({
    super.key,
    required this.icon,
    required this.title,
    this.summary = '',
    this.emphasize = false,
    this.initiallyOpen = false,
    this.child,
  });

  final IconData icon;
  final String title;
  final String summary;

  /// [summary] qalin va to'q.
  final bool emphasize;
  final bool initiallyOpen;
  final Widget? child;

  @override
  State<InfoCapsule> createState() => _InfoCapsuleState();
}

class _InfoCapsuleState extends State<InfoCapsule> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: _duration, value: _open ? 1 : 0);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late bool _open = widget.initiallyOpen && widget.child != null;

  /// Bir marta ochilgan — ichki qism endi doim daraxtda.
  late bool _built = _open;

  static const _duration = Duration(milliseconds: 260);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.duration = motionDurationOf(context, _duration);
  }

  @override
  void didUpdateWidget(InfoCapsule old) {
    super.didUpdateWidget(old);
    // Ichki qismi yo'qolgan qator (masalan, muddat bitta qoldi) yopiladi.
    if (widget.child == null && _open) {
      _open = false;
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _open = !_open;
      _built = true;
    });
    if (_open) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final expandable = widget.child != null;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    final motion = motionDurationOf(context, _duration);
    final summaryStyle = widget.emphasize
        ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface)
        : theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: cs.onSurfaceVariant);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          IconTile(icon: widget.icon, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Eng uzun so'z ham sig'adi (tor ekran, katta matn — shrift biroz kichrayadi).
                FitText(widget.title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                if (widget.summary.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  FitText(widget.summary, style: summaryStyle!),
                ],
              ],
            ),
          ),
          if (expandable) ...[
            const SizedBox(width: 8),
            RotationTransition(
              turns: Tween<double>(begin: 0, end: 0.5).animate(_t),
              child: Icon(AppIcons.expand, size: 20, color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );

    return AnimatedContainer(
      duration: motion,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        borderRadius: radius,
        border: Border.all(
          color: expandable && _open ? cs.primary.withValues(alpha: dark ? 0.6 : 0.45) : cs.outlineVariant,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Semantics(
                button: expandable,
                expanded: expandable ? _open : null,
                child: expandable
                    ? InkWell(
                        onTap: _toggle,
                        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: header),
                      )
                    : header,
              ),
            ),
            if (expandable && _built)
              AnimatedBuilder(
                animation: _t,
                // Yopiq: Offstage — joy olmaydi, chizilmaydi, bosilmaydi va ekran
                // o'quvchiga ko'rinmaydi, lekin holati (va so'rov natijasi) qoladi.
                builder: (context, child) => ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: _t.value,
                    child: Offstage(
                      offstage: _c.isDismissed,
                      child: TickerMode(enabled: !_c.isDismissed, child: child!),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
                      const SizedBox(height: 12),
                      widget.child!,
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/accepting_orders_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';

/// "Buyurtma qabul qilish" — butun hisob uchun kalit (2026-11-23,
/// BACKEND_FIXES_LIVE "Accepting orders": `PUT /lawyers/me/accepting-orders
/// {enabled}`). "Xizmatlarim" tabining tepasida, oq kartada: holat belgisi
/// (2026-11-24, xizmat holatlari oilasidan: "jonli" ko'z — qabul qilinyapti,
/// pauza — to'xtatilgan), nom, holat izohi va kalit.
///
/// Butun karta bosiladi (≥ 48 pt), ekran o'quvchi bir butun o'qiydi. Kalit
/// darhol almashadi; server rad etsa — oldingi holat qaytadi va xato qisqa
/// xabarda. So'rov ketayotganda qayta bosib bo'lmaydi. Qiymat noma'lum (yo'l
/// yo'q) — karta chizilmaydi.
class AcceptingOrdersCard extends ConsumerStatefulWidget {
  const AcceptingOrdersCard({super.key, this.padding = EdgeInsets.zero});

  /// Tashqi bo'shliq — faqat karta chizilganda.
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<AcceptingOrdersCard> createState() => _AcceptingOrdersCardState();
}

class _AcceptingOrdersCardState extends ConsumerState<AcceptingOrdersCard> {
  bool _saving = false;

  Future<void> _set(bool on) async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(acceptingOrdersProvider.notifier).set(on);
      if (mounted) showSnack(context, on ? l.sellerServicesV3AcceptAllSavedOn : l.sellerServicesV3AcceptAllSavedOff);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(acceptingOrdersProvider);
    // O'qilguncha — kabinetdagi qiymat (karta sakrab chiqmasin); bu paytda bosilmaydi
    // (o'qish natijasi tanlovni bosib ketmasin).
    final cached = ref.watch(sessionProvider.select((s) => s.seller?.raw['accepting_orders']));
    final loading = async.isLoading && !async.hasValue;
    final on = async.value ?? (loading && cached is bool ? cached : null);
    if (on == null) return const SizedBox.shrink();
    final busy = _saving || loading;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final card = AppCard(
      padding: EdgeInsets.zero,
      child: MergeSemantics(
        child: InkWell(
          onTap: busy ? null : () => _set(!on),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
              child: Row(
                children: [
                  // Holat belgisi (Xizmatlarim oilasi): qabul qilinyapti — brend gradienti, pauza — kulrang.
                  AnimatedSwitcher(
                    duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                    child: ServiceStatusGlyph(
                      on ? ServiceStatusMark.live : ServiceStatusMark.paused,
                      key: ValueKey(on),
                      size: 38,
                      brand: on,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(
                          l.sellerServicesV3AcceptAllTitle,
                          minScale: 0.7,
                          style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          on ? l.sellerServicesV3AcceptAllOn : l.sellerServicesV3AcceptAllOff,
                          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Bosish joyi ≥ 48 pt; saqlanayotganda kalit nofaol (holat o'zgarmaydi).
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 60, minHeight: 48),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: AppSwitch(value: on, onChanged: busy ? null : _set),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(padding: widget.padding, child: card);
  }
}

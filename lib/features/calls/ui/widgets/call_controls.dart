import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_floating_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';

/// Boshqaruv katagidagi bitta tugma.
class CallControl {
  const CallControl(
    this.label, {
    this.icon,
    this.glyph,
    this.kind = CallButtonKind.glass,
    this.onPressed,
    this.badge = 0,
    this.badgeLabel = '',
  });

  final String label;
  final IconData? icon;
  final Widget? glyph;
  final CallButtonKind kind;

  /// null — nofaol (xira).
  final VoidCallback? onPressed;

  /// Belgi burchagidagi son ("Chat" — o'qilmagan xabarlar; 0 — yo'q).
  final int badge;

  /// Son ekran o'quvchi uchun ("3 ta yangi xabar").
  final String badgeLabel;
}

/// Qo'ng'iroq boshqaruvi — iPhone'dagidek 2 × 3 katak (tasdiqlangan prototip
/// `call_v1`): tepada Karnay · Video · Ovozsiz, pastda Chat · TUGATISH
/// (qizil) · Kichraytirish. Tanlangan (yoqilgan) tugma — oq doira, to'q belgi.
/// [dim] — qo'ng'iroq tugagan: hammasi kulrang va bosilmaydi. null katak —
/// bo'sh joy (ilova qulfi ustida Chat yo'q — Tugatish joyidan siljimaydi).
///
/// Past ekranda ([compact]) doiralar kichikroq. Yozuvlar kesilmaydi.
/// [tooltips] false — sahifa (Overlay) yo'q joyda (qulf qatlami).
class CallControls extends StatelessWidget {
  const CallControls({
    super.key,
    required this.top,
    required this.bottom,
    this.dim = false,
    this.compact = false,
    this.tooltips = true,
  });

  final List<CallControl?> top;
  final List<CallControl?> bottom;
  final bool dim;
  final bool compact;
  final bool tooltips;

  /// Doira o'lchami: oddiy va past ekran.
  static const buttonSize = 74.0;
  static const compactSize = 64.0;

  /// Sonli belgi ([CallControl.badge] > 0) — aks holda oddiy belgi.
  static Widget? _badged(CallControl c, double size) {
    final icon = c.icon;
    if (icon == null || c.badge <= 0) return null;
    return CallBadgedIcon(icon: icon, count: c.badge, size: size * 0.4, color: AppColors.callOnDark);
  }

  @override
  Widget build(BuildContext context) {
    final size = compact ? compactSize : buttonSize;
    Widget row(List<CallControl?> cells) => Row(
      children: [
        for (final c in cells)
          Expanded(
            child: c == null
                ? const SizedBox.shrink()
                : Center(
                    child: Semantics(
                      // Ekran o'quvchiga son ham aytiladi ("3 ta yangi xabar").
                      value: c.badge > 0 && c.badgeLabel.isNotEmpty ? c.badgeLabel : null,
                      child: LayoutBuilder(
                        builder: (context, box) => RingActionButton(
                          label: c.label,
                          icon: c.icon,
                          glyph: c.glyph ?? _badged(c, size),
                          kind: dim ? CallButtonKind.off : c.kind,
                          size: size,
                          iconSize: size * 0.4,
                          labelWidth: box.maxWidth - 6,
                          tooltip: tooltips,
                          onPressed: dim ? null : c.onPressed,
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(top),
          SizedBox(height: compact ? 14 : 22),
          row(bottom),
        ],
      ),
    );
  }
}

/// Video qo'ng'iroqdagi pastki panel (prototip): qorong'i shaffof kapsula
/// ichida faqat belgili doiralar — ekranni to'smasin; nomlar ekran
/// o'quvchida va bosib turilganda. Xiralashtirish (`BackdropFilter`) yo'q —
/// har kadrda video ustida qimmat (qizish qoidasi); fon zichroq.
class CallControlBar extends StatelessWidget {
  const CallControlBar({super.key, required this.cells});

  final List<CallControl> cells;

  static const height = 78.0;
  static const _button = 54.0;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: AppColors.callShade.withValues(alpha: 0.46),
      borderRadius: BorderRadius.circular(height / 2),
      border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.12), width: 0.8),
    ),
    child: Row(
      children: [
        for (final c in cells)
          Expanded(
            child: Center(
              child: RingActionButton(
                label: c.label,
                icon: c.icon,
                glyph: c.glyph,
                kind: c.kind,
                size: _button,
                iconSize: 25,
                showLabel: false,
                onPressed: c.onPressed,
              ),
            ),
          ),
      ],
    ),
  );
}

/// Ovoz qayerdan chiqadi (quloqchin ulanganda "Karnay" o'rnida "Ovoz").
enum CallAudioRoute { headset, speaker }

/// Quloqchin (simli, Bluetooth, mashina) ulanganmi va tizimdagi nomi.
@immutable
class CallHeadset {
  const CallHeadset({this.connected = false, this.name = ''});

  final bool connected;

  /// Masalan "AirPods Pro" ('' — noma'lum).
  final String name;

  @override
  bool operator ==(Object other) => other is CallHeadset && other.connected == connected && other.name == name;

  @override
  int get hashCode => Object.hash(connected, name);
}

/// Widget testlarida (va telefon bo'lmagan platformada) LiveKit qurilma
/// ro'yxatiga (native kanal) tegilmaydi.
final bool _underTest = kIsWeb || Platform.environment.containsKey('FLUTTER_TEST');

/// Quloqchin holati — qo'ng'iroq ekrani ochiq turganda (qurilmalar
/// o'zgarganda qayta o'qiladi, [CallMedia] orqali). Widget testlarida —
/// quloqchinsiz (testlar soxtasini beradi).
final callHeadsetProvider = StreamProvider.autoDispose<CallHeadset>((ref) {
  if (_underTest) return Stream.value(const CallHeadset());
  final media = ref.read(callMediaProvider);
  final out = StreamController<CallHeadset>();
  Future<void> read() async {
    var on = false;
    var name = '';
    try {
      on = await media.headsetConnected();
      if (on) {
        for (final d in await lk.Hardware.instance.audioOutputs()) {
          if (CallMedia.isHeadset(d) && d.label.trim().isNotEmpty) {
            name = d.label.trim();
            break;
          }
        }
      }
    } catch (_) {
      // Qurilma ro'yxati yo'q — quloqchinsiz deb hisoblanadi.
    }
    if (!out.isClosed) out.add(CallHeadset(connected: on, name: name));
  }

  StreamSubscription<void>? changes;
  try {
    changes = media.deviceChanges.listen((_) => unawaited(read()));
  } catch (_) {
    // O'zgarishlar oqimi yo'q — bir marta o'qiladi.
  }
  unawaited(read());
  ref.onDispose(() {
    unawaited(changes?.cancel());
    unawaited(out.close());
  });
  return out.stream;
});

/// Quloqchin ulangan bo'lsa ham karnayga majburlash (iOS'da Bluetooth
/// ustidan): qo'ng'iroq boshqaruvchisi karnayni faqat "afzal" qiladi, quloqchin
/// esa ustun turadi. [on] false — majburlash olinadi (ovoz quloqchinga qaytadi).
Future<void> forceCallSpeaker(bool on) async {
  if (_underTest) return;
  try {
    await lk.AudioManager.instance.setSpeakerOutputPreferred(on, force: on);
  } catch (_) {
    // Qurilma qo'llab-quvvatlamaydi.
  }
}

/// "Ovoz qayerdan chiqsin?" — qo'ng'iroqning suzuvchi qorong'i oynasi
/// ([CallFloatingSheet]): quloqchin (tizimdagi nomi, masalan "AirPods Pro")
/// va karnay; tanlangani ko'k ✓. Tanlansa — oyna yopiladi va [onSelect].
Future<void> showCallAudioRoute(
  BuildContext context, {
  required CallAudioRoute current,
  required String headsetName,
  required ValueChanged<CallAudioRoute> onSelect,
}) => showCallFloatingSheet<void>(
  context,
  builder: (sheet) => CallAudioRouteSheet(
    current: current,
    headsetName: headsetName,
    onSelect: (r) {
      Navigator.of(sheet).pop();
      onSelect(r);
    },
  ),
);

/// [showCallAudioRoute] oynasining o'zi (suzib turadi — chetlardan joy).
class CallAudioRouteSheet extends StatelessWidget {
  const CallAudioRouteSheet({super.key, required this.current, required this.headsetName, required this.onSelect});

  final CallAudioRoute current;

  /// Tizimdagi nomi ('' — "Quloqchin").
  final String headsetName;
  final ValueChanged<CallAudioRoute> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = [
      (
        CallAudioRoute.headset,
        AppIcons.callHeadphonesLine,
        headsetName.trim().isEmpty ? l.callsRouteHeadset : headsetName,
      ),
      (CallAudioRoute.speaker, AppIcons.callSpeakerLine, l.callsSpeaker),
    ];
    return CallFloatingSheet(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: CallSheetHeader(l.callsRouteTitle)),
            for (final (i, (route, icon, label)) in rows.indexed) ...[
              if (i > 0) const CallSheetDivider(indent: 56),
              _RouteRow(icon: icon, label: label, selected: route == current, onTap: () => onSelect(route)),
            ],
          ],
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Row(
          children: [
            SizedBox(width: 56, child: Icon(icon, size: 26, color: AppColors.callOnDark)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppText.body,
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    letterSpacing: -0.2,
                    color: AppColors.callOnDark,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: selected ? Icon(AppIcons.check, size: 22, color: AppColors.callBlueOnDark) : null,
            ),
          ],
        ),
      ),
    ),
  );
}

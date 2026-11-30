import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/app_lock_gate.dart';
import 'package:tezkor_himoya_app/features/calls/logic/device_over_lock.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/locked_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';

/// Ilova qulfi darvozasi ([AppLockGate]) qo'ng'iroq bilan — `app.dart`
/// (`MaterialApp.builder`) ishlatadi; [child] — router (`CallHost` bilan).
///
/// Qulf USTIDA qo'ng'iroq (egasi qarori 2026-11-21):
/// - ilova qulfi turganda — panel ustida qo'ng'iroq qatlami ([LockedCallLayer]):
///   kiruvchi qo'ng'iroqda faqat "Rad etish" / "Qabul qilish", davom etayotgan
///   qo'ng'iroqda faqat qo'ng'iroq tugmalari; "Qulfni ochish" — qatlam
///   yig'iladi (PIN klaviatura, tepada «Qo'ng'iroqqa qaytish · 03:12» —
///   [LockedCallReturnPill]);
/// - Android'da ilova telefon qulfi ustida ochilgan bo'lsa (to'liq ekranli
///   qo'ng'iroq, [deviceOverLockProvider]) — butun ilova ustida o'sha qatlam,
///   "Qulfni ochish" — tizimning qulf ochish oynasi.
///
/// Ikkalasida ham ma'lumot (chat, sahifalar) qulf ortida qoladi.
class CallLockGate extends ConsumerWidget {
  const CallLockGate({super.key, required this.child, this.onRevealed});

  final Widget child;

  /// [AppLockGate.onRevealed].
  final VoidCallback? onRevealed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(lockedCallPresentProvider);
    final collapsed = ref.watch(lockedCallCollapsedProvider);
    final collapse = ref.read(lockedCallCollapsedProvider.notifier);
    final overLock = ref.watch(deviceOverLockProvider);
    // Jiringlashni ilova o'zi ko'rsatmasa (tizim qo'ng'iroq UI'si) — faqat yozuv.
    final ringingElsewhere = !call && ref.watch(incomingCallWatcherProvider.select((c) => c != null));
    return Stack(
      fit: StackFit.expand,
      children: [
        // Telefon qulfi ustida: ilova (va uning ilova qulfi) chizilmaydi,
        // bosilmaydi va ekran o'quvchiga ko'rinmaydi — faqat qo'ng'iroq qatlami.
        // Tuzilma doim bir xil (holat saqlanadi), faqat bayroqlar o'zgaradi.
        TickerMode(
          enabled: !overLock,
          child: ExcludeSemantics(
            excluding: overLock,
            child: IgnorePointer(
              ignoring: overLock,
              child: Offstage(
                offstage: overLock,
                child: AppLockGate(
                  incomingCall: ringingElsewhere,
                  callLayer: call && !collapsed ? LockedCallLayer(onUnlock: collapse.collapse) : null,
                  callBanner: call && collapsed ? LockedCallReturnPill(onTap: collapse.expand) : null,
                  onRevealed: onRevealed,
                  child: child,
                ),
              ),
            ),
          ),
        ),
        if (overLock) LockedCallLayer(onUnlock: () => unawaited(ref.read(callNotifyProvider).dismissKeyguard())),
      ],
    );
  }
}

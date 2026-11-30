import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/security/lock_native_bridge.dart';

/// Ilova fonga o'tganda kontentni yashiruvchi native qatlam (iOS — oyna
/// ustidagi ko'k parda, ilovalar almashtirgich rasmi uchun; Android 13+ —
/// so'nggi ilovalar rasmi o'chiriladi) va tizim bilan bog'liq amallar.
abstract interface class PrivacyShield {
  /// [armed] — qulf yoqilgan (pardani qo'yish mumkin); [colors] — gradient.
  Future<void> setArmed(bool armed, List<Color> colors);

  /// Native pardani olib tashlash.
  Future<void> reveal({required bool animated});

  /// Ilova ustida ochiq tizim oynalarini yopish (qulflanayotganda).
  Future<void> dismissPresented();

  /// Telefonning biometrik sozlamalari.
  Future<bool> openSystemSettings();
}

class ChannelPrivacyShield implements PrivacyShield {
  const ChannelPrivacyShield(this._bridge);

  final LockNativeBridge _bridge;

  @override
  Future<void> setArmed(bool armed, List<Color> colors) =>
      _bridge.setArmed(armed, [for (final c in colors) c.toARGB32()]);

  @override
  Future<void> reveal({required bool animated}) => _bridge.reveal(animated: animated);

  @override
  Future<void> dismissPresented() => _bridge.dismissPresented();

  @override
  Future<bool> openSystemSettings() => _bridge.openSettings();
}

final privacyShieldProvider = Provider<PrivacyShield>(
  (ref) => ChannelPrivacyShield(ref.watch(lockNativeBridgeProvider)),
);

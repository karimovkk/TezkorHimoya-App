import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';

/// Ilova hozir ko'rsatayotgan kiruvchi qo'ng'iroq: `IncomingCallListener`
/// uning jiringlash boshqaruvchisini (`incomingRingProvider`) tirik ushlab
/// turgan payt. [fullScreen] — to'liq ekranli jiringlash sahifasi ochilgan
/// (bildirishnoma, qulf ekrani yoki banner bosildi); aks holda ilova ochiq
/// bo'lsa — tepada banner (tasdiqlangan prototip `call_v1`, 03).
@immutable
class RingingCall {
  const RingingCall(this.call, {this.fullScreen = false});

  final IncomingCall call;
  final bool fullScreen;
}

/// [RingingCall] (null — jiringlash yo'q). Yozadi faqat `IncomingCallListener`;
/// o'qiydi: banner (`CallHost`), qulf ustidagi qo'ng'iroq qatlami.
/// Qo'ng'iroq ID'si yadrodagi [ringingCallIdProvider] ga ham yoziladi (chat
/// o'z kartasini ko'rsatmaydi).
final ringingCallProvider = NotifierProvider<RingingCallController, RingingCall?>(RingingCallController.new);

class RingingCallController extends Notifier<RingingCall?> {
  @override
  RingingCall? build() => null;

  /// Yangi jiringlash (banner bilan).
  void show(IncomingCall call) => _set(RingingCall(call));

  /// To'liq ekranli sahifa ochildi.
  void markFullScreen(String callId) {
    final s = state;
    if (s != null && s.call.callId == callId && !s.fullScreen) _set(RingingCall(s.call, fullScreen: true));
  }

  /// Jiringlash tugadi.
  void clear() => _set(null);

  void _set(RingingCall? next) {
    // Ilova (konteyner) yopilayotganda kech kelgan chaqiruv — e'tiborsiz.
    if (!ref.mounted) return;
    state = next;
    ref.read(ringingCallIdProvider.notifier).set(next?.call.callId);
  }
}

import 'package:flutter/services.dart' show HapticFeedback;

import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';

/// Xonadagi boshqa ishtirokchi (LiveKit identity = backend `user_id`).
class RecPeer {
  const RecPeer({required this.identity, this.name = '', this.metadata});

  final String identity;
  final String name;

  /// LiveKit token metama'lumoti (JSON, `{"role": …}`).
  final String? metadata;
}

/// Yozib olish mantig'i qo'ng'iroq xonasini shu kichik interfeys orqali
/// ko'radi — LiveKit'ning o'zi ([LiveKitRecRoom]) yoki testdagi soxtasi.
/// Qo'ng'iroqlar ishi o'z ma'lumot kanalini ishlatmoqchi bo'lsa, shu
/// interfeysni o'zi amalga oshiradi.
abstract interface class RecRoom {
  /// Mening identity'm ('' — hali ulanmagan).
  String get myIdentity;

  /// Xonaga ulangan (LiveKit `connected`).
  bool get connected;

  /// Boshqa ishtirokchilar.
  List<RecPeer> get peers;

  /// Ma'lumot kanaliga yuboradi (`reliable`, mavzusiz). [to] — faqat shu
  /// identity'larga; null — hammaga. Yuborib bo'lmasa xato tashlaydi.
  Future<void> publish(RecMessage message, {List<String>? to});

  /// Yozuvga kiradigan ovoz manbalari: `local` — mikrofonim (e'lon qilingan
  /// va o'chirilmagan bo'lsagina), `r:<identity>:<trackSid>` — har obuna
  /// bo'lingan masofaviy ovoz treki.
  Map<String, PcmSource> audioSources();
}

/// Men (yozuvchi tomon).
class RecMe {
  const RecMe({required this.userId, required this.isSeller, this.name = ''});

  final String userId;

  /// Advokat/yurist (`AppUser.isSeller`): ruxsat beradi; mijozdan rozilik so'raydi.
  final bool isSeller;
  final String name;
}

/// Qo'ng'iroq (backend yozuvlari va fayl nomi uchun).
class RecCall {
  const RecCall({required this.roomId, required this.callId, this.title = '', this.video = false});

  final String roomId;
  final String callId;
  final String title;
  final bool video;
}

/// Vaqt manbai (testlarda soxtasi).
abstract interface class RecClock {
  DateTime now();
}

class SystemRecClock implements RecClock {
  const SystemRecClock();

  @override
  DateTime now() => DateTime.now();
}

/// Tebranish turi.
enum RecHaptic {
  /// Yozuv boshlandi / to'xtadi.
  medium,

  /// Kiruvchi so'rov (ruxsat yoki rozilik).
  heavy,
}

/// Standart tebranish (testlarda o'rniga yozuvchi beriladi).
void systemRecHaptic(RecHaptic kind) {
  switch (kind) {
    case RecHaptic.medium:
      HapticFeedback.mediumImpact();
    case RecHaptic.heavy:
      HapticFeedback.heavyImpact();
  }
}

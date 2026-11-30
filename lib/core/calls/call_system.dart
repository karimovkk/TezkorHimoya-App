import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tizimga bildiriladigan qo'ng'iroq (kiruvchi yoki chiquvchi).
@immutable
class CallSystemCall {
  const CallSystemCall({required this.callId, this.roomId = '', this.title = '', this.video = false});

  /// Backend `call_id` (tizim UUID'si undan yasaladi).
  final String callId;
  final String roomId;

  /// Faqat suhbatdosh ismi yoki qo'ng'iroq nomi (telefon raqami, xizmat
  /// tafsiloti yo'q).
  final String title;
  final bool video;
}

/// Qo'ng'iroq nega tugadi (tizim "Recents" va tizim UI uchun).
enum CallSystemEnd {
  /// Suhbatdosh yoki tizim tugatdi.
  remoteEnded,

  /// Javobsiz qoldi.
  unanswered,

  /// Boshqa qurilmada javob berildi.
  answeredElsewhere,

  /// Boshqa qurilmada rad etildi.
  declinedElsewhere,

  /// Ulanib bo'lmadi.
  failed,
}

/// Tizim qo'ng'iroq oynasidagi amal (native → Dart).
enum CallSystemActionKind { answer, end, mute, hold, audioActivated, audioDeactivated }

@immutable
class CallSystemAction {
  const CallSystemAction(this.kind, {this.callId = '', this.muted = false});

  final CallSystemActionKind kind;
  final String callId;

  /// [CallSystemActionKind.mute] uchun.
  final bool muted;
}

/// Telefonning o'z qo'ng'iroq interfeysi (iOS CallKit, Android Telecom) — 3-faza
/// (F3-callkit) shu interfeysni haqiqiy kanal (`tezkor/call_system`) bilan
/// amalga oshiradi va [callSystemProvider] ni almashtiradi.
///
/// Hozir — [NoCallSystem]: tizim UI yo'q, jiringlashni ilova o'zi ko'rsatadi
/// ([systemUiActive] = false), qolgan chaqiruvlar hech narsa qilmaydi.
///
/// Jiringlash dvigateli shartnomasi: [systemUiActive] true bo'lsa ilova ichidagi
/// jiringlash ekrani ochilmaydi va ilova ohangi chalinmaydi (tizim o'zi
/// jiringlaydi); qabul/rad tizimdan [actions] orqali keladi va kiruvchi
/// qo'ng'iroq boshqaruvchisiga (`IncomingRingController.accept/decline`)
/// uzatiladi.
abstract class CallSystem {
  const CallSystem();

  /// Kiruvchi qo'ng'iroqni tizim o'zi ko'rsatadi (CallKit / Telecom).
  bool get systemUiActive;

  /// Tizim oynasidagi amallar.
  Stream<CallSystemAction> get actions;

  /// Socket orqali kelgan jiringlash.
  Future<void> reportIncoming(CallSystemCall call);

  /// Men boshlagan qo'ng'iroq.
  Future<void> startOutgoing(CallSystemCall call);

  Future<void> reportConnecting(String callId);

  Future<void> reportConnected(String callId);

  Future<void> reportEnded(String callId, {CallSystemEnd reason = CallSystemEnd.remoteEnded});

  Future<void> setMuted(String callId, bool muted);
}

/// Tizim qo'ng'iroq interfeysisiz (hozirgi holat): hammasi jim.
class NoCallSystem extends CallSystem {
  const NoCallSystem();

  @override
  bool get systemUiActive => false;

  @override
  Stream<CallSystemAction> get actions => const Stream.empty();

  @override
  Future<void> reportIncoming(CallSystemCall call) async {}

  @override
  Future<void> startOutgoing(CallSystemCall call) async {}

  @override
  Future<void> reportConnecting(String callId) async {}

  @override
  Future<void> reportConnected(String callId) async {}

  @override
  Future<void> reportEnded(String callId, {CallSystemEnd reason = CallSystemEnd.remoteEnded}) async {}

  @override
  Future<void> setMuted(String callId, bool muted) async {}
}

/// Ilova bo'ylab bitta.
final callSystemProvider = Provider<CallSystem>((ref) => const NoCallSystem());

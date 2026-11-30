import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Tashkilotchi amallariga ruxsat: CallSessionOut `permissions {can_invite,
/// can_mute, can_kick, can_end}`.
///
/// Web: `normCall` → `permissions` (`lib/services/backend.ts`). Backend bermasa
/// — hammasi yopiq (web `Boolean(undefined)`): ruxsat yo'q amal ekranda
/// ko'rsatilmaydi. Backend buni LiveKit darajasida majburlamaydi — ilova o'zi
/// bo'ysunadi. Amal 403 qaytarsa, o'sha ruxsat [copyWith] bilan o'chiriladi va
/// tugma ekrandan olinadi (web `CallRoom.tsx` → `dropPerm`).
class CallPermissions {
  const CallPermissions({this.canInvite = false, this.canMute = false, this.canKick = false, this.canEnd = false});

  /// Ruxsat yo'q (oddiy qatnashchi yoki eski backend).
  static const none = CallPermissions();

  /// Odam taklif qilish (`POST .../participants`).
  final bool canInvite;

  /// Boshqa qatnashchi mikrofonini o'chirish/yoqish
  /// (`PATCH .../participants/{user} {mic_enabled}`).
  final bool canMute;

  /// Qatnashchini chiqarish (`PATCH .../participants/{user} {status: removed}`).
  final bool canKick;

  /// Uchrashuvni hamma uchun tugatish. Web'da pauza va uzaytirish ham shu
  /// ruxsatga bog'langan (`canExtend`, `canPause`).
  final bool canEnd;

  /// Kamida bitta tashkilotchi amali bor.
  bool get hasAny => canInvite || canMute || canKick || canEnd;

  CallPermissions copyWith({bool? canInvite, bool? canMute, bool? canKick, bool? canEnd}) => CallPermissions(
    canInvite: canInvite ?? this.canInvite,
    canMute: canMute ?? this.canMute,
    canKick: canKick ?? this.canKick,
    canEnd: canEnd ?? this.canEnd,
  );

  /// `permissions` obyekti (Map bo'lmasa — [none]).
  factory CallPermissions.fromJson(Object? v) {
    final d = dict(v);
    return CallPermissions(
      canInvite: boolOf(d['can_invite']),
      canMute: boolOf(d['can_mute']),
      canKick: boolOf(d['can_kick']),
      canEnd: boolOf(d['can_end']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CallPermissions &&
      other.canInvite == canInvite &&
      other.canMute == canMute &&
      other.canKick == canKick &&
      other.canEnd == canEnd;

  @override
  int get hashCode => Object.hash(canInvite, canMute, canKick, canEnd);
}

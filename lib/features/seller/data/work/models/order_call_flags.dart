import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Buyurtmadan qo'ng'iroq (audio/video) qilish mumkinmi — backend
/// bayroqlaridan, web bilan bir xil qoida:
///
/// - [canCreateCall]: `can_create_call` (bo'lmasa `calls_enabled` yoki
///   `allowed_call_types`), va `contact_unlocked != false`, xona bor, server
///   `call_create_url` ni bo'sh bermagan;
/// - [callsAllowed]: birinchi aniq bayroq — `calls_allowed`,
///   `details.calls_allowed`, `chat_state.calls_allowed`, `calls_enabled`,
///   `allowed_call_types` bo'shmi, `!calls_disabled`; hech biri bo'lmasa —
///   buyurtma yopilmagan;
/// - [types] — ruxsat etilgan turlar (`audio`, `video`), aytilmasa ikkalasi.
///
/// Web: `normMarketOrder` (`canCreateCall`, `callsAllowed`, `callTypes`),
/// `components/marketplace/order/OrderActions.tsx`.
class OrderCallFlags {
  const OrderCallFlags({
    required this.canCreateCall,
    required this.callsAllowed,
    required this.types,
    required this.explicit,
  });

  static const kinds = ['audio', 'video'];

  final bool canCreateCall;
  final bool callsAllowed;

  /// `audio` va/yoki `video` (tartib — [kinds]).
  final List<String> types;

  /// Server qo'ng'iroq bayrog'ini aniq bergan.
  final bool explicit;

  bool get audio => types.contains('audio');
  bool get video => types.contains('video');

  /// Birinchi ro'yxat (bo'sh bo'lsa ham — "hech qanday tur yo'q") yoki null.
  static List<String>? _kinds(List<Object?> values) {
    for (final v in values) {
      if (v is! List) continue;
      final got = {for (final x in v) trimmed(x).toLowerCase()};
      return kinds.where(got.contains).toList();
    }
    return null;
  }

  /// [d] — buyurtma qatori, [details] — `details`; [roomId] — buyurtma
  /// chati; [open] — buyurtma yopilmagan (bayroq bo'lmasa shu hal qiladi).
  static OrderCallFlags of(
    Map<String, dynamic> d,
    Map<String, dynamic> details, {
    required String roomId,
    required bool open,
  }) {
    final chatState = dict(d['chat'] ?? d['chat_state'] ?? details['chat_state']);
    final disabled = firstBool([chatState['calls_disabled'], d['calls_disabled']]);
    final types = _kinds([
      d['allowed_call_types'],
      d['calls_allowed'],
      details['allowed_call_types'],
      details['calls_allowed'],
      chatState['allowed_call_types'],
      chatState['calls_allowed'],
    ]);
    final enabled = firstBool([d['calls_enabled'], details['calls_enabled'], chatState['calls_enabled']]);
    final flag = firstBool([
      d['calls_allowed'],
      details['calls_allowed'],
      chatState['calls_allowed'],
      enabled,
      types?.isNotEmpty,
      disabled == null ? null : !disabled,
    ]);
    final create = d['can_create_call'] is bool
        ? d['can_create_call'] as bool
        : (enabled == true || (types?.isNotEmpty ?? false));
    final urlGate = !d.containsKey('call_create_url') || str(d['call_create_url']).trim().isNotEmpty;
    return OrderCallFlags(
      canCreateCall: create && d['contact_unlocked'] != false && roomId.isNotEmpty && urlGate,
      callsAllowed: flag ?? open,
      types: types == null || types.isEmpty ? kinds : types,
      explicit: flag != null,
    );
  }
}

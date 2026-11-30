import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Buyurtmani natija bilan yakunlash javobi (`complete-v2` yoki eski
/// `…/complete`).
///
/// Web: `normCompletion` (`marketRuntime.ts`), `completeMarketplaceOrder`
/// (`marketplace.ts`).
class OrderCompletion {
  const OrderCompletion({
    required this.status,
    required this.chatReadOnly,
    required this.callsAllowed,
    required this.ratingDeadlineAt,
    required this.legacy,
  });

  final String status;
  final bool? chatReadOnly;
  final bool? callsAllowed;
  final DateTime? ratingDeadlineAt;

  /// Eski `/marketplace/me/orders/{id}/complete` orqali yakunlangan.
  final bool legacy;

  factory OrderCompletion.fromJson(Map<String, dynamic> d) {
    final o = dict(d['order']);
    final chat = dict(d['chat'] ?? o['chat']);
    final rating = dict(d['rating'] ?? o['rating']);
    final details = dict(o['details']);
    final readOnly = d['chat_read_only'] ?? o['chat_read_only'] ?? chat['read_only'];
    final calls = d['calls_allowed'] ?? o['calls_allowed'];
    final status = trimmed(d['status'] ?? o['status']).toLowerCase();
    return OrderCompletion(
      status: status.isNotEmpty ? status : 'completed',
      chatReadOnly: readOnly is bool ? readOnly : null,
      callsAllowed: calls is bool ? calls : null,
      ratingDeadlineAt: dateOf(
        d['rating_deadline_at'] ?? rating['deadline_at'] ?? o['rating_deadline_at'] ?? details['rating_deadline_at'],
      ),
      legacy: false,
    );
  }

  /// Eski yo'l javobi: `{order: {status}}`.
  factory OrderCompletion.legacyJson(Map<String, dynamic> d) {
    final status = str(dict(d['order'])['status']).toLowerCase();
    return OrderCompletion(
      status: status.isNotEmpty ? status : 'completed',
      chatReadOnly: null,
      callsAllowed: null,
      ratingDeadlineAt: null,
      legacy: true,
    );
  }
}

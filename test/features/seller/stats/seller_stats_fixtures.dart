// "Natijalarim" (advokat bosh sahifasi) testlari va ko'rinishlari uchun soxta,
// lekin real ko'rinishdagi ma'lumot. Tarmoq yo'q: production'ga hech narsa
// ketmaydi.
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';

/// Advokatning olingan (qabul qilingan) buyurtmasi qatori
/// (`GET /marketplace/me/orders?role_view=seller`): [at] — yaratilgan vaqt.
Map<String, dynamic> statsOrderJson({
  required String id,
  DateTime? at,
  String clientId = '',
  String client = '',
  String status = 'in_progress',
  String payment = 'paid',
  String lawyer = '',
  bool replacement = false,
}) => {
  'id': id,
  'work_id': 'MP-$id',
  'status': status,
  'payment_status': payment,
  'service_title': 'Maslahat',
  'client_user_id': ?(clientId.isEmpty ? null : clientId),
  'client': {'name': ?(client.isEmpty ? null : client)},
  'lawyer_user_id': ?(lawyer.isEmpty ? null : lawyer),
  'created_at': ?at?.toUtc().toIso8601String(),
  if (replacement) 'waiting_replacement_acceptance': true,
};

SellerOrder statsOrder({
  required String id,
  DateTime? at,
  String clientId = '',
  String client = '',
  String status = 'in_progress',
  String payment = 'paid',
  String lawyer = '',
  bool replacement = false,
}) => SellerOrder.fromJson(
  statsOrderJson(
    id: id,
    at: at,
    clientId: clientId,
    client: client,
    status: status,
    payment: payment,
    lawyer: lawyer,
    replacement: replacement,
  ),
);

/// Ko'rinishlardagi faol advokat: 24 mijoz (8 haftada o'sib borgan), 38
/// buyurtma, reyting 4,8 (17 baho).
const statsSample = SellerStats(
  clients: SellerStatsCount(value: 24, series: [14, 15, 15, 17, 18, 20, 22, 24], recent: 10),
  orders: SellerStatsCount(value: 38, series: [2, 4, 3, 5, 2, 6, 4, 5], recent: 31),
  rating: SellerStatsRating.rated(4.8, reviews: 17),
);

/// [now] dan [days] kun oldingi tushlik vaqti (mahalliy).
DateTime daysAgo(DateTime now, int days) => DateTime(now.year, now.month, now.day - days, 12);

/// Ko'rinish uchun 8 haftaga yoyilgan buyurtmalar (mijozlar takrorlanadi).
List<Map<String, dynamic>> statsSampleOrders(DateTime now) {
  const plan = [
    (70, 'c1'),
    (66, 'c2'),
    (52, 'c3'),
    (50, 'c1'),
    (45, 'c4'),
    (40, 'c5'),
    (38, 'c2'),
    (33, 'c6'),
    (29, 'c7'),
    (24, 'c3'),
    (20, 'c8'),
    (16, 'c9'),
    (12, 'c10'),
    (9, 'c4'),
    (6, 'c11'),
    (3, 'c12'),
    (2, 'c13'),
    (1, 'c1'),
  ];
  return [
    for (final (i, (d, c)) in plan.indexed)
      statsOrderJson(
        id: 'so-$i',
        at: daysAgo(now, d),
        clientId: 'u-$c',
        client: 'Mijoz $c',
        status: i.isEven ? 'completed' : 'in_progress',
      ),
  ];
}

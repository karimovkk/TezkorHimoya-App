// "Natijalarim" sahifasi (advokat bosh sahifasidagi kartalar bosilganda)
// testlari va ko'rinishlari uchun soxta, lekin real ko'rinishdagi ma'lumot.
// Tarmoq yo'q: production'ga hech narsa ketmaydi.
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';

import 'seller_stats_fixtures.dart';

/// Olingan buyurtma qatori — mijoz ismi va (ixtiyoriy) telefoni bilan;
/// [phoneHidden] — server raqamni yashirgan (`phone_visible: false`).
Map<String, dynamic> resultsOrderJson({
  required String id,
  required DateTime? at,
  String clientId = '',
  String client = '',
  String phone = '',
  bool phoneHidden = false,
  String status = 'in_progress',
  String payment = 'paid',
  String title = 'Maslahat',
  num rating = 0,
}) {
  final j = statsOrderJson(id: id, at: at, clientId: clientId, client: client, status: status, payment: payment);
  j['service_title'] = title;
  j['client'] = {
    'name': ?(client.isEmpty ? null : client),
    'phone': ?(phone.isEmpty ? null : phone),
    if (phoneHidden) 'phone_visible': false,
  };
  if (rating > 0) j['rating'] = rating;
  return j;
}

SellerOrder resultsOrder({
  required String id,
  required DateTime? at,
  String clientId = '',
  String client = '',
  String phone = '',
  bool phoneHidden = false,
  String status = 'in_progress',
  String payment = 'paid',
  String title = 'Maslahat',
}) => SellerOrder.fromJson(
  resultsOrderJson(
    id: id,
    at: at,
    clientId: clientId,
    client: client,
    phone: phone,
    phoneHidden: phoneHidden,
    status: status,
    payment: payment,
    title: title,
  ),
);

/// Ko'rinish va sahifa testlari uchun: 5 mijoz (biri ismsiz), 8 buyurtma
/// (jarayonda, yakunlangan, baholangan), bittasi — javob kutayotgan
/// (sanalmaydi).
List<Map<String, dynamic>> resultsSampleOrders(DateTime now) => [
  resultsOrderJson(
    id: 'r1',
    at: daysAgo(now, 1),
    clientId: 'u-k',
    client: 'Karimova Dilfuza',
    phone: '+998901234567',
    title: 'Mehnat shartnomasi ekspertizasi',
  ),
  resultsOrderJson(
    id: 'r2',
    at: daysAgo(now, 3),
    clientId: 'u-t',
    client: 'Toshmatov Akmal',
    status: 'completed',
    title: 'Da\'vo arizasi tayyorlash',
  ),
  resultsOrderJson(
    id: 'r3',
    at: daysAgo(now, 6),
    clientId: 'u-k',
    client: 'Karimova Dilfuza',
    status: 'rated',
    rating: 5,
    title: 'Oilaviy nizo bo\'yicha maslahat',
  ),
  resultsOrderJson(
    id: 'r4',
    at: daysAgo(now, 12),
    clientId: 'u-s',
    client: 'Saidova Madina',
    phone: '+998935550011',
    phoneHidden: true,
    status: 'completed',
    title: 'Meros bo\'yicha hujjatlar',
  ),
  resultsOrderJson(id: 'r5', at: daysAgo(now, 20), clientId: 'u-x', title: 'Shartnoma tekshiruvi'),
  resultsOrderJson(
    id: 'r6',
    at: daysAgo(now, 33),
    clientId: 'u-r',
    client: 'Rahimov Bobur',
    status: 'rated',
    rating: 4,
    title: 'Yo\'l-transport hodisasi bo\'yicha maslahat',
  ),
  resultsOrderJson(
    id: 'r7',
    at: daysAgo(now, 45),
    clientId: 'u-t',
    client: 'Toshmatov Akmal',
    status: 'completed',
    title: 'Ijara shartnomasi',
  ),
  resultsOrderJson(
    id: 'r8',
    at: daysAgo(now, 70),
    clientId: 'u-k',
    client: 'Karimova Dilfuza',
    status: 'completed',
    title: 'Maslahat',
  ),
  // Javob kutayotgani yoki hali rasmiylashtirilmagani — "olingan" emas, ro'yxatda yo'q.
  resultsOrderJson(
    id: 'r9',
    at: daysAgo(now, 0),
    clientId: 'u-n',
    client: 'Yangi Mijoz',
    status: 'pending_payment',
    payment: '',
  ),
];

/// `GET /marketplace/lawyers/{id}` — ommaviy profil, mijozlar sharhlari bilan.
Map<String, dynamic> resultsPublicProfile({List<Map<String, dynamic>>? reviews}) => {
  'lawyer_name': 'Dilnoza Rahimova',
  'seller_type': 'advokat',
  'verification_badge': {'visible': true},
  'rating_status': 'rated',
  'rating': 4.8,
  'reviews_count': 17,
  'reviews':
      reviews ??
      [
        {
          'rating': 5,
          'comment': 'Tez va tushunarli javob berdi, hujjatlarni o\'z vaqtida tayyorladi.',
          'author_name': 'Karimova D.',
          'created_at': '2026-11-18T10:00:00Z',
          'seller_reply': 'Rahmat! Yana murojaat qiling.',
        },
        {'rating': 4, 'comment': 'Yaxshi maslahat.', 'created_at': '2026-11-02T10:00:00Z'},
        {'rating': 5, 'comment': '', 'author_name': 'Rahimov B.', 'created_at': '2026-10-20T10:00:00Z'},
      ],
};

/// `GET /marketplace/me/rating` — to'liq javob (omillar, ulushlar, jarimalar,
/// ko'rsatkichlar) — "Reyting tarkibi" va "Ko'rsatkichlar" uchun.
const resultsRatingJson = {
  'rating_status': 'rated',
  'public_rating': 4.8,
  'ranking_score': 87.4,
  'reviews_count': 17,
  'components': {
    'client_reviews': 92,
    'completion_rate': 100,
    'acceptance_rate': 64,
    'response_score': 78,
    'verified_experience': 55,
    'verified_achievements': 40,
  },
  'weights': {
    'client_reviews': 30,
    'completion_rate': 20,
    'acceptance_rate': 15,
    'response_score': 15,
    'verified_experience': 12.5,
    'verified_achievements': 7.5,
    'cold_start_replaces_client_reviews': false,
  },
  'penalties': {'substantiated_complaints': 1, 'complaint_points': 3},
  'metrics': {
    'completed_orders': 12,
    'terminal_orders': 15,
    'average_response_seconds': 840,
    'verified_experience_years': 6,
  },
  'calculated_at': '2026-11-21T09:30:00Z',
  'policy_version': 3,
};

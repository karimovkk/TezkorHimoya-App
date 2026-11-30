import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';

/// Xizmat sahifasidagi pasport (`GET /services/{id}/passport`): kerakli
/// hujjatlar, katalog muddatlari va "Xizmat haqida batafsil".
///
/// Ixtiyoriy ma'lumot: 404, har qanday xato yoki bo'sh pasport — null; sahifa
/// xato ko'rsatmaydi, faqat shu qatorlar chiqmaydi.
final servicePassportProvider = FutureProvider.autoDispose.family<ServicePassport?, String>((ref, serviceId) async {
  try {
    final p = await ref.read(lawyersRepositoryProvider).servicePassport(serviceId);
    return p == null || p.isEmpty ? null : p;
  } catch (_) {
    return null;
  }
});

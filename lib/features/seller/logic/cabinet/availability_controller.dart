import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_availability.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Ish vaqti va javob muddatlari (`GET/PUT /lawyers/me/availability`).
final availabilityProvider = AsyncNotifierProvider.autoDispose<AvailabilityController, SellerAvailability>(
  AvailabilityController.new,
);

class AvailabilityController extends AsyncNotifier<SellerAvailability> {
  @override
  Future<SellerAvailability> build() => ref.read(availabilityRepositoryProvider).get();

  /// Saqlaydi; xato chaqiruvchiga tashlanadi.
  Future<void> save(SellerAvailability value) async {
    final saved = await ref.read(availabilityRepositoryProvider).save(value);
    if (ref.mounted) state = AsyncData(saved);
  }
}

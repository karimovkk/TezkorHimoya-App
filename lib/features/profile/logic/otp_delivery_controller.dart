import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_settings.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// OTP kanali sozlamalari (`GET /auth/otp-delivery`).
/// null — backendda bu yo'l yo'q (404/405/501): bo'lim ko'rsatilmaydi.
final otpDeliverySettingsProvider =
    AsyncNotifierProvider.autoDispose<OtpDeliveryController, OtpDeliverySettings?>(OtpDeliveryController.new);

class OtpDeliveryController extends AsyncNotifier<OtpDeliverySettings?> {
  @override
  Future<OtpDeliverySettings?> build() async {
    try {
      return await ref.read(profileRepositoryProvider).otpDelivery();
    } on ApiError catch (e) {
      if (e.status == 404 || e.status == 405 || e.status == 501) return null;
      rethrow;
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// "Tasdiqlash so'rash" (`POST /lawyers/me/verifications {check_type: manual}`).
/// Holat — so'rov yuborilmoqdami.
final verificationRequestProvider = NotifierProvider.autoDispose<VerificationRequestController, bool>(
  VerificationRequestController.new,
);

class VerificationRequestController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Xato bo'lsa — chaqiruvchiga tashlanadi (SnackBar uchun).
  Future<void> send() async {
    if (state) return;
    state = true;
    try {
      await ref.read(cabinetRepositoryProvider).requestVerification();
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

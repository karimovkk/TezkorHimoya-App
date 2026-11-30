import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Onboarding ro'yxati (`GET /seller-onboarding/progress`). Faqat cheklangan
/// rejimdagi ekranlar kuzatadi — tasdiqlangan sotuvchi uchun so'ralmaydi.
final onboardingProgressProvider = AsyncNotifierProvider.autoDispose<OnboardingController, OnboardingProgress>(
  OnboardingController.new,
);

class OnboardingController extends AsyncNotifier<OnboardingProgress> {
  /// Onboarding hujjati: PDF/JPG/PNG, 15 MB gacha.
  static const documentExtensions = CabinetRepository.documentExtensions;
  static const documentMaxBytes = CabinetRepository.documentMaxBytes;

  @override
  Future<OnboardingProgress> build() => ref.read(cabinetRepositoryProvider).onboardingProgress();

  bool get _advocate => ref.read(sessionProvider).user?.appRole == AppRole.advocate;

  /// Hujjat yuklaydi (advokat — litsenziya, yurist — diplom), keyin ro'yxatni yangilaydi.
  Future<void> uploadDocument(UploadFile file, {void Function(double fraction)? onProgress}) async {
    final repo = ref.read(cabinetRepositoryProvider);
    await repo.uploadOnboardingDocument(file, advocate: _advocate, onProgress: onProgress);
    if (ref.mounted) ref.invalidateSelf();
  }

  /// Tekshiruvga yuboradi (qadamlar yetishmasa 422). Kabinet holati yangilanadi.
  Future<String> submit() async {
    final repo = ref.read(cabinetRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    final status = await repo.submitOnboarding();
    await session.reloadSellerAccess();
    if (ref.mounted) ref.invalidateSelf();
    return status;
  }
}

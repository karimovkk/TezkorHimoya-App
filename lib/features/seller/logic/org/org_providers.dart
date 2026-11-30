import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_lawyer.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/organization.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/org_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/org_repository.dart';

/// Tashkilotlar repozitoriysi (yagona `ApiClient` orqali).
final orgRepositoryProvider = Provider<OrgRepository>((ref) => OrgRepository(OrgApi(ref.watch(apiClientProvider))));

/// Mening tashkilotlarim (`GET /organizations`) va yangi tashkilot
/// (`POST /organizations`, web `OrganizationsPanel`).
final organizationsProvider = AsyncNotifierProvider.autoDispose<OrganizationsController, List<Organization>>(
  OrganizationsController.new,
);

class OrganizationsController extends AsyncNotifier<List<Organization>> {
  @override
  Future<List<Organization>> build() => ref.read(orgRepositoryProvider).organizations();

  /// Yaratadi va ro'yxatni qayta o'qiydi. Xato chaqiruvchiga tashlanadi.
  Future<Organization> create(OrganizationInput input) async {
    final org = await ref.read(orgRepositoryProvider).create(input);
    if (ref.mounted) {
      ref.invalidateSelf();
      try {
        await future;
      } catch (_) {
        // Ro'yxat xatosi — sahifaning o'zida.
      }
    }
    return org;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Xato holatini sahifa ko'rsatadi.
    }
  }
}

/// A'zo qo'shishda tanlanadigan mutaxassislar (`GET /lawyers`, web
/// `UserSelect`): bir marta o'qiladi, qidiruv ilovada.
final orgLawyersProvider = FutureProvider.autoDispose<List<OrgLawyer>>(
  (ref) => ref.read(orgRepositoryProvider).lawyers(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/achievements_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/availability_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/availability_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/practice_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_profile_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_profile_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_repository.dart';

/// Kabinet bo'limi repozitoriylari. Hammasi yagona `ApiClient` orqali.
final cabinetRepositoryProvider = Provider<CabinetRepository>(
  (ref) => CabinetRepository(CabinetApi(ref.watch(apiClientProvider))),
);

final sellerProfileRepositoryProvider = Provider<SellerProfileRepository>(
  (ref) => SellerProfileRepository(SellerProfileApi(ref.watch(apiClientProvider))),
);

final sellerServicesRepositoryProvider = Provider<SellerServicesRepository>(
  (ref) => SellerServicesRepository(SellerServicesApi(ref.watch(apiClientProvider))),
);

final availabilityRepositoryProvider = Provider<AvailabilityRepository>(
  (ref) => AvailabilityRepository(AvailabilityApi(ref.watch(apiClientProvider))),
);

final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => PracticeRepository(PracticeApi(ref.watch(apiClientProvider))),
);

final achievementsRepositoryProvider = Provider<AchievementsRepository>(
  (ref) => AchievementsRepository(AchievementsApi(ref.watch(apiClientProvider))),
);

final experienceRepositoryProvider = Provider<ExperienceRepository>(
  (ref) => ExperienceRepository(ExperienceApi(ref.watch(apiClientProvider))),
);

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(CategoriesApi(ref.watch(apiClientProvider))),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/activity_entry.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Xavfsizlik hodisalari (`GET /auth/security-events`, web `AccountAudit`):
/// yangi qurilma yoki IP'dan kirish, kod urinishlari. Faqat egasiga.
final securityEventsProvider = FutureProvider.autoDispose<List<ActivityEntry>>(
  (ref) => ref.read(profileRepositoryProvider).securityEvents(),
);

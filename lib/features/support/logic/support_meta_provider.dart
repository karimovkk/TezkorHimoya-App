import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/support_meta.dart';
import '../data/support_repository.dart';

/// `GET /support/meta`. Hech qachon xato bermaydi: o'qib bo'lmasa zaxira
/// ro'yxat (forma doim ishlaydi).
final supportMetaProvider = FutureProvider.autoDispose<SupportMeta>(
  (ref) => ref.read(supportRepositoryProvider).meta(),
);

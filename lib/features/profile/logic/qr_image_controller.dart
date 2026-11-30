import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';

/// Backendning nisbiy yo'lidagi QR rasm (TOTP) — Bearer bilan
/// yuklanadi. null — rasm emas.
final protectedImageProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, path) => ref.read(profileRepositoryProvider).protectedImage(path),
);

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_history.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Tajriba yozuvlari (`GET /marketplace/me/experience`). Tekshiruv natijasi
/// (`marketplace.experience_*`) kelganda qayta o'qiladi.
final experienceProvider = AsyncNotifierProvider.autoDispose<ExperienceController, List<ExperienceGroup>>(
  ExperienceController.new,
);

/// Bitta yozuvning versiyalari va operator qarorlari.
final experienceHistoryProvider = FutureProvider.autoDispose.family<ExperienceHistory, String>(
  (ref, id) => ref.read(experienceRepositoryProvider).history(id),
);

class ExperienceController extends AsyncNotifier<List<ExperienceGroup>> {
  Timer? _debounce;

  @override
  Future<List<ExperienceGroup>> build() async {
    final socket = ref.read(userSocketProvider);
    final events = socket.on('marketplace.experience_').listen((e) {
      if (str(e['event']).isNotEmpty) _reloadSoon();
    });
    final resync = socket.reconnected.listen((_) => _reloadSoon());
    ref.onDispose(() {
      events.cancel();
      resync.cancel();
      _debounce?.cancel();
    });
    return ref.read(experienceRepositoryProvider).list();
  }

  void _reloadSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (ref.mounted) ref.invalidateSelf();
    });
  }

  Future<EvidenceFile> uploadEvidence(UploadFile file, {void Function(double fraction)? onProgress}) =>
      ref.read(experienceRepositoryProvider).uploadEvidence(file, onProgress: onProgress);

  /// Yozuv yoki yangi versiya; xato chaqiruvchiga tashlanadi.
  Future<void> submit(ExperienceInput input) async {
    await ref.read(experienceRepositoryProvider).create(input);
    if (ref.mounted) ref.invalidateSelf();
  }

  /// Tekshiruvdagi versiyani bekor qiladi.
  Future<void> cancel(String id) async {
    await ref.read(experienceRepositoryProvider).cancel(id);
    if (ref.mounted) ref.invalidateSelf();
  }
}

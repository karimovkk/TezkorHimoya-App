import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/file_comment.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/file_version.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';

/// Fayl izohlari (`GET/POST /workspace/files/{id}/comments`), fayl id'si bo'yicha.
final fileCommentsProvider = AsyncNotifierProvider.autoDispose
    .family<FileCommentsController, List<FileComment>, String>(FileCommentsController.new);

/// Fayl versiyalari (`GET/POST /workspace/files/{id}/versions`), fayl id'si bo'yicha.
final fileVersionsProvider = AsyncNotifierProvider.autoDispose
    .family<FileVersionsController, List<FileVersion>, String>(FileVersionsController.new);

class FileCommentsController extends AsyncNotifier<List<FileComment>> {
  FileCommentsController(this.fileId);

  final String fileId;

  @override
  Future<List<FileComment>> build() => ref.read(workspaceRepositoryProvider).comments(fileId);

  /// Izoh qo'shadi (xato tashlanadi — maydon ostida ko'rsatiladi).
  Future<void> add(String text) async {
    final c = await ref.read(workspaceRepositoryProvider).addComment(fileId, text);
    if (!ref.mounted) return;
    final list = [...?state.value];
    if (c.id.isNotEmpty && c.text.isNotEmpty) {
      list.add(c);
      state = AsyncData(list);
    } else {
      // Javob to'liq kelmadi — ro'yxat qayta o'qiladi.
      state = AsyncData(await ref.read(workspaceRepositoryProvider).comments(fileId));
    }
  }
}

class FileVersionsController extends AsyncNotifier<List<FileVersion>> {
  FileVersionsController(this.fileId);

  final String fileId;

  @override
  Future<List<FileVersion>> build() => ref.read(workspaceRepositoryProvider).versions(fileId);

  /// Faylning hozirgi holatini izoh bilan versiya qiladi (`{note?}`).
  Future<void> add(String note) async {
    final repo = ref.read(workspaceRepositoryProvider);
    final v = await repo.addVersion(fileId, note: note);
    if (!ref.mounted) return;
    if (v.id.isEmpty) {
      state = AsyncData(await repo.versions(fileId));
      return;
    }
    state = AsyncData([v, ...?state.value?.where((x) => x.id != v.id)]);
  }
}

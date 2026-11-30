import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_tree.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_picker.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';

/// Ish fayllari daraxti (`GET /workspace/tree`), [caseId] bo'yicha ('' —
/// hamma fayllar). Amallar (papka yaratish, nom, yulduzcha, ko'chirish,
/// o'chirish) backend javobi bilan daraxtni joyida yangilaydi — butun daraxt
/// qayta so'ralmaydi; o'chirish va yuklashdan keyin xotira soni uchun daraxt
/// fonda qayta o'qiladi.
final workspaceProvider = AsyncNotifierProvider.autoDispose.family<WorkspaceController, WorkspaceTree, String>(
  WorkspaceController.new,
);

/// Yuklash cheklovlari (`GET /platform/policies`). O'qib bo'lmasa — standart qoidalar.
final workspacePolicyProvider = FutureProvider.autoDispose<WorkspacePolicy>((ref) async {
  try {
    return await ref.read(workspaceRepositoryProvider).policy();
  } catch (_) {
    return WorkspacePolicy.defaults;
  }
});

/// Telefonda hujjat skaneri bormi ("Yuklash" oynasidagi qator uchun; yo'q
/// bo'lsa — qator chizilmaydi).
final workspaceScannerProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await ref.read(workspacePickerProvider).scannerAvailable();
  } catch (_) {
    return false;
  }
});

class WorkspaceController extends AsyncNotifier<WorkspaceTree> {
  WorkspaceController(this.caseId);

  final String caseId;

  WorkspaceRepository get _repo => ref.read(workspaceRepositoryProvider);

  @override
  Future<WorkspaceTree> build() => _repo.tree(caseId: caseId);

  WorkspaceTree get _tree => state.value ?? const WorkspaceTree();

  /// Tortib yangilash: xato tashlanadi (chaqiruvchi qisqa xabar ko'rsatadi),
  /// eski ro'yxat joyida qoladi.
  Future<void> refresh() async {
    final fresh = await _repo.tree(caseId: caseId);
    state = AsyncData(fresh);
  }

  /// Fonda qayta o'qish (xotira soni); xato — jim.
  Future<void> _quietRefresh() async {
    try {
      await refresh();
    } catch (_) {}
  }

  Future<WorkspaceFolder> createFolder(String name, {String parentId = ''}) async {
    final f = await _repo.createFolder(name: name, parentId: parentId, caseId: caseId);
    // Javobda ota papka yo'q bo'lsa ham u papka ochilgan joyda ko'rinsin.
    final made = f.id.isEmpty ? f : (f.parentId.isEmpty && parentId.isNotEmpty ? f.copyWith(parentId: parentId) : f);
    if (made.id.isNotEmpty) {
      state = AsyncData(_tree.withFolder(made));
    } else {
      unawaited(_quietRefresh());
    }
    return made;
  }

  /// Faqat o'zgargan maydon yangilanadi (backend qisqa javob bersa ham joy va
  /// yulduzcha yo'qolmaydi); backend nomni o'zgartirgan bo'lsa (bo'shliqlar) — uniki.
  Future<void> rename(WsItem item, String name) async {
    final folder = item.folder;
    if (folder != null) {
      final f = await _repo.renameFolder(folder.id, name);
      _put(folder: folder.copyWith(name: f.name.isEmpty ? name : f.name));
    } else {
      final file = item.file!;
      final f = await _repo.renameFile(file.id, name);
      _put(file: file.copyWith(fileName: f.fileName.isEmpty ? name : f.fileName));
    }
  }

  Future<void> toggleStar(WsItem item) async {
    final folder = item.folder;
    if (folder != null) {
      final next = !folder.starred;
      await _repo.starFolder(folder.id, next);
      _put(folder: folder.copyWith(starred: next));
    } else {
      final file = item.file!;
      final next = !file.starred;
      await _repo.starFile(file.id, next);
      _put(file: file.copyWith(starred: next));
    }
  }

  /// [target] '' — eng yuqori daraja.
  Future<void> move(WsItem item, String target) async {
    final folder = item.folder;
    if (folder != null) {
      await _repo.moveFolder(folder.id, target);
      _put(folder: folder.copyWith(parentId: target));
    } else {
      final file = item.file!;
      await _repo.moveFile(file.id, target);
      _put(file: file.copyWith(folderId: target));
    }
  }

  /// O'chiradi; papka — ichidagilari bilan.
  Future<void> delete(WsItem item) async {
    final folder = item.folder;
    if (folder != null) {
      await _repo.deleteFolder(folder.id);
      final ids = WorkspaceIndex(_tree).subtree(folder.id)..remove('');
      state = AsyncData(_tree.without(folderIds: ids));
    } else {
      await _repo.deleteFile(item.file!.id);
      state = AsyncData(_tree.without(fileIds: {item.file!.id}));
    }
    unawaited(_quietRefresh());
  }

  /// Yuklangan fayl ro'yxatga qo'shiladi (xotira — [afterUploads] da).
  void addFile(WorkspaceFile file, {String folderId = ''}) {
    if (file.id.isEmpty) return;
    final placed = file.folderId.isEmpty && folderId.isNotEmpty ? file.copyWith(folderId: folderId) : file;
    state = AsyncData(_tree.withFile(placed));
  }

  /// Yuklash navbati tugadi: xotira soni yangilanadi.
  Future<void> afterUploads() => _quietRefresh();

  void _put({WorkspaceFolder? folder, WorkspaceFile? file}) {
    var t = _tree;
    if (folder != null) t = t.withFolder(folder);
    if (file != null) t = t.withFile(file);
    state = AsyncData(t);
  }
}

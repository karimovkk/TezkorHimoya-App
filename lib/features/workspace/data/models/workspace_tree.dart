import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_quota.dart';

/// `GET /workspace/tree[?case_id]`: hamma papka va fayl (tekis, `parent_id` /
/// `folder_id` bilan bog'langan) va xotira — bitta so'rovda. Papkalar
/// bo'ylab yurish, filtr va qidiruv shu ro'yxat ustida (web `FileManager`
/// ham har papka uchun qayta so'ramaydi).
///
/// O'chirilgan (`status: deleted`) va id'siz yozuvlar tashlanadi.
@immutable
class WorkspaceTree {
  const WorkspaceTree({this.folders = const [], this.files = const [], this.quota = WorkspaceQuota.empty});

  final List<WorkspaceFolder> folders;
  final List<WorkspaceFile> files;
  final WorkspaceQuota quota;

  factory WorkspaceTree.fromJson(Object? body) {
    final d = dict(body);
    final data = d['folders'] == null && d['files'] == null && d['data'] is Map ? dict(d['data']) : d;
    return WorkspaceTree(
      folders: [
        for (final f in mapList(data['folders'], WorkspaceFolder.fromJson))
          if (f.id.isNotEmpty && f.status != 'deleted') f,
      ],
      files: [
        for (final f in mapList(data['files'], WorkspaceFile.fromJson))
          if (f.id.isNotEmpty && f.status != 'deleted') f,
      ],
      quota: WorkspaceQuota.fromJson(dict(data['quota'])),
    );
  }

  WorkspaceTree copyWith({List<WorkspaceFolder>? folders, List<WorkspaceFile>? files, WorkspaceQuota? quota}) =>
      WorkspaceTree(folders: folders ?? this.folders, files: files ?? this.files, quota: quota ?? this.quota);

  /// Papka qo'shildi yoki yangilandi (id bo'yicha).
  WorkspaceTree withFolder(WorkspaceFolder f) {
    final i = folders.indexWhere((x) => x.id == f.id);
    final next = [...folders];
    if (i < 0) {
      next.add(f);
    } else {
      next[i] = f;
    }
    return copyWith(folders: next);
  }

  /// Fayl qo'shildi yoki yangilandi (id bo'yicha).
  WorkspaceTree withFile(WorkspaceFile f) {
    final i = files.indexWhere((x) => x.id == f.id);
    final next = [...files];
    if (i < 0) {
      next.add(f);
    } else {
      next[i] = f;
    }
    return copyWith(files: next);
  }

  /// Papkalar ([folderIds]) va ulardagi fayllar, alohida fayllar ([fileIds]) olib tashlandi.
  WorkspaceTree without({Set<String> folderIds = const {}, Set<String> fileIds = const {}}) => copyWith(
    folders: [
      for (final f in folders)
        if (!folderIds.contains(f.id)) f,
    ],
    files: [
      for (final f in files)
        if (!fileIds.contains(f.id) && !folderIds.contains(f.folderId)) f,
    ],
  );
}

import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokat/yuristning ish fayllari papkasi: `GET /workspace/tree` dagi
/// `folders[]` elementi (tekis ro'yxat, ota papka `parent_id` bilan).
///
/// Web: `normFolder` (`law/lib/services/backend.ts`).
@immutable
class WorkspaceFolder {
  const WorkspaceFolder({
    required this.id,
    required this.name,
    this.parentId = '',
    this.caseId = '',
    this.status = '',
    this.starred = false,
    this.size = 0,
    this.fileCount = 0,
    this.folderCount = 0,
    this.createdAt,
    this.clientId = '',
  });

  final String id;
  final String name;

  /// Ota papka ('' — eng yuqori daraja).
  final String parentId;

  /// Bog'langan ish ('' — umumiy fayllar).
  final String caseId;
  final String status;
  final bool starred;

  /// Ichidagi fayllar hajmi (bayt; backend hisoblaydi).
  final int size;
  final int fileCount;
  final int folderCount;
  final DateTime? createdAt;

  /// Server papkani mijozga bog'lagan bo'lsa (`client_id`; hozir bermaydi) —
  /// "Mijozlar" ichidagi mijoz papkasi.
  final String clientId;

  factory WorkspaceFolder.fromJson(Map<String, dynamic> j) => WorkspaceFolder(
    id: str(j['id']).trim(),
    name: str(pick(j, const ['name', 'title'])).trim(),
    parentId: str(j['parent_id']).trim(),
    caseId: str(j['case_id']).trim(),
    status: str(j['status']).trim().toLowerCase(),
    starred: boolOf(j['starred']),
    size: intOf(j['size']),
    fileCount: intOf(j['file_count']),
    folderCount: intOf(j['folder_count']),
    createdAt: dateOf(pick(j, const ['created_at', 'updated_at'])),
    clientId: str(pick(j, const ['client_id', 'client_user_id'])).trim(),
  );

  WorkspaceFolder copyWith({String? name, String? parentId, bool? starred}) => WorkspaceFolder(
    id: id,
    name: name ?? this.name,
    parentId: parentId ?? this.parentId,
    caseId: caseId,
    status: status,
    starred: starred ?? this.starred,
    size: size,
    fileCount: fileCount,
    folderCount: folderCount,
    createdAt: createdAt,
    clientId: clientId,
  );
}

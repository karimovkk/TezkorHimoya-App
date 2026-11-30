import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Faylga izoh: `GET /workspace/files/{id}/comments` elementi.
///
/// Web: `normComment` (`law/lib/services/backend.ts`; web'da UI yo'q).
@immutable
class FileComment {
  const FileComment({required this.id, required this.text, this.authorName = '', this.createdAt});

  final String id;
  final String text;
  final String authorName;
  final DateTime? createdAt;

  factory FileComment.fromJson(Map<String, dynamic> j) {
    final author = dict(j['author']);
    return FileComment(
      id: str(j['id']).trim(),
      text: str(pick(j, const ['text', 'content', 'body'])).trim(),
      authorName: str(pick(j, const ['author_name']) ?? pick(author, const ['name', 'full_name'])).trim(),
      createdAt: dateOf(pick(j, const ['created_at', 'updated_at'])),
    );
  }

  /// Ro'yxat javobi: eskisi tepada, yangisi pastda (suhbat tartibi).
  static List<FileComment> listFromBody(Object? body) {
    final list = [
      for (final m in listFrom(body, const ['items', 'data', 'comments']).whereType<Map>())
        FileComment.fromJson(dict(m)),
    ]..removeWhere((c) => c.id.isEmpty || c.text.isEmpty);
    list.sort((a, b) {
      final at = a.createdAt, bt = b.createdAt;
      if (at == null || bt == null) return 0;
      return at.compareTo(bt);
    });
    return list;
  }
}

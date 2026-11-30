import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Telefonda saqlangan skan ("Skanerlarim"): PDF va yon fayl (`<id>.json`).
@immutable
class SavedScan {
  const SavedScan({
    required this.id,
    required this.name,
    required this.pages,
    required this.bytes,
    required this.createdAt,
    this.thumbPath,
  });

  final String id;
  final String name;
  final int pages;

  /// PDF hajmi (bayt).
  final int bytes;
  final DateTime createdAt;

  /// Birinchi sahifa eskizi (PNG; yo'q bo'lsa — null). Yon faylga yozilmaydi.
  final String? thumbPath;

  SavedScan copyWith({String? name, int? bytes, String? thumbPath}) => SavedScan(
    id: id,
    name: name ?? this.name,
    pages: pages,
    bytes: bytes ?? this.bytes,
    createdAt: createdAt,
    thumbPath: thumbPath ?? this.thumbPath,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'pages': pages,
    'bytes': bytes,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  /// Yon fayldan; id yoki sana bo'lmasa — null.
  static SavedScan? fromJson(Map<String, dynamic> j) {
    final id = str(j['id']);
    final created = DateTime.tryParse(str(j['created_at']));
    if (id.isEmpty || created == null) return null;
    return SavedScan(
      id: id,
      name: str(j['name']),
      pages: intOf(j['pages']),
      bytes: intOf(j['bytes']),
      createdAt: created.toUtc(),
    );
  }
}

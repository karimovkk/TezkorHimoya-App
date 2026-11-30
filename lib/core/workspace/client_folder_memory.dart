import 'dart:convert';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/workspace/client_folder_names.dart';

/// Mijoz papkalari yozuvining kalitlari: asl id'lar telefonda saqlanmaydi —
/// faqat SHA-256 xeshining boshi.
abstract final class ClientFolderMemoryKeys {
  static String _hash(String salt, String value) =>
      sha256.convert(utf8.encode('$salt:$value')).toString().substring(0, 24);

  /// Advokat (hisob) kaliti.
  static String owner(String userId) => _hash('ws-client-folders-owner', userId);

  /// Mijoz kaliti.
  static String client(String clientId) => _hash('ws-client-folder', clientId);
}

/// Mijoz papkalari yozuvi ([ClientFolderRecord]) — har advokatga alohida.
/// O'qib/yozib bo'lmasa — jim (bo'sh yozuv): papka nomi bo'yicha tanish
/// baribir ishlaydi.
abstract interface class ClientFolderMemory {
  Future<ClientFolderRecord> read(String ownerKey);

  Future<void> write(String ownerKey, ClientFolderRecord record);
}

/// Telefon xotirasida (`SharedPreferences`; token yoki shaxsiy ma'lumot emas —
/// xeshlar va papka id'lari).
class PrefsClientFolderMemory implements ClientFolderMemory {
  const PrefsClientFolderMemory();

  static String _key(String owner) => 'ws_client_folders.$owner';

  @override
  Future<ClientFolderRecord> read(String ownerKey) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key(ownerKey));
      return raw == null ? ClientFolderRecord.empty : ClientFolderRecord.fromJson(jsonDecode(raw));
    } catch (_) {
      return ClientFolderRecord.empty;
    }
  }

  @override
  Future<void> write(String ownerKey, ClientFolderRecord record) async {
    try {
      await (await SharedPreferences.getInstance()).setString(_key(ownerKey), jsonEncode(record.toJson()));
    } catch (_) {}
  }
}

/// Faqat xotirada (testlar).
class MemoryClientFolderMemory implements ClientFolderMemory {
  MemoryClientFolderMemory([Map<String, ClientFolderRecord>? records]) : records = {...?records};

  final Map<String, ClientFolderRecord> records;

  @override
  Future<ClientFolderRecord> read(String ownerKey) async => records[ownerKey] ?? ClientFolderRecord.empty;

  @override
  Future<void> write(String ownerKey, ClientFolderRecord record) async => records[ownerKey] = record;
}

final clientFolderMemoryProvider = Provider<ClientFolderMemory>((ref) => const PrefsClientFolderMemory());

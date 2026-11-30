import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Ish bo'yicha AI vositalari (web `portal/CaseAiTools.tsx`, `runCaseAiTool`):
/// faqat shu ishning materiallari asosida; shaxsiy ma'lumotlarni backend
/// tashqi AI'ga yuborishdan oldin niqoblaydi.
enum CaseAiTool {
  summary('summary'),
  chronology('chronology'),
  missingDocs('missing_docs'),
  questions('questions'),
  compareVersions('compare_versions');

  const CaseAiTool(this.wire);

  /// Backend nomi (`tool`).
  final String wire;

  static CaseAiTool? tryParse(String raw) {
    for (final t in values) {
      if (t.wire == raw) return t;
    }
    return null;
  }
}

/// Vosita natijasi: `{id, result}`.
class CaseAiResult {
  const CaseAiResult({required this.id, required this.result});

  final String id;

  /// Natija matni ('' — bo'sh).
  final String result;

  factory CaseAiResult.fromJson(Object? raw) {
    final d = dict(raw);
    return CaseAiResult(id: str(d['id']).trim(), result: str(pickDefined(d, const ['result', 'text'])).trim());
  }
}

/// `POST /ai/cases/{id}/tools {tool, file_version_ids}` — javob uzoq bo'lishi
/// mumkin (AI), shuning uchun uzun kutish.
class CaseAiApi {
  const CaseAiApi(this._api);

  final ApiClient _api;

  Future<CaseAiResult> run(String caseId, CaseAiTool tool, {List<String> fileVersionIds = const []}) async =>
      CaseAiResult.fromJson(
        await _api.post(
          '/ai/cases/${enc(caseId)}/tools',
          body: {'tool': tool.wire, 'file_version_ids': fileVersionIds},
          receiveTimeout: ApiClient.longReceiveTimeout,
        ),
      );
}

final caseAiApiProvider = Provider<CaseAiApi>((ref) => CaseAiApi(ref.read(apiClientProvider)));

/// Advokat tasdiqlagan natija (telefonda).
class CaseAiApproved {
  const CaseAiApproved({required this.text, required this.at});

  final String text;
  final DateTime at;
}

/// Tasdiqlangan natijalar — telefonda (web `localStorage` kabi), lekin
/// himoyalangan xotirada (Keychain / Keystore) va foydalanuvchi bo'yicha:
/// boshqa hisob bilan kirilganda ko'rinmaydi va o'sha hisob birinchi marta
/// ishlatganda o'chiriladi. Kalit:
/// `case_ai.<foydalanuvchi>.<ish>.<vosita>`; matn 20 000 belgigacha.
/// O'qish/yozish xatosi — "yo'q" (o'qish) yoki xato (yozish).
class CaseAiStore {
  CaseAiStore([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;

  static const maxLength = 20000;

  static String key(String userId, String caseId, CaseAiTool tool) => 'case_ai.$userId.$caseId.${tool.wire}';

  /// Qaysi hisob uchun boshqa hisoblarning natijalari o'chirilgan.
  String _cleanFor = '';

  /// Ish materiali shaxsiy ma'lumot: hisob birinchi marta ishlatganda
  /// boshqa hisoblardan qolgan natijalar o'chiriladi (bir marta).
  Future<void> _own(String userId) async {
    if (userId.isEmpty || _cleanFor == userId) return;
    _cleanFor = userId;
    await wipe(keep: userId);
  }

  Future<CaseAiApproved?> read(String userId, String caseId, CaseAiTool tool) async {
    if (userId.isEmpty || caseId.isEmpty) return null;
    await _own(userId);
    try {
      final raw = await _s.read(key: key(userId, caseId, tool));
      if (raw == null || raw.isEmpty) return null;
      final d = dict(jsonDecode(raw));
      final text = str(d['t']);
      final at = dateOf(d['at']);
      if (text.isEmpty || at == null) return null;
      return CaseAiApproved(text: text, at: at);
    } catch (_) {
      return null;
    }
  }

  Future<CaseAiApproved> write(String userId, String caseId, CaseAiTool tool, String text, DateTime at) async {
    await _own(userId);
    final t = text.length > maxLength ? text.substring(0, maxLength) : text;
    await _s.write(key: key(userId, caseId, tool), value: jsonEncode({'t': t, 'at': at.toUtc().toIso8601String()}));
    return CaseAiApproved(text: t, at: at);
  }

  /// Boshqa hisoblarning natijalarini o'chiradi ([keep] bo'sh — hammasini;
  /// hisobdan chiqishda — `SecureStore.clear` dan chaqirish uchun). Xotira
  /// o'qilmasa — keyingi safar.
  Future<void> wipe({String keep = ''}) async {
    try {
      // Nusxa ustida: o'chirish paytida ro'yxat o'zgarmasin.
      final keys = (await _s.readAll()).keys.toList();
      for (final k in keys) {
        if (!k.startsWith('case_ai.')) continue;
        if (keep.isNotEmpty && k.startsWith('case_ai.$keep.')) continue;
        await _s.delete(key: k);
      }
    } catch (_) {}
  }
}

final caseAiStoreProvider = Provider<CaseAiStore>((ref) => CaseAiStore());

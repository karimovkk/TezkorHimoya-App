import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';

/// Davom etayotgan matnga o'girish ishi (MOBILE STT §6 "Persist active jobs"):
/// faqat ID'lar, til va vaqt — matn yoki fayl nomi saqlanmaydi.
@immutable
class WsSttJob {
  const WsSttJob({
    required this.fileId,
    this.jobId = '',
    this.language = WsSttLanguage.auto,
    required this.requestedAt,
  });

  final String fileId;
  final String jobId;
  final WsSttLanguage language;
  final DateTime requestedAt;

  Map<String, Object?> toJson() => {
    'source_type': 'workspace_file',
    'file_id': fileId,
    'job_id': jobId,
    'language': language.code,
    'requested_at': requestedAt.toUtc().toIso8601String(),
  };

  static WsSttJob? fromJson(Object? v) {
    final j = dict(v);
    final id = str(j['file_id']).trim();
    final at = dateOf(j['requested_at']);
    if (id.isEmpty || at == null) return null;
    return WsSttJob(
      fileId: id,
      jobId: str(j['job_id']).trim(),
      language: WsSttLanguage.parse(j['language']),
      requestedAt: at,
    );
  }
}

/// Ishlar ombori (foydalanuvchi bo'yicha). Ilova yopilib ochilganda holat
/// tiklanadi. Testlarda [wsSttJobStoreProvider] soxtasi bilan almashtiriladi.
abstract class WsSttJobStore {
  Future<List<WsSttJob>> load(String userId);

  Future<void> save(String userId, List<WsSttJob> jobs);
}

final wsSttJobStoreProvider = Provider<WsSttJobStore>((ref) => PrefsWsSttJobStore());

/// Qurilma sozlamalarida (`shared_preferences`): `workspace_stt_jobs.<user>`
/// kalitida JSON ro'yxat. Maxfiy narsa yo'q (ID'lar). Xotira ishlamasa (test,
/// buzilgan fayl) — jim: tiklash bo'lmaydi, kuzatuv baribir ishlaydi.
class PrefsWsSttJobStore implements WsSttJobStore {
  static const _prefix = 'workspace_stt_jobs.';

  /// Eng ko'pi bilan shuncha yozuv (eng yangilari).
  static const maxJobs = 100;

  /// Bundan eski yozuv — eskirgan (backend o'zi `stt_stale` bilan yopadi).
  static const keepFor = Duration(days: 2);

  @override
  Future<List<WsSttJob>> load(String userId) async {
    if (userId.isEmpty) return const [];
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('$_prefix$userId');
      if (raw == null || raw.isEmpty) return const [];
      final cutoff = DateTime.now().toUtc().subtract(keepFor);
      return [
        for (final v in listOf(jsonDecode(raw)))
          if (WsSttJob.fromJson(v) case final job? when job.requestedAt.isAfter(cutoff)) job,
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(String userId, List<WsSttJob> jobs) async {
    if (userId.isEmpty) return;
    try {
      final p = await SharedPreferences.getInstance();
      final key = '$_prefix$userId';
      if (jobs.isEmpty) {
        await p.remove(key);
        return;
      }
      final kept = jobs.length > maxJobs ? jobs.sublist(jobs.length - maxJobs) : jobs;
      await p.setString(key, jsonEncode([for (final j in kept) j.toJson()]));
    } catch (_) {
      // Xotira ishlamasa — tiklash bo'lmaydi.
    }
  }
}

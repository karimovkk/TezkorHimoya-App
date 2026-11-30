import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';

/// Yutuq formasidagi birinchi kamchilik (web `achievementIssue`); '' — tayyor.
///
/// Kalitlar tartibda: `stage`, `result`, `category`, `date` (bo'sh yoki
/// kelajakda), `description` (sozlamadagi uzunlikdan tashqari), `contacts`,
/// `uploading`, `fileErrors`, `files` (kamida bitta — backend javobi
/// 2026-10-31 §3.6), `tooMany`. Sanalar `YYYY-MM-DD`.
String achievementIssue({
  required String stage,
  required String result,
  required String categoryId,
  required String achievedOn,
  required String description,
  required AchievementConfig config,
  required String today,
  int filesDone = 0,
  bool filesUploading = false,
  bool filesFailed = false,
}) {
  if (stage.isEmpty) return 'stage';
  if (result.isEmpty) return 'result';
  if (categoryId.isEmpty) return 'category';
  if (achievedOn.isEmpty || achievedOn.compareTo(today) > 0) return 'date';
  final n = description.trim().length;
  if (n < config.descMin || (config.descMax > 0 && n > config.descMax)) return 'description';
  if (findContacts(description).isNotEmpty) return 'contacts';
  if (filesUploading) return 'uploading';
  if (filesFailed) return 'fileErrors';
  if (filesDone < achievementMinFiles(config)) return 'files';
  if (config.evidence.maxFiles > 0 && filesDone > config.evidence.maxFiles) return 'tooMany';
  return '';
}

/// Kamida nechta fayl: sozlamadagi `min_files`, lekin hech qachon 1 dan kam emas.
int achievementMinFiles(AchievementConfig config) => config.evidence.minFiles > 1 ? config.evidence.minFiles : 1;

/// Kamchilik qaysi maydonga tegishli (web `ISSUE_FIELD`).
String achievementIssueField(String issue) => switch (issue) {
  'stage' => 'process_stage',
  'result' => 'result_scope',
  'category' => 'category_id',
  'date' => 'achieved_at',
  'description' || 'contacts' => 'description',
  'files' || 'tooMany' || 'fileErrors' || 'uploading' => 'evidence',
  _ => '',
};

/// Server rad javobining joyi (web `achievementErrorOf`): maydon
/// (`achieved_at`, `category_id`, `description`, `process_stage`,
/// `result_scope`, `evidence`), butun forma (`form`), o'chgan yozuv
/// (`missing` — ro'yxat qayta o'qiladi) yoki bitta fayl qatori (`file`).
/// `achievement_` bilan boshlanmaydigan kod — null (umumiy xato matni).
({String code, String field})? achievementErrorOf(Object? e) {
  if (e is! ApiError) return null;
  final code = e.errorCode;
  final field = _achievementFields[code];
  if (field != null) return (code: code, field: field);
  return code.startsWith('achievement_') ? (code: code, field: 'form') : null;
}

const _achievementFields = {
  'achievement_future_date': 'achieved_at',
  'achievement_category_invalid': 'category_id',
  'achievement_evidence_required': 'evidence',
  'achievement_evidence_invalid': 'evidence',
  'achievement_revision_already_pending': 'form',
  'achievement_not_found': 'missing',
  'achievement_evidence_too_large': 'file',
  'achievement_evidence_type_not_allowed': 'file',
};

/// 422 maydon xatolari formadagi joyiga: `evidence_ids` — fayllar bo'limi,
/// qolganlari o'z nomi bilan (`process_stage`, `achieved_at` …). Matnlar
/// allaqachon ko'rsatishga tayyor ([fields] — `fieldErrorsOf` natijasi).
Map<String, String> achievementFieldErrors(Map<String, String> fields) => {
  for (final e in fields.entries) (e.key == 'evidence_ids' ? 'evidence' : e.key): e.value,
};

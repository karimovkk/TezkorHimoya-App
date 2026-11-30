import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'upload_problem.dart';

/// `POST /secure-chats/{room}/messages/upload` qoidalari (web
/// `lib/secureUpload.ts`): turini kengaytma belgilaydi (MIME tekshirilmaydi),
/// fayl 50 MB gacha, `.mp4`/`.mov` video 200 MB gacha, bir so'rovda bitta fayl.

const secureUploadExtensions = [
  'pdf', 'doc', 'docx', 'xls', 'xlsx', 'odt', 'rtf', 'txt', 'jpg', 'jpeg', 'png', 'heic', 'webp',
  'mp3', 'm4a', 'ogg', 'wav', 'webm', 'mp4', 'mov', 'zip',
];

/// Bir yuborishda ko'pi bilan nechta fayl.
const maxTrayFiles = 10;

String fileExtension(String name) =>
    RegExp(r'\.([a-z0-9]+)$', caseSensitive: false).firstMatch(name)?.group(1)?.toLowerCase() ?? '';

/// Video (`mp4`, `mov`) — 200 MB, qolgani (`webm` ham) — 50 MB.
int uploadLimitMb(String name) {
  final ext = fileExtension(name);
  return ext == 'mp4' || ext == 'mov' ? 200 : 50;
}

/// Yuborishdan oldingi tekshiruv. null — fayl yaroqli.
UploadProblem? uploadProblem(String name, int sizeBytes) {
  if (!secureUploadExtensions.contains(fileExtension(name))) return const UploadProblem.type();
  final mb = uploadLimitMb(name);
  return sizeBytes > mb * 1024 * 1024 ? UploadProblem.size(mb) : null;
}

/// Server rad etishi: 413 (hajm yoki joy tugadi — `quota_bytes`/`used_bytes`),
/// 415 (tur), 422 (shikastlangan arxiv). Kontakt bloki bu yerga kirmaydi.
UploadProblem? uploadRefusal(Object? error, String name) {
  if (error is! ApiError) return null;
  if (error.status == 415) return const UploadProblem.type();
  if (error.status == 422) return error.contactBlocked != null ? null : const UploadProblem.broken();
  if (error.status != 413) return null;
  final detail = error.data['detail'];
  final d = detail is Map ? dict(detail) : error.data;
  final quota = numOf(d['quota_bytes']);
  if (quota > 0) {
    return UploadProblem.quota(usedBytes: numOf(d['used_bytes']).round(), quotaBytes: quota.round());
  }
  return UploadProblem.size(uploadLimitMb(name));
}

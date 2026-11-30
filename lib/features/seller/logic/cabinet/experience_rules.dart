import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/experience_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/position_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Tajriba formasidagi birinchi kamchilik: kalit va lavozim tartibi (-1 — umumiy).
class ExperienceIssue {
  const ExperienceIssue(this.key, [this.position = -1]);

  /// `category` | `workplace` | `position` | `started` | `ended` | `description` | `contacts`.
  final String key;
  final int position;
}

/// Web `experienceIssue`. [categoryId] null — kategoriyasiz tur
/// (advokatlikdan oldingi faoliyat). Sanalar `YYYY-MM-DD`.
ExperienceIssue? experienceIssue({
  required String? categoryId,
  required String workplace,
  required List<PositionInput> positions,
  required String description,
  required String today,
}) {
  if (categoryId != null && categoryId.isEmpty) return const ExperienceIssue('category');
  if (workplace.trim().isEmpty) return const ExperienceIssue('workplace');
  for (var i = 0; i < positions.length; i++) {
    final p = positions[i];
    if (p.title.trim().isEmpty) return ExperienceIssue('position', i);
    if (p.startedOn.isEmpty || p.startedOn.compareTo(today) > 0) return ExperienceIssue('started', i);
    if (!p.isCurrent && (p.endedOn.isEmpty || p.endedOn.compareTo(p.startedOn) < 0 || p.endedOn.compareTo(today) > 0)) {
      return ExperienceIssue('ended', i);
    }
  }
  if (description.trim().length < ExperienceInput.descMin) return const ExperienceIssue('description');
  if (findContacts(description).isNotEmpty) return const ExperienceIssue('contacts');
  return null;
}

/// Tajriba dalili: PDF, JPEG, PNG, WebP, DOC, DOCX.
const experienceEvidenceExtensions = ExperienceRepository.evidenceExtensions;

/// Fayl mos emas: `type` / `size` (20 MB); mos — null.
String? experienceEvidenceIssue(UploadFile f) => ExperienceRepository.evidenceIssue(f);

/// Ro'yxatdagi ko'rinish (kapsulalar): '' — hammasi, aks holda tur
/// ([ExperienceItem.categoryKind] / [ExperienceItem.preAdvocateKind]).
/// Kirishda doim '' (2026-11-24 qoidasi: avtomatik filtr yo'q).
const experienceAllKinds = '';

/// Yozuv [view] ko'rinishiga tegishlimi.
bool experienceInView(ExperienceGroup g, String view) => view == experienceAllKinds || g.kind == view;

/// Server rad javobining joyi (web `experienceErrorOf`).
class ExperienceRefusal {
  const ExperienceRefusal({required this.code, required this.field, required this.key});

  final String code;

  /// Maydon: `category_id`, `subcategory_id`, `workplace`, `positions.0.title`
  /// … ('' — butun forma).
  final String field;

  /// Matn kaliti: kodning o'zi yoki `category` / `subcategory` (kategoriya
  /// tekshiruvlari bitta matnda).
  final String key;
}

/// Web `experienceErrorOf`: kod (`detail.code`; 413 / 415 kodsiz kelsa ham —
/// fayl hajmi / turi), maydon (`detail.field` yoki `detail.fields[0]`) va
/// matn kaliti. `experience_` bilan boshlanmaydigan (va `evidence_not_found`,
/// `verification_checklist_incomplete` bo'lmagan) kod — null.
ExperienceRefusal? experienceRefusalOf(Object? e) {
  if (e is! ApiError) return null;
  final detail = dict(e.data['detail']);
  var code = e.errorCode;
  if (code.isEmpty && e.status == 413) code = 'experience_evidence_too_large';
  if (code.isEmpty && e.status == 415) code = 'experience_evidence_type_not_allowed';
  final fields = strList(detail['fields']);
  final named = strOrNull(detail['field']) ?? (fields.isNotEmpty ? fields.first : '');
  if (code == 'experience_category_required') {
    return ExperienceRefusal(code: code, field: named.isEmpty ? 'category_id' : named, key: code);
  }
  final about = code.contains('subcategory')
      ? 'subcategory'
      : code.contains('category')
      ? 'category'
      : '';
  if (about.isNotEmpty) {
    return ExperienceRefusal(code: code, field: named.isEmpty ? '${about}_id' : named, key: about);
  }
  if (!code.startsWith('experience_') && code != 'evidence_not_found' && code != 'verification_checklist_incomplete') {
    return null;
  }
  return ExperienceRefusal(code: code, field: named, key: code);
}

/// 422 maydon xatolari lavozim tartibi bilan: `loc` = `[body, positions, 0,
/// title]` → `positions.0.title`, `[body, workplace]` → `workplace`. Matn —
/// ilova tili va yozuvida ([lang]); kod ko'rinishidagi matn tashlanadi.
Map<String, String> experienceFieldErrors(Object? e, String lang) {
  if (e is! ApiError || !e.isValidation) return const {};
  final out = <String, String>{};
  final detail = e.data['detail'];
  if (detail is List) {
    for (final item in detail) {
      final it = dict(item);
      final loc = [for (final p in listOf(it['loc'])) '$p'];
      if (loc.isNotEmpty && loc.first == 'body') loc.removeAt(0);
      final key = loc.join('.');
      final msg = localizeServerText(
        str(it['msg']).replaceFirst(RegExp(r'^value error,\s*', caseSensitive: false), '').trim(),
        lang,
      );
      if (key.isEmpty || msg.isEmpty || ApiError.isCodeLike(msg)) continue;
      out.putIfAbsent(key, () => msg);
    }
    return out;
  }
  return fieldErrorsOf(e, lang);
}

/// Lavozim davomiyligi — to'liq yil va oy ([to] bo'sh — [today] gacha). Faqat
/// lavozim yonidagi izoh (web `spanOf`); yozuvning hisobga olinadigan yillarini
/// backend o'zi hisoblaydi. Sanalar `YYYY-MM-DD`; noto'g'ri yoki teskari — null.
({int years, int months})? experienceSpan(String from, String to, DateTime today) {
  if (from.length < 10) return null;
  final a = DateTime.tryParse(from.substring(0, 10));
  final b = to.length >= 10 ? DateTime.tryParse(to.substring(0, 10)) : DateTime(today.year, today.month, today.day);
  if (a == null || b == null || b.isBefore(a)) return null;
  var months = (b.year - a.year) * 12 + (b.month - a.month);
  if (b.day < a.day) months -= 1;
  if (months < 0) months = 0;
  return (years: months ~/ 12, months: months % 12);
}

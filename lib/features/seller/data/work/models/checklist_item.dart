import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/work_file_ref.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Nazorat ro'yxati bandining holati.
enum ChecklistStatus {
  pending('pending'),
  done('done'),
  skipped('skipped_with_reason');

  const ChecklistStatus(this.wire);

  /// Backendga yuboriladigan qiymat.
  final String wire;

  /// Web `checklistStatusOf`.
  static ChecklistStatus of(Object? v) {
    final s = trimmed(v).toLowerCase();
    if (RegExp(r'^(done|completed?|finished)$').hasMatch(s)) return ChecklistStatus.done;
    if (s.startsWith('skip')) return ChecklistStatus.skipped;
    return ChecklistStatus.pending;
  }
}

/// Mijoz bandning qaysi dalilini ko'radi (`show_*_to_client`); null — band
/// aytmagan.
typedef ChecklistClientView = ({bool comment, bool images, bool files});

/// Nazorat ro'yxati bandi (advokatning to'liq ko'rinishi).
///
/// Web: `normChecklistItem`, `checklistItemRef` (`marketRuntime.ts`).
class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.key,
    required this.ref,
    required this.title,
    required this.description,
    required this.status,
    required this.required,
    required this.commentRequired,
    required this.fileRequired,
    required this.imageRequired,
    required this.verificationMethods,
    required this.skipAllowed,
    required this.comment,
    required this.files,
    required this.images,
    required this.sortOrder,
    required this.updatedAt,
    this.clientTitle = '',
    this.showToClient,
  });

  final String id;
  final String key;

  /// PATCH yo'lidagi band identifikatori (web `checklistItemRef`).
  final String ref;
  final String title;
  final String description;
  final ChecklistStatus status;
  final bool required;
  final bool commentRequired;
  final bool fileRequired;
  final bool imageRequired;

  /// `checkbox`, `comment`, `image`, `file` (server bergan tartibda emas).
  final List<String> verificationMethods;
  final bool skipAllowed;

  /// Izoh yoki o'tkazish sababi.
  final String comment;
  final List<WorkFileRef> files;
  final List<WorkFileRef> images;
  final num sortOrder;
  final DateTime? updatedAt;

  /// Band mijozga qanday nomlanadi (`client_title`; '' — aytilmagan).
  final String clientTitle;

  /// Mijoz qaysi dalilni ko'radi (null — band aytmagan).
  final ChecklistClientView? showToClient;

  /// Mijozga boshqa nom bilan ko'rinadi (advokat nomidan farqli).
  String get clientName => clientTitle.isNotEmpty && clientTitle != title ? clientTitle : '';

  static const methods = ['checkbox', 'comment', 'image', 'file'];

  factory ChecklistItem.fromJson(Map<String, dynamic> d) {
    final key = trimmed(d['key'] ?? d['item_key']);
    final required = d['required'] == true || d['is_required'] == true;
    final skip = d['skip_allowed'] ?? d['can_skip'] ?? d['allow_skip'] ?? d['skippable'];
    final methodShape = d['verification_methods'] is List;
    final got = {for (final x in listOf(d['verification_methods'])) trimmed(x).toLowerCase()};
    final executorTitle = trimmed(d['executor_title']);
    final clientTitle = trimmed(d['client_title']);
    final ownTitle = trimmed(d['title'] ?? d['name'] ?? d['label'] ?? d['text']);
    final ownId = trimmed(d['id'] ?? d['item_id'] ?? d['checklist_item_id']);
    final id = ownId.isNotEmpty ? ownId : key;
    final comment = [
      d['comment'],
      d['skip_reason'],
      d['skipped_reason'],
      d['reason'],
      d['note'],
    ].map(str).firstWhere((x) => x.trim().isNotEmpty, orElse: () => '');
    final flags = const [
      'show_comment_to_client',
      'show_images_to_client',
      'show_files_to_client',
    ].any((k) => d[k] is bool);
    List<WorkFileRef> refs(Object? v) =>
        listOf(v).map(WorkFileRef.fromJson).where((f) => f.id.isNotEmpty || f.url.isNotEmpty).toList();
    return ChecklistItem(
      id: id,
      key: key,
      ref: ownId.isNotEmpty ? ownId : (id.isNotEmpty ? id : key),
      title: ownTitle.isNotEmpty ? ownTitle : (executorTitle.isNotEmpty ? executorTitle : clientTitle),
      description: trimmed(d['description'] ?? d['hint']),
      status: ChecklistStatus.of(d['status']),
      required: required,
      commentRequired: d['comment_required'] == true,
      fileRequired: d['file_required'] == true,
      imageRequired: d['image_required'] == true,
      verificationMethods: methods.where(got.contains).toList(),
      skipAllowed: skip is bool ? skip : (methodShape || !required),
      comment: comment,
      files: refs(d['files'] ?? d['attachments']),
      images: refs(d['images'] ?? d['image_files'] ?? d['photos']),
      sortOrder: numOf(d['sort_order'] ?? d['position']),
      updatedAt: dateOf(d['updated_at'] ?? d['completed_at']),
      clientTitle: clientTitle,
      showToClient: flags
          ? (
              comment: d['show_comment_to_client'] == true,
              images: d['show_images_to_client'] == true,
              files: d['show_files_to_client'] == true,
            )
          : null,
    );
  }
}

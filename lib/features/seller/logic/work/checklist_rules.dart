import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';

/// Band uchun qanday dalil kerak/mumkin.
///
/// Web: `evidenceOf`, `itemProblems`, `checklistBlockers`
/// (`components/marketplace/order/checklistRules.ts`).
class ItemEvidence {
  const ItemEvidence({required this.comment, required this.image, required this.file});

  final bool comment;
  final bool image;
  final bool file;
}

ItemEvidence evidenceOf(ChecklistItem item) {
  final m = item.verificationMethods;
  if (m.isEmpty) return ItemEvidence(comment: true, image: item.imageRequired, file: true);
  return ItemEvidence(
    comment: m.contains('comment') || item.commentRequired,
    image: m.contains('image') || item.imageRequired,
    file: m.contains('file') || item.fileRequired,
  );
}

/// Saqlashdan oldingi tekshiruv muammolari.
enum ItemProblem { reason, comment, file, image, skip }

/// [status] ga o'tkazishda nima yetishmaydi.
List<ItemProblem> itemProblems(
  ChecklistItem item, {
  required ChecklistStatus status,
  required String comment,
  required int files,
  required int images,
}) {
  final out = <ItemProblem>[];
  final said = comment.trim().isNotEmpty;
  if (status == ChecklistStatus.skipped && !said) out.add(ItemProblem.reason);
  if (status == ChecklistStatus.skipped && !item.skipAllowed && item.status != ChecklistStatus.skipped) {
    out.add(ItemProblem.skip);
  }
  if (status == ChecklistStatus.done) {
    if (item.commentRequired && !said) out.add(ItemProblem.comment);
    if (item.imageRequired && images == 0) out.add(ItemProblem.image);
    if (item.fileRequired && files == 0) out.add(ItemProblem.file);
  }
  return out;
}

/// Yakunlashni to'sadigan bandlar: majburiy va kutilayotgan (yoki ruxsatsiz
/// o'tkazilgan).
List<ChecklistItem> checklistBlockers(OrderChecklist? c) {
  if (c == null) return const [];
  return c.items
      .where(
        (i) =>
            i.required &&
            (i.status == ChecklistStatus.pending || (i.status == ChecklistStatus.skipped && !i.skipAllowed)),
      )
      .toList();
}

/// Bandni o'tkazib yuborish varianti ko'rsatiladimi.
bool skippable(ChecklistItem item) => item.skipAllowed || item.status == ChecklistStatus.skipped;

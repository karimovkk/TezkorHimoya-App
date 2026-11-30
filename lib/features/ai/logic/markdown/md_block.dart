import 'package:tezkor_himoya_app/features/ai/logic/markdown/md_item.dart';

/// AI javobi bloki turi (`law/lib/agentAnswer.ts` `MdBlock`).
enum MdBlockType {
  /// Oddiy xatboshi.
  paragraph,

  /// Sarlavha (`#` yoki butunlay **qalin** xatboshi).
  heading,

  /// "**Qisqa javob:** ..." yoki "**Xulosa:** ..." — belgisi va matni.
  lead,

  /// Raqamli yoki belgili ro'yxat.
  list,

  /// `>` iqtibos.
  quote,

  /// Butunlay kursiv xatboshi (izoh).
  note,

  /// "_Manba: ..._" — yakuniy satr.
  footer,

  /// "**Aniqroq javob uchun:**" + ro'yxat — bosiladigan qo'shimcha savollar.
  followups,
}

/// AI javobining bitta bloki.
class MdBlock {
  const MdBlock({
    required this.type,
    this.text = '',
    this.label = '',
    this.ordered = false,
    this.start = 1,
    this.items = const [],
    this.followups = const [],
  });

  final MdBlockType type;

  /// Matn; `followups` uchun — sarlavha.
  final String text;

  /// Faqat `lead` uchun: "Qisqa javob".
  final String label;

  /// Faqat `list` uchun.
  final bool ordered;
  final int start;
  final List<MdItem> items;

  /// Faqat `followups` uchun: savollar.
  final List<String> followups;
}

/// Chatlar tarixidagi guruh: bugun, kecha, shu hafta, oldinroq
/// (`law/components/chat/ChatPage.tsx` `groupOf`).
enum AiChatGroup { today, yesterday, week, older }

/// Sanasiz chat — "oldinroq".
AiChatGroup aiChatGroupOf(DateTime? updatedAt, DateTime now) {
  if (updatedAt == null) return AiChatGroup.older;
  final d = updatedAt.toLocal();
  final n = now.toLocal();
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(n.year, n.month, n.day);
  if (day == today) return AiChatGroup.today;
  if (day == today.subtract(const Duration(days: 1))) return AiChatGroup.yesterday;
  return n.difference(d) < const Duration(days: 7) ? AiChatGroup.week : AiChatGroup.older;
}

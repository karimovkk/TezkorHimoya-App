import 'chat_entry.dart';
import 'chat_text.dart';

/// Suhbatdosh profilidagi bo'limlar (Telegram'dagidek): rasm/video, fayllar, ovozli xabarlar.
enum ChatSharedKind { media, files, voice }

/// Xonada yuborilgan rasm, fayl va ovozli xabarlar (2026-11-28, egasi: sarlavha bosilsa — Telegram'dagi profil,
/// pastda «Media · Fayllar · Ovozli»). Faqat serverdagi (yuborilgan) xabarlar, yangisidan eskisiga; o'chirilgan,
/// yashirilgan ("Faqat o'zimda o'chirish") va yuborilmaganlari yo'q. Havolalar bo'limi yo'q: mijoz ↔ advokat
/// matnida havola yuborilmaydi (kontakt tekshiruvi).
class ChatShared {
  const ChatShared({this.media = const [], this.files = const [], this.voice = const []});

  final List<MessageEntry> media;
  final List<MessageEntry> files;
  final List<MessageEntry> voice;

  List<MessageEntry> of(ChatSharedKind kind) => switch (kind) {
    ChatSharedKind.media => media,
    ChatSharedKind.files => files,
    ChatSharedKind.voice => voice,
  };

  /// Bo'sh bo'lmagan bo'limlar (Telegram'dagidek: bo'sh bo'lim ko'rsatilmaydi), tartib — media, fayllar, ovozli.
  List<ChatSharedKind> get kinds => [
    for (final k in ChatSharedKind.values)
      if (of(k).isNotEmpty) k,
  ];

  bool get isEmpty => media.isEmpty && files.isEmpty && voice.isEmpty;

  factory ChatShared.from(Iterable<ChatEntry> entries, {Set<String> hidden = const {}}) {
    final media = <MessageEntry>[];
    final files = <MessageEntry>[];
    final voice = <MessageEntry>[];
    for (final e in entries) {
      if (e is! MessageEntry) continue;
      final m = e.message;
      if (e.isLocal || e.isPending || e.isFailed || m.id.isEmpty || m.isDeleted || hidden.contains(m.id)) continue;
      if (m.messageType == 'voice') {
        voice.add(e);
        continue;
      }
      final f = m.file;
      if (f == null) continue;
      if (f.isImage || f.preview?.kind == 'video') {
        media.add(e);
      } else if (f.preview?.kind == 'audio') {
        voice.add(e);
      } else {
        files.add(e);
      }
    }
    int newest(MessageEntry a, MessageEntry b) => b.at.compareTo(a.at);
    return ChatShared(media: media..sort(newest), files: files..sort(newest), voice: voice..sort(newest));
  }
}

/// Chat ichida qidirish (Telegram'dagidek): matn va fayl nomida, katta-kichik harfsiz; natija — xabar id'lari,
/// yangisidan eskisiga (birinchisi — eng yaqini). Bo'sh so'rov yoki 2 belgidan qisqasi — hech narsa.
List<String> chatSearchHits(Iterable<ChatEntry> entries, String query, {Set<String> hidden = const {}}) {
  final q = query.trim().toLowerCase();
  if (q.length < 2) return const [];
  final hits = <MessageEntry>[];
  for (final e in entries) {
    if (e is! MessageEntry) continue;
    final m = e.message;
    if (m.id.isEmpty || m.isDeleted || hidden.contains(m.id) || e.isLocal) continue;
    final text = bodyTextOf(m).toLowerCase();
    final name = (m.file?.fileName ?? '').toLowerCase();
    if (text.contains(q) || (name.isNotEmpty && !isMachineFileName(name) && name.contains(q))) hits.add(e);
  }
  hits.sort((a, b) => b.at.compareTo(a.at));
  return [for (final e in hits) e.message.id];
}

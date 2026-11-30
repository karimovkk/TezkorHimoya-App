import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import '../../data/models/chat_urgent_record.dart';
import '../../data/models/secure_message.dart';
import '../../data/models/secure_reply.dart';
import '../../data/models/secure_room_last_message.dart';
import '../../logic/chat_kind.dart';
import '../../logic/chat_text.dart';

/// Chat ekranlari uchun tarjima qilingan yorliqlar (web `messenger/format.ts`).

/// Backend rol so'zi → yorliq. Noma'lum rol backend yozganidek, tartiblangan.
String chatRoleLabel(AppLocalizations l, String role) {
  switch (role.trim().toLowerCase()) {
    case 'client':
      return l.chatRoleClient;
    case 'seller':
    case 'lawyer':
      return l.chatRoleSeller;
    case 'advokat':
    case 'advocate':
    case 'advokat_tashkiloti':
      return l.chatRoleAdvokat;
    case 'yurist':
      return l.chatRoleYurist;
    case 'call_center':
    case 'call_center_lawyer':
      return l.chatRoleDuty;
    case 'operator':
      return l.chatRoleOperator;
  }
  return humanize(role);
}

/// Xona holati (`completed`, `closed`, ...).
String chatStatusLabel(AppLocalizations l, String status) {
  switch (status.trim().toLowerCase()) {
    case 'active':
    case 'open':
      return l.commonStatusActive;
    case 'completed':
      return l.commonStatusCompleted;
    case 'cancelled':
    case 'canceled':
      return l.commonStatusCancelled;
    case 'closed':
      return l.chatStatusClosed;
  }
  return humanize(status);
}

/// `call_center_lawyer` → `Call center lawyer`.
String humanize(String slug) {
  final s = slug.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  return s.isEmpty ? slug : s[0].toUpperCase() + s.substring(1);
}

/// Ro'yxat vaqti: bugun — soat, kecha — "Kecha", shu yil — `dd.MM`, keyin
/// to'liq sana.
String chatListTime(AppLocalizations l, DateTime? at) {
  if (at == null) return '';
  final d = at.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return formatTime(d);
  if (day == today.subtract(const Duration(days: 1))) return l.chatYesterday;
  return d.year == now.year ? DateFormat('dd.MM').format(d) : formatDate(d);
}

/// Kun ajratgichi: "Bugun", "Kecha", shu yil — "11 noyabr", keyin — yil bilan.
String chatDayLabel(AppLocalizations l, DateTime localDay, {String lang = 'uz'}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (localDay == today) return l.chatToday;
  if (localDay == today.subtract(const Duration(days: 1))) return l.chatYesterday;
  // Oy nomi ilova yozuvida (kirill, yangi lotin) — `l.localeName` dan.
  final locale = dateLocale(lang, l.localeName);
  if (localDay.year != now.year) return formatLongDate(localDay, locale);
  return formatDatePattern(localDay, 'd MMMM', locale);
}

/// Butun so'zlar bilan qisqartirilgan matn.
String excerpt(String text, [int max = 90]) {
  final s = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length <= max) return s;
  final cut = s.substring(0, max);
  final at = cut.lastIndexOf(' ');
  final base = at > max * 0.6 ? cut.substring(0, at) : cut;
  return '${base.replaceFirst(RegExp(r'[\s,.;:!?—–-]+$'), '')}…';
}

/// Avatar uchun bosh harflar.
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = words.first.characters;
  final a = first.first;
  final b = words.length > 1 ? words.last.characters.first : (first.length > 1 ? first.elementAt(1) : '');
  return (a + b).toUpperCase();
}

/// Ro'yxatdagi oxirgi xabar ko'rinishi: belgi va matn (kontaktlar yashirilgan).
({IconData? icon, String text}) chatPreview(AppLocalizations l, SecureRoomLastMessage? m) {
  if (m == null) return (icon: null, text: l.chatNoMessages);
  final raw = m.content.trim();
  final kind = m.messageType;
  if (isLegacyReaction(kind) || isHiddenNotice(kind, raw)) return (icon: null, text: l.chatOpenToRead);
  if (raw == metadataOnly) return (icon: AppIcons.lock, text: l.chatHiddenMessage);
  if (kind == 'voice') return (icon: AppIcons.mic, text: l.chatVoiceNote);
  if (kind == 'call' || kind == 'meeting' || hasCallLink(raw)) {
    return (icon: AppIcons.video, text: l.chatCallStarted);
  }
  if (kind == 'file' || (raw.isNotEmpty && isMachineFileName(raw))) {
    final img = imageNamePattern.hasMatch(raw);
    final text = raw.isEmpty || isMachineFileName(raw) ? (img ? l.chatImageGeneric : l.chatFileGeneric) : raw;
    return (icon: img ? AppIcons.image : AppIcons.document, text: text);
  }
  // Tizim xabari — backend matni (ilova yozuvida); odam yozgani o'zgarmaydi.
  final text = kind == 'system' ? serverTextIn(l, maskContacts(raw)) : maskContacts(raw);
  return (icon: null, text: text.isEmpty ? l.chatFileGeneric : text);
}

/// Bitta xabarning qisqa ko'rinishi (iqtibos, javob paneli). Kontaktlar
/// yashirilgan, qo'ng'iroq havolasi — "Video qo'ng'iroq boshlandi".
String chatMessageExcerpt(AppLocalizations l, SecureMessage m) {
  if (m.messageType == 'voice') return l.chatVoiceNote;
  if (m.messageType == 'file' || m.file != null) {
    final name = m.file?.fileName ?? '';
    return name.isEmpty ? l.chatFileGeneric : name;
  }
  if (m.content.isEmpty || m.content == metadataOnly) return l.chatHiddenQuote;
  return withCallLabel(maskContacts(m.content), l.chatCallStarted);
}

/// Iqtibos matni: asl xabar tasmada bo'lsa undan, bo'lmasa iqtibos nusxasidan.
String chatReplyExcerpt(AppLocalizations l, SecureReply r, SecureMessage? original) {
  if (original != null) return chatMessageExcerpt(l, original);
  if (r.messageType == 'voice') return l.chatVoiceNote;
  if (r.messageType == 'file') return l.chatFileGeneric;
  if (r.content.isEmpty || r.content == metadataOnly) return l.chatHiddenQuote;
  return withCallLabel(maskContacts(r.content), l.chatCallStarted);
}

/// Faqat qo'ng'iroq havolasidan iborat matn — backend qo'ng'iroq
/// boshlanganda yozadigan Zoom yoki `/secure-chats/.../join` havolasi (web
/// `callOnly`). Tasmada havola emas, "Video qo'ng'iroq boshlandi" qatori.
bool isCallLinkOnly(String text) {
  final s = text.trim();
  return s.isNotEmpty && s != metadataOnly && hasCallLink(s) && s.replaceAll(callLinkPattern, '').trim().isEmpty;
}

/// Matndagi qo'ng'iroq havolalari o'rniga [label] (havola demo yoki ilova
/// ichida ochilmaydi — qo'ng'iroq alohida tugma bilan).
String withCallLabel(String text, String label) => text.replaceAll(callLinkPattern, label);

/// Backendga yoziladigan qo'ng'iroq nomi (`POST .../calls` `title`): "Audio
/// qo'ng'iroq" / "Video qo'ng'iroq" — [lang] (`uz`/`ru`/`en`) tilida; o'zbekcha
/// doim amaldagi lotinda (backend tili), kirill yoki yangi lotin interfeysda ham.
String chatCallTitle(String lang, {required bool video}) {
  final l = lookupAppLocalizations(Locale(const {'ru', 'en'}.contains(lang) ? lang : 'uz'));
  return video ? l.chatVideoCall : l.chatAudioCall;
}

/// Qo'ng'iroq davomiyligi: "45 soniya", "12 daqiqa".
String chatCallDuration(AppLocalizations l, Duration d) {
  final s = d.inSeconds;
  if (s < 60) return l.chatCallSeconds(s < 1 ? 1 : s);
  return l.chatCallMinutes((s / 60).round());
}

/// Muallif ismi (bo'lmasa "Ishtirokchi").
String chatSenderName(AppLocalizations l, String? name) {
  final n = (name ?? '').trim();
  return n.isEmpty ? l.chatUnknownSender : n;
}

/// Ro'yxat filtri: xona turi.
String chatKindLabel(AppLocalizations l, ChatKind k) => switch (k) {
  ChatKind.urgent => l.chatKindUrgent,
  ChatKind.order => l.chatKindOrder,
  ChatKind.legalCase => l.chatKindCase,
  ChatKind.other => l.chatKindOther,
};

/// Tezkor advokat xizmati (web `svcOf`): tur tarjimasi, bo'lmasa serverning
/// nomi (ilova yozuvida), bo'lmasa tur so'zi.
String chatServiceLabel(AppLocalizations l, ChatUrgentRecord r) {
  final kind = switch (r.serviceKind) {
    'traffic_accident_consultation' => l.chatServiceTrafficAccidentConsultation,
    'express_video_consultation' => l.chatServiceExpressVideoConsultation,
    'video_consultation' => l.chatServiceVideoConsultation,
    'chat_consultation' => l.chatServiceChatConsultation,
    'second_opinion_single' => l.chatServiceSecondOpinionSingle,
    'second_opinion_group' => l.chatServiceSecondOpinionGroup,
    'urgent_consultation' => l.chatServiceUrgentConsultation,
    _ => '',
  };
  if (kind.isNotEmpty) return kind;
  return r.serviceTitle.trim().isNotEmpty ? serverTextIn(l, r.serviceTitle.trim()) : r.serviceKind;
}

/// Tezkor advokat yozuvining holati.
String chatUrgentStatusLabel(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
  'open_pool' => l.chatUrgentStatusOpenPool,
  'claimed' => l.chatUrgentStatusClaimed,
  'scheduled' => l.chatUrgentStatusScheduled,
  'in_progress' => l.chatUrgentStatusInProgress,
  'meeting_active' => l.chatUrgentStatusMeetingActive,
  'completed' => l.chatUrgentStatusCompleted,
  'cancelled' => l.chatUrgentStatusCancelled,
  'expired' => l.chatUrgentStatusExpired,
  final s => humanize(s),
};

/// Holat belgisi rangi (ilova qoidasi — faqat ko'k, to'q va kulrang; qizil —
/// bekor): jarayondagisi — ko'k, yakunlangan va muddati o'tgan — kulrang,
/// bekor qilingan — qizil. Yashil va sariq yo'q.
AppTone chatUrgentStatusTone(String status) => switch (status.trim().toLowerCase()) {
  'completed' || 'expired' => AppTone.neutral,
  'cancelled' || 'canceled' => AppTone.danger,
  _ => AppTone.info,
};

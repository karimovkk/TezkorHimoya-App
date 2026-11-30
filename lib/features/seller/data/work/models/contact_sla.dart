import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Mijoz bilan birinchi bog'lanish qanday bo'lgan (backend
/// `contact_started_channel`): buyurtma chatidagi xabar, fayl, audio yoki
/// video qo'ng'iroq. Boshqa qiymat aytilmaydi (kod ko'rsatilmaydi).
enum ContactChannel {
  chat,
  chatFile,
  audio,
  video,
  none;

  static ContactChannel of(Object? v) => switch (trimmed(v).toLowerCase()) {
    'chat' => chat,
    'chat_file' => chatFile,
    'audio' => audio,
    'video' => video,
    _ => none,
  };
}

/// Mijoz bilan bog'lanish muddati (SLA): mijoz tanlagan tezlik
/// (`contact_speed_label`), qachongacha bog'lanish kerak
/// (`contact_deadline_at`) va qachon bog'lanilgan (`contact_started_at`,
/// kanali bilan). Faqat backend vaqtlari — ilova muddat qo'ymaydi; muddat
/// o'tganini ham backend hal qiladi (sanoq tugaganda buyurtma qayta o'qiladi).
///
/// Bog'lanish — buyurtma chatidagi birinchi xabar, fayl yoki audio/video
/// qo'ng'iroq; telefon raqamini ochish, qabul qilish yoki ishni boshlash
/// bog'lanish emas.
///
/// Web: `normMarketOrder` (`contactDeadlineAt`, `contactStartedAt`,
/// `contactStartedChannel`), `components/marketplace/order/ContactSla.tsx`.
class ContactSla {
  const ContactSla({
    required this.deadlineAt,
    required this.startedAt,
    required this.channel,
    required this.speed,
    required this.speedLabel,
  });

  static const none = ContactSla(
    deadlineAt: null,
    startedAt: null,
    channel: ContactChannel.none,
    speed: '',
    speedLabel: '',
  );

  final DateTime? deadlineAt;
  final DateTime? startedAt;
  final ContactChannel channel;

  /// Mijoz tanlagan tezlik kaliti (kichik harflarda).
  final String speed;

  /// Backend matni ("1 soat ichida").
  final String speedLabel;

  /// Bog'lanilgan.
  bool get started => startedAt != null;

  static ContactSla of(Map<String, dynamic> d, Map<String, dynamic> details) {
    final speed = trimmed(d['contact_speed']).isNotEmpty
        ? trimmed(d['contact_speed'])
        : trimmed(details['contact_speed']);
    return ContactSla(
      deadlineAt: dateOf(d['contact_deadline_at'] ?? details['contact_deadline_at']),
      startedAt: dateOf(d['contact_started_at'] ?? details['contact_started_at']),
      channel: ContactChannel.of(d['contact_started_channel'] ?? details['contact_started_channel']),
      speed: speed.toLowerCase(),
      speedLabel: trimmed(d['contact_speed_label'] ?? details['contact_speed_label']),
    );
  }
}

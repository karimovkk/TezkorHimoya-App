import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service_variant.dart';

/// Katalogdagi bitta xizmat (`GET /urgent-advokat/catalog` → `services[]`).
///
/// Web: `normUrgentService`, `urgentMinutes`, `urgentChannels`
/// (`lib/services/backend.ts`).
class UrgentService {
  const UrgentService({
    required this.key,
    required this.title,
    required this.delivery,
    required this.meetingMinutes,
    required this.supportsChat,
    required this.supportsFiles,
    required this.supportsVoice,
    required this.variants,
    required this.lawyerCountMin,
    required this.lawyerCountMax,
    required this.variant,
    required this.immediateCall,
  });

  /// `service_kind` qiymati (`video_consultation`, ...).
  final String key;

  /// Backend nomi (faqat o'zbekcha). Ekranda tarjima qilingan nom afzal.
  final String title;

  /// `callcenter_pool` | `on_duty_lawyer_pool` | `callcenter_operator_schedules_group`.
  final String delivery;

  final int meetingMinutes;
  final bool supportsChat;
  final bool supportsFiles;
  final bool supportsVoice;
  final List<UrgentServiceVariant> variants;

  final int lawyerCountMin;
  final int lawyerCountMax;

  /// `ordinary` | `express` | `traffic_accident`.
  final String variant;

  /// Navbatchi advokatga darhol audio qo'ng'iroq ochiladi (express, YTH).
  final bool immediateCall;

  bool get isGroup => key == UrgentKinds.secondGroup;

  /// Yo'nalish so'raladimi (YTH uchun so'ralmaydi).
  bool get asksDirections => key != UrgentKinds.traffic;

  /// Guruhdagi advokatlar soni chegarasi — backend katalogidan (`lawyer_count_min/max`; web: `min || 2`, `max || 7`).
  /// 2026-11-27, egasi: ilova o'zi cheklamaydi — backend va web qanday bersa shunday.
  int get minLawyers => lawyerCountMin > 0 ? lawyerCountMin : 2;
  int get maxLawyers => math.max(minLawyers, lawyerCountMax > 0 ? lawyerCountMax : 7);

  /// Xizmatning aloqa kanallari: variantlar, bo'lmasa
  /// `meeting_minutes > 0` → video, aks holda chat.
  List<String> get channels {
    if (variants.isNotEmpty) {
      return variants.map((v) => v.channel).where((c) => c.isNotEmpty).toList();
    }
    return [meetingMinutes > 0 ? UrgentChannels.video : UrgentChannels.chat];
  }

  UrgentServiceVariant? variantFor(String channel) {
    for (final v in variants) {
      if (v.channel == channel) return v;
    }
    return null;
  }

  /// Uchrashuv daqiqalari: kanal varianti, bo'lmasa xizmatning o'zi.
  int minutesFor(String channel) => variantFor(channel)?.meetingMinutes ?? meetingMinutes;

  factory UrgentService.fromJson(Map<String, dynamic> j) => UrgentService(
    key: str(j['key']).trim(),
    title: str(j['title']).trim(),
    delivery: str(j['delivery']).trim(),
    meetingMinutes: intOf(j['meeting_minutes']),
    // Bayroq bo'lmasa — modul darajasidagi qiymat (true).
    supportsChat: boolOf(j['supports_chat'], true),
    supportsFiles: boolOf(j['supports_files'], true),
    supportsVoice: boolOf(j['supports_voice'], true),
    variants: mapList(j['variants'], UrgentServiceVariant.fromJson),
    lawyerCountMin: intOf(j['lawyer_count_min'], 2),
    lawyerCountMax: intOf(j['lawyer_count_max'], 7),
    variant: str(j['variant']).trim(),
    immediateCall: boolOf(j['immediate_call']),
  );
}

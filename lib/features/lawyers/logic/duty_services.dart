import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show IconData;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';

/// "Tezkor navbatchi advokat" xizmatlari Xizmatlar sahifasidagi kartalarda ham
/// (2026-11-19, foydalanuvchi talabi: "Tezkor navbatchi advokat ichidagi
/// xizmatlarni Xizmatlar sahifasidagi kategoriyalarga chiqarish kerak, faqat
/// navbatchi advokatniki ekani bilinib tursin" — kartada ko'k "Navbatchi
/// advokat" yozuvi; "24/7" belgisi kerak emas).
///
/// 2026-11-21 (v3, egasi qarori): har xizmat ALOHIDA karta — 6 ta, "Tezkor
/// navbatchi advokat" sahifasidagi tartibda: shoshilinch videokonsultatsiya,
/// YTH, advokat bilan videokonsultatsiya, chat, ikkinchi fikr — yakka advokat,
/// ikkinchi fikr — advokatlar guruhi. Bosilsa — darhol shu xizmatning sahifasi
/// (`Routes.urgentNew(kind)`); turni sahifa ichida qidirish shart emas.
enum DutyService {
  express('express_video_consultation', 'assets/images/services/urgent.png'),
  traffic('traffic_accident_consultation', 'assets/images/services/duty_traffic.png'),
  video('video_consultation', 'assets/images/services/duty_video.png'),
  chat('chat_consultation', 'assets/images/services/duty_chat.png'),
  secondSingle('second_opinion_single', 'assets/images/glyphs/scales.png'),
  secondGroup('second_opinion_group', 'assets/images/services/duty_second_opinion.png');

  const DutyService(this.kind, this.image);

  /// Backend katalogi kaliti (`service_kind`).
  final String kind;

  /// Bir rangli belgi — "Tezkor navbatchi advokat" sahifasidagi karta bilan bir
  /// xil rasm (ChatGPT'da "Xizmatlar" uslubida yasalgan).
  final String image;

  /// Rasm yuklanmasa — Phosphor belgisi.
  IconData get icon => switch (this) {
    express => AppIcons.duoBolt,
    traffic => AppIcons.duoCar,
    video => AppIcons.duoVideo,
    chat => AppIcons.duoChats,
    secondSingle => AppIcons.duoScales,
    secondGroup => AppIcons.duoUsers,
  };

  /// Kartadagi nom (Tezkor sahifasidagi bilan bir xil). Kirill chiziqchali
  /// uzun so'z ([longCompound] harfdan ko'p — "Экспресс-видеоконсультация")
  /// chiziqchadan keyin yangi qatorga o'tadi: kartalar to'ri eng uzun so'zni
  /// `minIntrinsicWidth` bilan o'lchaydi — u kirill so'zidagi chiziqchani
  /// bo'linish joyi deb bilmaydi va nomni juda kichraytirardi. Uch ustunli
  /// kartaga bunday so'z bir qatorda hech qachon sig'maydi.
  String label(AppLocalizations l) => breakCompound(switch (this) {
    express => l.urgentKindExpress,
    traffic => l.urgentKindTraffic,
    video => l.urgentKindVideo,
    chat => l.urgentKindChat,
    secondSingle => l.urgentKindSecondSingle,
    secondGroup => l.urgentKindSecondGroup,
  });

  /// Shu harfdan uzun qo'shma so'z bo'linadi.
  static const longCompound = 18;

  static final _cyrillicCompound = RegExp(r'([Ѐ-ӿ]+)-([Ѐ-ӿ]+)');

  /// [label] dagi bo'lish: faqat kirill qo'shma so'z va faqat uzuni.
  static String breakCompound(String s) =>
      s.replaceAllMapped(_cyrillicCompound, (m) => m[0]!.length > longCompound ? '${m[1]}-\n${m[2]}' : m[0]!);

  /// Sahifaga beriladigan tur: katalogda bo'lsa (yoki katalog noma'lum —
  /// yuklanmoqda yoki o'qib bo'lmadi) — [kind]; katalogda yo'q — null (karta
  /// ko'rsatilmaydi).
  String? kindIn(Set<String>? available) => available == null || available.contains(kind) ? kind : null;
}

/// Tezkor navbatchi advokat katalogidagi turlar. Yuklanmaguncha yoki o'qib
/// bo'lmasa — null: kartalar baribir ko'rinadi (sahifa xizmatni o'zi tekshiradi),
/// faqat katalogda yo'q xizmat yashiriladi.
final dutyServiceKindsProvider = FutureProvider.autoDispose<Set<String>?>((ref) async {
  try {
    return await ref.read(lawyersRepositoryProvider).dutyServiceKinds();
  } catch (_) {
    return null;
  }
});

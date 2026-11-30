import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_statuses.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';

/// "Xizmatlarim" holat belgilari (2026-11-24, egasi: "bu holatlar uchun
/// yaxshiroq icon ishlat"): bitta oila — to'la doira va ichida o'yilgan
/// belgi, "Faol" atrofida ingichka "jonli" halqa. Kod bilan chizilgan
/// (`design/glyphs/service_status/service_status_glyphs.swift`), 160×160,
/// fonsiz, bir rangli — ilova bo'yaydi.
enum ServiceStatusMark {
  /// Faol: mijozlar ko'radi va buyurtma bera oladi.
  live('service_live'),

  /// Pauzada.
  paused('service_paused'),

  /// Nofaol (mijozlarga ko'rinmaydi).
  hidden('service_hidden'),

  /// Qoidalar qabul qilinmagan.
  rules('service_rules'),

  /// Kutilmoqda: profil tekshiruvda yoki xizmat sozlamalari veb-kabinetda yakunlanmagan.
  review('service_review'),

  /// Katalogda to'xtatilgan.
  stopped('service_stopped'),

  /// Sababi noma'lum.
  unknown('service_unknown');

  const ServiceStatusMark(this.file);

  final String file;

  String get asset => 'assets/images/glyphs/$file.png';

  /// Saqlangan holatning belgisi (`active` / `paused` / `inactive`).
  static ServiceStatusMark ofStatus(String status) => switch (status) {
    ServiceStatuses.active => live,
    ServiceStatuses.paused => paused,
    _ => hidden,
  };

  /// Kartadagi holat yozuvining belgisi ([ServiceRow] guruhi va sababi).
  static ServiceStatusMark ofRow(ServiceRow row) => switch (row.group) {
    ServiceGroup.visible => live,
    ServiceGroup.paused => paused,
    ServiceGroup.hidden => switch (row.reason) {
      HiddenReason.rulesPending => rules,
      HiddenReason.setupPending => review,
      HiddenReason.inactive => hidden,
      HiddenReason.paused => paused,
      HiddenReason.catalogOff => stopped,
      HiddenReason.unverified => review,
      HiddenReason.other || null => unknown,
    },
  };
}

/// Holat belgisi: rasm `srcIn` bilan [color] ga bo'yaladi; [brand] — brend
/// ko'kidan to'qroq ko'kka o'tuvchi yumshoq gradient ("Mijozlar sizni
/// shunday ko'radi" kartalaridagidek). Ekran o'quvchidan yashirin —
/// ma'no yonidagi matnda.
class ServiceStatusGlyph extends StatelessWidget {
  const ServiceStatusGlyph(this.mark, {super.key, this.size = 20, this.color, this.brand = false});

  final ServiceStatusMark mark;
  final double size;

  /// Bir rang (standart — `primary`); [brand] bo'lsa e'tiborga olinmaydi.
  final Color? color;
  final bool brand;

  /// Brend gradienti ([base] — tema ko'ki).
  static Gradient gradientOf(Color base) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color.lerp(base, Colors.white, 0.18)!, base, Color.lerp(base, AppColors.brandInk, 0.25)!],
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final image = Image.asset(
      mark.asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: brand ? Colors.white : (color ?? cs.primary),
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (!brand) return image;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => gradientOf(cs.primary).createShader(r),
      child: image,
    );
  }
}

/// Forma to'plami (2026-11-24, egasi: "shablon g'alati bo'lib qolgan" —
/// kulrang KATTA HARF sarlavhali oddiy ro'yxat-formalar o'rniga). Bitta
/// import:
///
/// ```dart
/// import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
/// ```
///
/// - `FormScaffold` — sahifa: `AppBar` (sarlavha bosh surilgach chiqadi),
///   `FormHero`, bo'limlar (navbat bilan paydo bo'ladi), pastda `FormSaveBar`;
/// - `FormHero` — katta fonsiz glif, sarlavha (Onest 24 w700), bir gap;
/// - `FormSection` — oq karta va oddiy yozuvli sarlavha (16 w600), qatorlar
///   orasida ichkaridan chiziq; `framed: false` — kartasiz;
/// - `FormFieldRow` — tanlanadigan qiymat (glif, yorliq, qiymat, "›", xato);
/// - `FormTextRow` — o'sha ko'rinishda qator ichidagi matn maydoni;
/// - `FormChoiceCards` / `FormChoice` — tur va holat uchun glifli kartalar;
/// - `FormQuickChips` — bir qatorli tezkor tanlovlar ("Bugun / Ertaga");
/// - `FormSaveBar` / `FormSaveState` — bitta asosiy tugma: kutish, ✓.
library;

export 'form_choice_cards.dart';
export 'form_field_row.dart';
export 'form_hero.dart';
export 'form_quick_chips.dart';
export 'form_save_bar.dart';
export 'form_scaffold.dart';
export 'form_section.dart';
export 'form_text_row.dart';

import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';

/// Har soniyada qayta chiziladigan qolgan vaqt (muddat o'tsa — `onExpired`
/// bir marta chaqiriladi). Yangilangan buyurtma yangi muddat olib kelsa,
/// hisob qaytadan boshlanadi.
///
/// 2026-11-20 dan umumiy [CaseCountdown] (core) — advokat sanoqlari ham shu;
/// mijoz buyurtmalarida `warnBelow` berilmaydi (sanoq rangi o'zgarmaydi).
///
/// Web: `useCountdown` (`law/lib/useCountdown.ts`, muddatga bog'liq).
typedef OrderCountdown = CaseCountdown;

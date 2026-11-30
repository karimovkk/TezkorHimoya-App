import 'package:material_ui/material_ui.dart';

/// Ildiz navigator: ekran ustidan ochiladigan sahifalar (pastki menyusiz) va
/// ilova darajasidagi navigatsiya (kiruvchi qo'ng'iroq) uchun.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Ilova darajasidagi SnackBar'lar uchun.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>(debugLabel: 'messenger');

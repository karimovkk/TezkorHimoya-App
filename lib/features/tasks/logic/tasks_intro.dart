import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// "Vazifalarim" tanishtiruvi (robotli oyna va ko'rsatkichlar) o'zi
/// ochilishi mumkinmi. Widget testlarida (`FLUTTER_TEST`) va dizayn
/// sayohatlarida (`--dart-define=HOME_TOUR=false` — bosh sahifa
/// tanishtiruvi bilan bitta kalit) o'chiq: ular sahifani bosib yuradi.
/// Tanishtiruvning o'z testlari buni almashtiradi. "?" tugmasi doim ishlaydi.
final tasksIntroEnabledProvider = Provider<bool>(
  (ref) => Env.homeTour && !Platform.environment.containsKey('FLUTTER_TEST'),
);

/// Tanishtiruvni kim ko'rgani — har hisobga bir marta o'zi ochiladi.
abstract class TasksIntroSeen {
  bool seen(String userId);
  Future<void> markSeen(String userId);
}

/// [TasksIntroSeen] qurilma sozlamalarida (`Prefs`, faqat foydalanuvchi id'lari).
final tasksIntroSeenProvider = Provider<TasksIntroSeen>((ref) => _PrefsIntroSeen(ref));

class _PrefsIntroSeen implements TasksIntroSeen {
  _PrefsIntroSeen(this._ref);

  final Ref _ref;

  @override
  bool seen(String userId) => _ref.read(prefsProvider).tasksIntroSeen(userId);

  @override
  Future<void> markSeen(String userId) => _ref.read(prefsProvider).setTasksIntroSeen(userId);
}

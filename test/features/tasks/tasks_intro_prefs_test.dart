import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_intro.dart';

// "Vazifalarim" tanishtiruvi har hisobga bir marta o'zi ochiladi: kim ko'rgani
// qurilma sozlamalarida (faqat foydalanuvchi id'lari, oxirgi 8 tasi).

void main() {
  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
  });

  test('seen per user; survives a new Prefs; keeps the last 8 accounts', () async {
    final prefs = Prefs(await SharedPreferences.getInstance());
    expect(prefs.tasksIntroSeen('u-1'), isFalse);
    expect(prefs.tasksIntroSeen(''), isFalse);
    await prefs.setTasksIntroSeen('u-1');
    await prefs.setTasksIntroSeen('');
    expect(prefs.tasksIntroSeen('u-1'), isTrue);
    expect(prefs.tasksIntroSeen('u-2'), isFalse, reason: 'another account sees it once too');

    final again = Prefs(await SharedPreferences.getInstance());
    expect(again.tasksIntroSeen('u-1'), isTrue, reason: 'stored, not only in memory');

    for (var i = 2; i <= 9; i++) {
      await again.setTasksIntroSeen('u-$i');
    }
    expect(again.tasksIntroSeen('u-1'), isFalse, reason: 'the oldest drops out');
    expect(again.tasksIntroSeen('u-9'), isTrue);
    // Takroriy belgi ro'yxatni cho'zmaydi.
    await again.setTasksIntroSeen('u-9');
    expect(again.tasksIntroSeen('u-2'), isTrue);
  });

  test('the provider reads and writes through Prefs; switched off in widget tests', () async {
    final prefs = Prefs(await SharedPreferences.getInstance());
    final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    final store = container.read(tasksIntroSeenProvider);
    expect(store.seen('u-seller'), isFalse);
    await store.markSeen('u-seller');
    expect(store.seen('u-seller'), isTrue);
    expect(prefs.tasksIntroSeen('u-seller'), isTrue);
    expect(container.read(tasksIntroEnabledProvider), isFalse, reason: 'FLUTTER_TEST');
  });
}

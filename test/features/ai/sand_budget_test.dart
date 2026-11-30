import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_budget.dart';

/// Qum halqasi zarralari soni qurilma xotirasiga qarab: 6 GB+ — 12 000,
/// 4 GB va kam — 5 000; xotira yangi plaginsiz o'lchanadi.
void main() {
  const gib = 1024 * 1024 * 1024;

  test('6 GB and more keep the approved 12 000 grains; 4 GB and less get 5 000', () {
    expect(SandBudget.fullGrains, 12000);
    expect(SandBudget.lightGrains, 5000);
    // Telefonlar ko'rsatadigan haqiqiy qiymatlar (marketing "4 GB" ≈ 3,6–4 GiB).
    for (final mem in [2.8, 3.6, 3.9, 4.0]) {
      expect(SandBudget.grainsFor((mem * gib).round()), SandBudget.lightGrains, reason: '$mem GiB');
    }
    for (final mem in [5.5, 5.8, 7.5, 16.0]) {
      expect(SandBudget.grainsFor((mem * gib).round()), SandBudget.fullGrains, reason: '$mem GiB');
    }
    expect(SandBudget.grainsFor(null), SandBudget.fullGrains, reason: 'unknown — the approved look');
    expect(SandBudget.grainsFor(0), SandBudget.fullGrains);
  });

  test('widget tests always get the full count (result does not depend on the machine)', () {
    expect(SandBudget.grains, SandBudget.fullGrains);
    SandBudget.debugGrains = 777;
    addTearDown(() => SandBudget.debugGrains = null);
    expect(SandBudget.grains, 777);
  });

  test('the memory probe reads this machine (macOS: sysctl hw.memsize, Linux: /proc/meminfo)', () {
    final mem = deviceMemoryBytes();
    if (Platform.isMacOS || Platform.isLinux) {
      expect(mem, isNotNull);
      expect(mem!, greaterThan(gib));
      expect(mem, lessThan(1024 * gib));
    } else {
      expect(mem, anyOf(isNull, greaterThan(gib)));
    }
  });
}

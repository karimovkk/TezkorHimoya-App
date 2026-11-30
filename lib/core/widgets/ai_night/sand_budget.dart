import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_field.dart';

/// AI sahifasidagi qum halqasi nechta zarradan iborat bo'lishi (2026-11-21,
/// unumdorlik tekshiruvi — telefon qizimasin): operativ xotirasi 6 GB va
/// undan ko'p qurilmada — tasdiqlangan [fullGrains] (12 000), 4 GB va
/// kamida — [lightGrains] (5 000; yorug'ligi [SandField] da tenglashtiriladi).
///
/// Xotira yangi plaginsiz, sinxron o'lchanadi ([deviceMemoryBytes]): iOS —
/// `sysctlbyname("hw.memsize")` (`NSProcessInfo.physicalMemory` ham shuni
/// o'qiydi), Android — `/proc/meminfo` dagi `MemTotal`. Simulyator — Mac
/// xotirasini ko'rsatadi (to'liq). Widget testlarida (`FLUTTER_TEST`) — doim
/// to'liq (natija qurilmaga bog'liq bo'lmasin).
abstract final class SandBudget {
  static const fullGrains = SandField.defaultCount;
  static const lightGrains = 5000;

  /// Shundan kam xotira — "yengil" qurilma: 4 GB li telefonlar 3,6–4 GiB,
  /// 6 GB lilar 5,5 GiB dan ko'p ko'rsatadi.
  static const lightBelowBytes = 5 * 1024 * 1024 * 1024;

  /// [memoryBytes] xotirali qurilma uchun zarralar soni (noma'lum — to'liq).
  static int grainsFor(int? memoryBytes) =>
      memoryBytes != null && memoryBytes > 0 && memoryBytes < lightBelowBytes ? lightGrains : fullGrains;

  /// Shu qurilma uchun (bir marta o'lchanadi).
  static int get grains => debugGrains ?? (_grains ??= _measure());
  static int? _grains;

  /// Testlar uchun: qurilmadan qat'i nazar shu son.
  @visibleForTesting
  static int? debugGrains;

  static int _measure() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return fullGrains;
    return grainsFor(deviceMemoryBytes());
  }
}

/// Qurilmaning umumiy operativ xotirasi (bayt) yoki null (aniqlab bo'lmasa).
/// Sinxron va arzon (~0,1 ms): iOS/macOS — `sysctlbyname("hw.memsize")`,
/// Android/Linux — `/proc/meminfo`.
int? deviceMemoryBytes() {
  try {
    if (Platform.isIOS || Platform.isMacOS) return _sysctlMemsize();
    if (Platform.isAndroid || Platform.isLinux) return _procMemTotal();
  } catch (_) {
    // O'qib bo'lmadi (masalan, tizim cheklovi) — standart qiymat ishlatiladi.
  }
  return null;
}

/// `/proc/meminfo`: `MemTotal:  3779748 kB`.
int? _procMemTotal() {
  final text = File('/proc/meminfo').readAsStringSync();
  final kb = RegExp(r'^MemTotal:\s+(\d+)\s*kB', multiLine: true).firstMatch(text)?.group(1);
  final v = kb == null ? null : int.tryParse(kb);
  return v == null || v <= 0 ? null : v * 1024;
}

typedef _SysctlC = Int32 Function(Pointer<Uint8>, Pointer<Uint64>, Pointer<IntPtr>, Pointer<Void>, IntPtr);
typedef _SysctlDart = int Function(Pointer<Uint8>, Pointer<Uint64>, Pointer<IntPtr>, Pointer<Void>, int);
typedef _MallocC = Pointer<Void> Function(IntPtr);
typedef _MallocDart = Pointer<Void> Function(int);
typedef _FreeC = Void Function(Pointer<Void>);
typedef _FreeDart = void Function(Pointer<Void>);

/// `int sysctlbyname(const char *name, void *oldp, size_t *oldlenp, void *newp, size_t newlen)`
/// (libSystem; `size_t` — 64 bitli qurilmalarda `IntPtr` bilan bir xil).
int? _sysctlMemsize() {
  final lib = DynamicLibrary.process();
  final sysctl = lib.lookupFunction<_SysctlC, _SysctlDart>('sysctlbyname');
  final malloc = lib.lookupFunction<_MallocC, _MallocDart>('malloc');
  final free = lib.lookupFunction<_FreeC, _FreeDart>('free');
  const name = 'hw.memsize';
  // Bitta blok: [0, 8) — natija (uint64), [8, 16) — uning uzunligi (size_t),
  // [16, …) — nom (C satr). malloc 16 baytga tekislaydi.
  final block = malloc(16 + name.length + 1);
  if (block == nullptr) return null;
  try {
    final out = block.cast<Uint64>();
    final len = Pointer<IntPtr>.fromAddress(block.address + 8);
    final cName = Pointer<Uint8>.fromAddress(block.address + 16);
    for (var i = 0; i < name.length; i++) {
      cName[i] = name.codeUnitAt(i);
    }
    cName[name.length] = 0;
    out.value = 0;
    len.value = 8;
    final rc = sysctl(cName, out, len, nullptr, 0);
    final bytes = out.value;
    return rc == 0 && len.value == 8 && bytes > 0 ? bytes : null;
  } finally {
    free(block);
  }
}

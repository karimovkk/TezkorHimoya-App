import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scans_revision.dart';

/// "Skanerlarim" ro'yxati.
class ScansView {
  const ScansView({required this.items, required this.totalBytes});

  /// Eng yangisi birinchi.
  final List<SavedScan> items;
  final int totalBytes;

  bool get isEmpty => items.isEmpty;

  ScansView withItems(List<SavedScan> items) =>
      ScansView(items: items, totalBytes: items.fold<int>(0, (sum, s) => sum + s.bytes));
}

/// Shu hisobning telefondagi skanerlari ([ScansStore]). Yangi skan saqlanganda
/// ([scansRevisionProvider]) o'zi yangilanadi. Tarmoqqa hech narsa so'ralmaydi.
final scansProvider = AsyncNotifierProvider.autoDispose<ScansController, ScansView>(ScansController.new);

class ScansController extends AsyncNotifier<ScansView> {
  String _userId = '';

  @override
  Future<ScansView> build() async {
    _userId = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    ref.watch(scansRevisionProvider);
    return _load();
  }

  Future<ScansView> _load() async {
    if (_userId.isEmpty) return const ScansView(items: [], totalBytes: 0);
    final items = await ref.read(scansStoreProvider).list(_userId);
    return const ScansView(items: [], totalBytes: 0).withItems(items);
  }

  /// Qayta o'qish (xatoda ham ro'yxat yo'qolmaydi — `AsyncValue` oldingi qiymatni saqlaydi).
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_load);
    if (ref.mounted) state = next;
  }

  /// PDF fayli (yo'q bo'lsa — null).
  Future<File?> pdfOf(String id) => ref.read(scansStoreProvider).pdfOf(_userId, id);

  /// Nomini o'zgartiradi. Xato tashlaydi (ekran qisqa xabar ko'rsatadi).
  Future<void> rename(String id, String name) async {
    final saved = await ref.read(scansStoreProvider).rename(_userId, id, ScanNames.clean(name));
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(current.withItems([for (final s in current.items) s.id == id ? saved : s]));
  }

  /// O'chiradi. Xato tashlaydi.
  Future<void> delete(String id) async {
    await ref.read(scansStoreProvider).delete(_userId, id);
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData(
      current.withItems([
        for (final s in current.items)
          if (s.id != id) s,
      ]),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/ai/pro_ai_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';

typedef ClientQuestion = ({String text, String why});

/// "Mijozga savollar" holati (MD 2026-11-26 §5): savollar, tanlanganlari (boshida hammasi), kutish yoki xato.
class ClientQuestionsState {
  const ClientQuestionsState({this.loading = false, this.items = const [], this.picked = const {}, this.error});

  static const idle = ClientQuestionsState();

  final bool loading;
  final List<ClientQuestion> items;
  final Set<int> picked;
  final ProAiError? error;

  bool get ready => items.isNotEmpty;

  /// Chatga qo'yiladigan matn: tanlangan savollar raqamlangan ro'yxat bo'lib (yuborilmaydi — qoralama).
  String draft() {
    final chosen = [
      for (final (i, q) in items.indexed)
        if (picked.contains(i)) q.text,
    ];
    if (chosen.length == 1) return chosen.single;
    return [for (final (i, t) in chosen.indexed) '${i + 1}. $t'].join('\n');
  }
}

/// Faqat "Savollarni tayyorlash" bosilganda so'raladi; sahifadan chiqilsa (autoDispose) tashlanadi.
final clientQuestionsProvider = NotifierProvider.autoDispose
    .family<ClientQuestionsController, ClientQuestionsState, String>(ClientQuestionsController.new);

class ClientQuestionsController extends Notifier<ClientQuestionsState> {
  ClientQuestionsController(this.orderId);

  final String orderId;
  int _gen = 0;

  @override
  ClientQuestionsState build() => ClientQuestionsState.idle;

  Future<void> load() async {
    if (state.loading) return;
    final gen = ++_gen;
    state = const ClientQuestionsState(loading: true);
    String locale;
    try {
      locale = ref.read(appLanguageProvider).aiLocale;
    } catch (_) {
      locale = 'uz'; // til sozlamasi o'qilmadi (ombor ulanmagan muhit)
    }
    try {
      final items = await ref.read(sellerOrdersRepositoryProvider).clientQuestions(orderId, locale);
      if (!ref.mounted || gen != _gen) return;
      state = items.isEmpty
          ? const ClientQuestionsState(error: ProAiError.failed)
          : ClientQuestionsState(items: items, picked: {for (var i = 0; i < items.length; i++) i});
    } catch (e) {
      if (!ref.mounted || gen != _gen) return;
      state = ClientQuestionsState(error: ProAiError.of(e));
    }
  }

  void toggle(int i) {
    final s = state;
    if (i < 0 || i >= s.items.length) return;
    final picked = {...s.picked};
    if (!picked.remove(i)) picked.add(i);
    state = ClientQuestionsState(items: s.items, picked: picked);
  }
}

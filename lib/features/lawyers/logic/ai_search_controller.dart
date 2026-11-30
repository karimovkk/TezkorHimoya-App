import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';

/// AI qidiruv backendda bormi. Yo'l yo'q bo'lsa (404 detail'siz, 405, 501)
/// sessiya davomida o'chiriladi (web: `endpointGate.ts`).
final marketAiAvailableProvider = NotifierProvider<MarketAiGate, bool>(MarketAiGate.new);

class MarketAiGate extends Notifier<bool> {
  @override
  bool build() => true;

  void disable() => state = false;
}

/// AI qidiruv holati.
class AiSearchState {
  const AiSearchState({this.pending = '', this.result});

  /// Javobi kutilayotgan so'rov ('' — yo'q).
  final String pending;

  /// Oxirgi natija (o'z so'rovi bilan). null — natija yo'q yoki xato.
  final MarketAiResult? result;

  bool thinkingFor(String query) => pending.isNotEmpty && pending == query.trim();
}

/// `POST /marketplace/ai-search` — yuklangan ro'yxatni toraytirish va qayta
/// tartiblash uchun. Faqat 3+ belgili so'rovlar.
///
/// Bir vaqtda faqat bitta so'rov yo'lda bo'ladi: yangi so'rov, [AiSearchController.clear]
/// va provayder yo'q qilinishi oldingisini bekor qiladi (web `aiCtrl.abort()`).
final aiSearchProvider = NotifierProvider.autoDispose<AiSearchController, AiSearchState>(AiSearchController.new);

class AiSearchController extends Notifier<AiSearchState> {
  int _seq = 0;
  CancelToken? _inFlight;

  static const minLength = 3;

  @override
  AiSearchState build() {
    ref.onDispose(_cancel);
    return const AiSearchState();
  }

  void _cancel() {
    _inFlight?.cancel();
    _inFlight = null;
  }

  /// [region] — tanlangan hududdagi sotuvchining xom hudud matni; [sellerType] — `advokat`|`yurist`|''.
  Future<void> run(String text, {String region = '', String sellerType = ''}) async {
    final query = text.trim();
    if (query.length < minLength || !ref.read(marketAiAvailableProvider)) return;
    _cancel();
    final token = _inFlight = CancelToken();
    final my = ++_seq;
    state = AiSearchState(pending: query, result: state.result);
    MarketAiResult? result;
    try {
      result = await ref
          .read(lawyersRepositoryProvider)
          .aiSearch(query, region: region, sellerType: sellerType, cancelToken: token);
    } on ApiError catch (e) {
      if (e.isRouteMissing && ref.mounted) ref.read(marketAiAvailableProvider.notifier).disable();
      result = null;
    } catch (_) {
      // Kutilmagan javob: oddiy matn qidiruvi qoladi.
      result = null;
    }
    // Bekor qilingan so'rov shu yerda to'xtaydi: uning o'rnini yangisi yoki clear() olgan.
    if (!ref.mounted || my != _seq) return;
    if (identical(_inFlight, token)) _inFlight = null;
    state = AiSearchState(result: result);
  }

  /// Matn tozalanganda.
  void clear() {
    _seq++;
    _cancel();
    state = const AiSearchState();
  }
}

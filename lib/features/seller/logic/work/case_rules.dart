import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Ishlar va bog'langan buyurtma holatlari.
///
/// Web: `CaseManageModal.tsx` (`STATUSES`), `lib/orderStatus.ts`
/// (`TRANSITIONS`, `nextStatusesFor`).
abstract final class CaseRules {
  /// Advokat qo'yishi mumkin bo'lgan ish holatlari.
  static const statuses = ['new', 'active', 'investigation', 'court', 'appeal', 'completed', 'archived'];

  /// Yopilgan ish holatlari (web `SellerCases.tsx` — yopilganlar filtri).
  static const closedStatuses = {'completed', 'archived'};

  static const _transitions = <String, List<String>>{
    'new': ['waiting_info', 'waiting_docs', 'seller_selection', 'sent_to_seller', 'accepted', 'cancelled'],
    'waiting_info': ['waiting_docs', 'seller_selection', 'cancelled'],
    'waiting_docs': ['seller_selection', 'sent_to_seller', 'cancelled'],
    'seller_selection': ['sent_to_seller', 'cancelled'],
    'sent_to_seller': ['accepted', 'declined', 'cancelled'],
    'paid': ['accepted', 'started', 'in_progress', 'cancelled'],
    'accepted': ['started', 'in_progress', 'result_ready', 'cancelled'],
    'started': ['in_progress', 'result_ready', 'cancelled'],
    'in_progress': ['result_ready', 'quality_check', 'delivered', 'cancelled'],
    'result_ready': ['quality_check', 'delivered', 'client_confirmation'],
    'quality_check': ['delivered', 'in_progress'],
    'delivered': ['client_confirmation', 'completed', 'rated'],
    'client_confirmation': ['completed', 'rated', 'in_progress'],
    'completed': ['rated'],
  };

  static const _sellerMoves = {'started', 'in_progress', 'result_ready', 'delivered', 'waiting_info', 'waiting_docs'};

  /// Advokat buyurtmani [status] dan qaysi holatlarga o'tkaza oladi.
  static List<String> sellerNextStatuses(String status) =>
      (_transitions[status.trim().toLowerCase()] ?? const <String>[]).where(_sellerMoves.contains).toList();

  /// Yopilgan ish (yakunlangan yoki arxivlangan).
  static bool closed(SellerCase c) => closedStatuses.contains(c.status.trim().toLowerCase());

  /// Muddati o'tgan ochiq ish ([now] — UTC).
  static bool overdue(SellerCase c, DateTime now) {
    final due = c.deadlineAt;
    return due != null && !closed(c) && !due.isAfter(now);
  }

  /// "Mening ishlarim" tartibi (2026-11-21): ochiq ishlar oldin — muddati
  /// borlari muddat bo'yicha (o'tib ketgani birinchi, keyin eng yaqini),
  /// so'ng muddatsizlari; yopilganlar oxirida. Bir guruh ichida — server
  /// tartibi (barqaror saralash).
  static List<SellerCase> sorted(List<SellerCase> cases) {
    final indexed = [for (var i = 0; i < cases.length; i++) (i, cases[i])];
    int group((int, SellerCase) e) {
      if (closed(e.$2)) return 2;
      return e.$2.deadlineAt == null ? 1 : 0;
    }

    indexed.sort((a, b) {
      final ga = group(a);
      final gb = group(b);
      if (ga != gb) return ga - gb;
      if (ga == 0) {
        final byDue = a.$2.deadlineAt!.compareTo(b.$2.deadlineAt!);
        if (byDue != 0) return byDue;
      }
      return a.$1 - b.$1;
    });
    return [for (final e in indexed) e.$2];
  }

  /// Qidiruv (2026-11-23, web `SellerCases` — `matchesSearch`): mijoz, ish
  /// turi va sarlavha, raqam, keyingi qadam; kirill/lotin farqi yo'q.
  static bool matches(SellerCase c, String client, String query) =>
      workMatches([client, c.title, c.caseType, c.caseNumber, c.workId, c.nextAction].join(' '), query);

  /// Holat filtri ('' — hammasi; web desk `CasesApp` — `byStatus`).
  static bool hasStatus(SellerCase c, String status) => status.isEmpty || c.status.trim().toLowerCase() == status;
}

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';

/// Advokat ishlari va mijoz ismlari (`client_user_id` → ism).
class CasesState {
  const CasesState({required this.cases, this.clientNames = const {}});

  final List<SellerCase> cases;
  final Map<String, String> clientNames;

  /// Mijoz ismi ('' — noma'lum).
  String clientOf(SellerCase c) => c.clientUserId.isEmpty ? '' : (clientNames[c.clientUserId] ?? '');

  SellerCase? byId(String id) {
    for (final c in cases) {
      if (c.id == id) return c;
    }
    return null;
  }

  CasesState copyWith({List<SellerCase>? cases}) => CasesState(cases: cases ?? this.cases, clientNames: clientNames);
}

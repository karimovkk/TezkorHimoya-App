import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';

/// Kod oqimidagi amal natijasi.
sealed class FlowResult {
  const FlowResult();
}

/// Amal bajarildi (UI muvaffaqiyat xabarini ko'rsatishi mumkin).
final class FlowDone extends FlowResult {
  const FlowDone();
}

/// Ko'rsatadigan qisqa xabar yo'q: amal o'tkazib yuborildi yoki xato
/// holatga (maydon ostiga) yozildi.
final class FlowQuiet extends FlowResult {
  const FlowQuiet();
}

/// Xato qisqa xabar (SnackBar) sifatida ko'rsatiladi.
final class FlowToast extends FlowResult {
  const FlowToast(this.issue);

  final CodeIssue issue;
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Skanerlarim" o'zgardi (yangi skan saqlandi) — ro'yxat qayta o'qiladi.
final scansRevisionProvider = NotifierProvider<ScansRevision, int>(ScansRevision.new);

class ScansRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';

/// Live Activity kuzatuvchisi o'rniga: `track` chaqiruvlarini yozib oladi,
/// native kanalga, socketga va tarjimaga tegmaydi
/// (`urgentLiveActivityProvider.overrideWith(FakeUrgentLive.new)`).
class FakeUrgentLive extends UrgentLiveActivity {
  final tracked = <({UrgentRequest request, bool onDuty})>[];

  /// Kuzatuvga berilgan so'rov id'lari (chaqiruv tartibida).
  List<String> get ids => [for (final t in tracked) t.request.id];

  @override
  Set<String> build() => const {};

  @override
  Future<void> track(UrgentRequest r, {bool onDuty = false}) async => tracked.add((request: r, onDuty: onDuty));

  @override
  Future<void> resume() async {}
}

import 'package:tezkor_himoya_app/core/calls/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';

export 'package:tezkor_himoya_app/core/calls/missed_calls.dart';

/// Jiringlashdan javobsiz qo'ng'iroq yozuvi ([missedCallsProvider] —
/// yadroda: chat bo'limi ham o'qiydi).
MissedCall missedCallOf(IncomingCall call, {required DateTime at, String? callerName, bool timedOut = false}) =>
    MissedCall(
      roomId: call.roomId,
      callId: call.callId,
      callType: call.callType,
      at: at,
      callerName: (callerName ?? call.callerName).trim(),
      callerUserId: call.callerUserId,
      title: call.title,
      isMeeting: call.isMeeting,
      isSupport: call.isSupport,
      timedOut: timedOut,
    );

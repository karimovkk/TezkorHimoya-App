import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_connect_capsule.dart';

// "Qanday bog'lanadi" kapsulasi — matn xizmatning katalogdagi bayroqlaridan
// (GM 2026-11-23, A3/B1/B2): darhol xizmat (`immediate_call`) — bitta rost va'da
// (bo'sh bo'lsa darhol, band bo'lsa navbat va advokat o'zi qo'ng'iroq qiladi) va
// ovozli boshlanadigan qo'ng'iroq (kamera suhbatda yoqiladi — "kamera
// yoqilmaydi" emas); guruh — advokatlar va vaqtni Tezkor Himoya belgilaydi.
// Matn qoidasi: uzun chiziq ("—") yo'q — 5 tilda.

/// Production katalogi (docs/backend_samples/urgent-advokat_catalog.json, narxsiz qismi).
const _sample = '''
{"module":"urgent_advokat","title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","title":"Advokat bilan videokonsultatsiya","delivery":"callcenter_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"ordinary"},{"key":"express_video_consultation","title":"Express videokonsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","title":"YTX bo'yicha huquqiy konsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","title":"Chat orqali konsultatsiya","delivery":"callcenter_pool","meeting_minutes":0,"supports_chat":true,"supports_files":true,"supports_voice":true},{"key":"second_opinion_single","title":"Ikkinchi fikr - yakka advokat","delivery":"callcenter_pool","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","title":"Ikkinchi fikr - advokatlar guruhi","delivery":"callcenter_operator_schedules_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

UrgentCatalog _catalog() => UrgentCatalog.fromJson(jsonDecode(_sample));

UrgentService _service(Map<String, dynamic> json) => UrgentService.fromJson(json);

final _locales = [
  const Locale('uz'),
  const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
  const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
  const Locale('ru'),
  const Locale('en'),
];

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));

  group('from the catalog flags (production sample)', () {
    test('immediate kinds: one promise (free → now, busy → queue and a call back), then voice first', () {
      final cat = _catalog();
      for (final kind in [UrgentKinds.express, UrgentKinds.traffic]) {
        final s = cat.service(kind)!;
        expect(s.immediateCall, isTrue, reason: kind);
        expect(UrgentConnectCapsule.summaryOf(l, s), l.urgentServiceHowCall, reason: kind);
        expect(UrgentConnectCapsule.linesOf(l, s, cat), [
          (AppIcons.bolt, l.urgentOnDuty),
          (AppIcons.hourglass, l.urgentServiceQueuedCall),
          (AppIcons.video, l.urgentKindAudioNote),
        ], reason: kind);
      }
    });

    test('queue kinds, the single opinion and the group', () {
      final cat = _catalog();
      final duration = l.urgentMinutesN(30);
      String summary(String kind) => UrgentConnectCapsule.summaryOf(l, cat.service(kind)!);
      List<String> lines(String kind) => [
        for (final (_, text) in UrgentConnectCapsule.linesOf(l, cat.service(kind)!, cat)) text,
      ];

      expect(summary(UrgentKinds.video), l.urgentServiceHowVideo);
      expect(lines(UrgentKinds.video), [l.urgentDeliveryPool, l.urgentServiceVideoMeeting(duration)]);
      expect(summary(UrgentKinds.chat), l.urgentServiceHowChat);
      expect(lines(UrgentKinds.chat), [l.urgentServiceChatHow, l.urgentDeliveryPool]);
      expect(summary(UrgentKinds.secondSingle), l.urgentServiceHowChoice);
      expect(lines(UrgentKinds.secondSingle), [l.urgentServiceChoiceHow(duration), l.urgentDeliveryPool]);
      expect(summary(UrgentKinds.secondGroup), l.urgentServiceHowGroup);
      expect(lines(UrgentKinds.secondGroup), [l.urgentNextGroup, l.urgentServiceChoiceHow(duration)]);
    });

    test('the flag decides, not the key: a new immediate kind gets the call texts; express without it — the queue', () {
      final cat = _catalog();
      final future = _service({'key': 'night_call', 'meeting_minutes': 30, 'immediate_call': true});
      expect(UrgentConnectCapsule.summaryOf(l, future), l.urgentServiceHowCall);
      expect(UrgentConnectCapsule.linesOf(l, future, cat).last, (AppIcons.video, l.urgentKindAudioNote));

      final queued = _service({'key': UrgentKinds.express, 'meeting_minutes': 30});
      expect(UrgentConnectCapsule.summaryOf(l, queued), l.urgentServiceHowVideo);
      expect(UrgentConnectCapsule.linesOf(l, queued, cat).map((e) => e.$2), isNot(contains(l.urgentKindAudioNote)));
    });
  });

  group('GM text rules (2026-11-23)', () {
    test('the video service never says the camera stays off', () {
      for (final loc in [const Locale('uz'), const Locale('ru'), const Locale('en')]) {
        final t = lookupAppLocalizations(loc);
        final said = [
          t.urgentServiceHowCall,
          t.urgentOnDuty,
          t.urgentServiceQueuedCall,
          t.urgentKindAudioNote,
        ].join(' ');
        for (final old in ['yoqilmaydi', 'не включается', 'stays off', 'audio']) {
          expect(said.toLowerCase(), isNot(contains(old)), reason: '$loc: "$old"');
        }
      }
    });

    test('no long dash in the connect, lead and banner texts — every language', () {
      for (final loc in _locales) {
        final t = lookupAppLocalizations(loc);
        final texts = {
          'urgentServiceLeadExpress': t.urgentServiceLeadExpress,
          'urgentServiceLeadTraffic': t.urgentServiceLeadTraffic,
          'urgentServiceHowCall': t.urgentServiceHowCall,
          'urgentOnDuty': t.urgentOnDuty,
          'urgentServiceQueuedCall': t.urgentServiceQueuedCall,
          'urgentKindAudioNote': t.urgentKindAudioNote,
          'urgentServiceHowGroup': t.urgentServiceHowGroup,
          'urgentNextGroup': t.urgentNextGroup,
          'urgentServiceChoiceHow': t.urgentServiceChoiceHow(t.urgentMinutesN(30)),
          'urgentServiceChatHow': t.urgentServiceChatHow,
          'urgentDeliveryPool': t.urgentDeliveryPool,
          'urgentAreaHint': t.urgentAreaHint,
          'urgentAreaMiss': t.urgentAreaMiss,
          'urgentCallFailed': t.urgentCallFailed,
          'urgentLandingBannerTitle': t.urgentLandingBannerTitle,
          'urgentLandingBannerText': t.urgentLandingBannerText,
        };
        for (final MapEntry(:key, :value) in texts.entries) {
          expect(value, isNot(contains('—')), reason: '$loc $key: "$value"');
          expect(value, isNot(contains('(')), reason: '$loc $key: "$value"');
        }
      }
    });
  });
}

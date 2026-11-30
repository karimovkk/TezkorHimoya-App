import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_group.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service_variant.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_cards.dart';

/// docs/backend_samples/urgent-advokat_catalog.json (production javobi).
const _sample = '''
{"module":"urgent_advokat","title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","title":"Advokat bilan videokonsultatsiya","delivery":"callcenter_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"ordinary"},{"key":"express_video_consultation","title":"Express videokonsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","title":"YTX bo'yicha huquqiy konsultatsiya","delivery":"on_duty_lawyer_pool","meeting_minutes":30,"supports_chat":true,"supports_files":true,"supports_voice":true,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","title":"Chat orqali konsultatsiya","delivery":"callcenter_pool","meeting_minutes":0,"supports_chat":true,"supports_files":true,"supports_voice":true},{"key":"second_opinion_single","title":"Ikkinchi fikr - yakka advokat","delivery":"callcenter_pool","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","title":"Ikkinchi fikr - advokatlar guruhi","delivery":"callcenter_operator_schedules_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

UrgentCatalog _catalog() => UrgentCatalog.fromJson(jsonDecode(_sample));

void main() {
  group('UrgentCatalog.fromJson (production sample)', () {
    test('reads terms, services and groups', () {
      final c = _catalog();
      expect(c.title, 'Tezkor Advokat xizmati online');
      expect(c.meetingDefaultMinutes, 30);
      expect(c.services.map((s) => s.key), [
        UrgentKinds.video,
        UrgentKinds.express,
        UrgentKinds.traffic,
        UrgentKinds.chat,
        UrgentKinds.secondSingle,
        UrgentKinds.secondGroup,
      ]);
      expect(c.groups.single.key, 'second_opinion');
      expect(c.groups.single.items, [UrgentKinds.secondSingle, UrgentKinds.secondGroup]);
    });

    test('defaults when terms are missing; services under items/data or a bare list', () {
      final empty = UrgentCatalog.fromJson(<String, dynamic>{});
      expect(empty.meetingDefaultMinutes, 30);
      expect(empty.services, isEmpty);

      final items = UrgentCatalog.fromJson({
        'items': [
          {'key': 'chat_consultation'},
          {'title': 'no key — dropped'},
        ],
      });
      expect(items.services.single.key, 'chat_consultation');

      final data = UrgentCatalog.fromJson({
        'data': [
          {'key': 'video_consultation'},
        ],
      });
      expect(data.services.single.key, 'video_consultation');

      final bare = UrgentCatalog.fromJson([
        {'key': 'chat_consultation'},
      ]);
      expect(bare.services.single.key, 'chat_consultation');
    });

    test('groups without key or items are dropped', () {
      final c = UrgentCatalog.fromJson({
        'groups': [
          {
            'key': '',
            'items': ['a'],
          },
          {'key': 'g', 'items': <String>[]},
          {
            'key': 'ok',
            'title': 'OK',
            'items': ['x', ''],
          },
        ],
      });
      expect(c.groups.single.key, 'ok');
      expect(c.groups.single.items, ['x']);
    });
  });

  group('UrgentService', () {
    test('flags and lawyer bounds', () {
      final c = _catalog();
      final express = c.service(UrgentKinds.express)!;
      expect(express.immediateCall, isTrue);
      expect(express.variant, 'express');
      expect(express.delivery, 'on_duty_lawyer_pool');
      expect(express.supportsFiles, isTrue);

      final group = c.service(UrgentKinds.secondGroup)!;
      expect(group.isGroup, isTrue);
      expect(group.minLawyers, 2);
      expect(group.maxLawyers, 7);
    });

    test('supports_* default to true unless explicitly false; lawyer defaults 2..7', () {
      final s = UrgentService.fromJson({'key': 'x', 'supports_voice': false});
      expect(s.supportsChat, isTrue);
      expect(s.supportsFiles, isTrue);
      expect(s.supportsVoice, isFalse);
      expect(s.lawyerCountMin, 2);
      expect(s.lawyerCountMax, 7);
      expect(s.immediateCall, isFalse);
    });

    test('channels: variants, else derived from meeting_minutes', () {
      final c = _catalog();
      expect(c.service(UrgentKinds.video)!.channels, ['video']);
      expect(c.service(UrgentKinds.chat)!.channels, ['chat']);
      expect(c.service(UrgentKinds.secondSingle)!.channels, ['video', 'chat']);
      expect(c.service(UrgentKinds.traffic)!.asksDirections, isFalse);
      expect(c.service(UrgentKinds.video)!.asksDirections, isTrue);
    });

    test('minutes per channel', () {
      final c = _catalog();
      final single = c.service(UrgentKinds.secondSingle)!;
      expect(single.minutesFor('video'), 30);
      expect(single.minutesFor('chat'), 0);
      expect(c.service(UrgentKinds.video)!.minutesFor('video'), 30);
    });

    test('variant fromJson reads numeric strings', () {
      final v = UrgentServiceVariant.fromJson({'channel': 'video', 'meeting_minutes': '30'});
      expect(v.channel, 'video');
      expect(v.meetingMinutes, 30);
    });

    test('group fromJson', () {
      final g = UrgentGroup.fromJson({
        'key': 'second_opinion',
        'title': 'Ikkinchi fikr',
        'items': ['a', 'b'],
      });
      expect(g.isValid, isTrue);
      expect(g.title, 'Ikkinchi fikr');
    });
  });

  group('buildUrgentCards', () {
    test('adds the video group, folds groups and orders video, chat, traffic first', () {
      final cards = buildUrgentCards(_catalog());
      expect(cards.map((c) => c.key), [
        UrgentKinds.videoGroupKey,
        UrgentKinds.chat,
        UrgentKinds.traffic,
        'second_opinion',
      ]);
      final video = cards.first;
      expect(video.isGroup, isTrue);
      expect(video.items.map((s) => s.key), [UrgentKinds.video, UrgentKinds.express]);
      expect(video.allImmediate, isFalse);
      expect(video.noneImmediate, isFalse);
      expect(cards[2].allImmediate, isTrue);
      expect(cards.last.items.map((s) => s.key), [UrgentKinds.secondSingle, UrgentKinds.secondGroup]);
    });

    test('no synthetic video group when express is absent or already grouped', () {
      final noExpress = UrgentCatalog.fromJson({
        'services': [
          {'key': 'video_consultation', 'meeting_minutes': 30},
          {'key': 'chat_consultation'},
        ],
      });
      expect(buildUrgentCards(noExpress).map((c) => c.key), ['video_consultation', 'chat_consultation']);

      final grouped = UrgentCatalog.fromJson({
        'services': [
          {'key': 'video_consultation'},
          {'key': 'express_video_consultation'},
        ],
        'groups': [
          {
            'key': 'backend_video',
            'items': ['video_consultation', 'express_video_consultation'],
          },
        ],
      });
      expect(urgentGroupsOf(grouped).map((g) => g.key), ['backend_video']);
      expect(urgentGroupOf(grouped, 'express_video_consultation')?.key, 'backend_video');
    });

    test('unranked services keep catalog order after the ranked ones', () {
      final c = UrgentCatalog.fromJson({
        'services': [
          {'key': 'zeta'},
          {'key': 'chat_consultation'},
          {'key': 'alpha'},
        ],
      });
      expect(buildUrgentCards(c).map((x) => x.key), ['chat_consultation', 'zeta', 'alpha']);
    });
  });
}

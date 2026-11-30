import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_records.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';

void main() {
  group('ClientPhoneGate', () {
    test('visible flag, hidden flag and reason-only hide (web phoneGateOf)', () {
      expect(
        ClientPhoneGate.of([
          {'phone_visible': true},
        ]).visible,
        isTrue,
      );
      final hidden = ClientPhoneGate.of([
        {'phone_visible': false, 'phone_hidden_reason': 'payment_pending'},
      ]);
      expect(hidden.hidden, isTrue);
      expect(hidden.waitsForConfirmation, isTrue);
      final reasonOnly = ClientPhoneGate.of([
        {'phone_hidden_reason': 'privacy'},
      ]);
      expect(reasonOnly.hidden, isTrue);
      expect(reasonOnly.waitsForConfirmation, isFalse);
      expect(ClientPhoneGate.of([<String, dynamic>{}]).visible, isNull);
    });

    test('parent client_phone_visible=false wins over a visible person', () {
      final g = ClientPhoneGate.of(
        [
          {'phone_visible': true},
        ],
        [
          {'client_phone_visible': false},
        ],
      );
      expect(g.hidden, isTrue);
      expect(g.phoneOf(['+998901112267']), '');
    });

    test('phoneOf returns the first non-empty candidate when not hidden', () {
      const g = ClientPhoneGate(visible: true, reason: '');
      expect(g.phoneOf([null, '  ', 998901112267, '+998']), '998901112267');
    });
  });

  group('SellerClient.fromJson', () {
    test('reads the web list shape', () {
      final c = SellerClient.fromJson(clientRow('c1', active: ['a', 'b'], conflict: true));
      expect(c.id, 'c1');
      expect(c.name, 'Karimova Dilfuza');
      expect(c.phone, '+998901112267');
      expect(c.casesCount, 1);
      expect(c.ordersCount, 2);
      expect(c.activeCaseIds, ['a', 'b']);
      expect(c.active, isTrue);
      expect(c.hasConflict, isTrue);
      expect(c.lastActiveAt, DateTime.utc(2026, 11, 20, 9, 30));
      expect(c.manual, isFalse);
    });

    test('fallback keys: nested client, full_name, case_count, last_activity_at, is_manual', () {
      final c = SellerClient.fromJson({
        'client': {'id': 'u7', 'full_name': 'Saidova Madina ab12cd34ef', 'phone': '+998977001234'},
        'case_count': '3',
        'order_count': 0,
        'last_activity_at': '2026-11-21 11:00:00',
        'is_manual': true,
        'conflict': 1,
      });
      expect(c.id, 'u7');
      // Oxiridagi ID bo'lagi olib tashlanadi (web personName).
      expect(c.name, 'Saidova Madina');
      expect(c.phone, '+998977001234');
      expect(c.casesCount, 3);
      expect(c.ordersCount, 0);
      expect(c.lastActiveAt, DateTime.utc(2026, 11, 21, 11));
      expect(c.manual, isTrue);
      expect(c.hasConflict, isTrue);
    });

    test('hidden phone is never kept; manual falls back to "no orders"', () {
      final c = SellerClient.fromJson(clientRow('c2', phoneVisible: false, hiddenReason: 'payment_pending', orders: 1));
      expect(c.phone, '');
      expect(c.gate.hidden, isTrue);
      expect(c.manual, isFalse);
      final m = SellerClient.fromJson({'id': 'm', 'name': 'X', 'orders_count': 0});
      expect(m.manualFlag, isNull);
      expect(m.manual, isTrue);
      expect(SellerClient.fromJson({'id': 'u', 'type': 'user', 'orders_count': 0}).manual, isFalse);
    });

    test('listFromBody: items | data | clients | bare list; drops empty ids and duplicates', () {
      expect(SellerClient.listFromBody({'items': previewClientRows()}), hasLength(5));
      expect(SellerClient.listFromBody({'data': previewClientRows()}), hasLength(5));
      expect(SellerClient.listFromBody({'clients': previewClientRows()}), hasLength(5));
      final list = SellerClient.listFromBody([
        clientRow('a'),
        clientRow('a'),
        {'name': 'no id'},
        'junk',
      ]);
      expect(list.map((c) => c.id), ['a']);
      expect(SellerClient.listFromBody(null), isEmpty);
    });
  });

  group('ClientDetail.fromJson', () {
    test('platform client with all sections', () {
      final d = ClientDetail.fromJson(clientDetailJson(chats: 2, conflict: true, notes: 'Izoh'));
      expect(d.id, 'c1');
      expect(d.userId, 'c1');
      expect(d.manual, isFalse);
      expect(d.canRequestDocuments, isTrue);
      expect(d.name, 'Karimova Dilfuza');
      expect(d.phone, '+998901112267');
      expect(d.region, 'tashkent');
      expect(d.notes, 'Izoh');
      expect(d.hasConflict, isTrue);
      expect(d.createdAt, DateTime.utc(2026, 10, 12, 9));
      expect(d.cases, hasLength(2));
      expect(d.cases.first.number, 'CASE-7KQ2M');
      expect(d.cases.first.deadlineAt, DateTime.utc(2026, 12, 5, 10));
      expect(d.orders.first.displayTitle, "Oilaviy nizolar bo'yicha maslahat");
      expect(d.orders.first.cleared, isTrue);
      expect(d.chats.map((c) => c.id), ['room1', 'room2']);
      expect(d.documents.single.displayTitle, 'Pasport nusxasi');
      expect(d.timeline, hasLength(4));
      expect(d.timeline.first.at, DateTime.utc(2026, 11, 20, 9, 30));
    });

    test('hidden phone and manual client', () {
      final hidden = ClientDetail.fromJson(clientDetailJson(phoneVisible: false));
      expect(hidden.phone, '');
      expect(hidden.gate.hidden, isTrue);
      final m = ClientDetail.fromJson(manualDetailJson());
      expect(m.manual, isTrue);
      expect(m.userId, '');
      expect(m.canRequestDocuments, isFalse);
      expect(m.company, '"Ali Trade" MChJ');
      expect(m.cases, isEmpty);
      expect(m.timeline.single.type, 'manual_client');
    });

    test('records: fallback keys and rows without ids are dropped', () {
      final d = ClientDetail.fromJson({
        'client': {'id': 'x', 'name': 'A'},
        'cases': [
          {'id': 'k', 'caseNumber': 'CASE-1', 'case_type': 'Mehnat nizosi', 'deadlineAt': '2026-12-01'},
          {'title': 'no id'},
        ],
        'orders': [
          {
            'id': 'o',
            'service_title': 'Maslahat',
            'details': {'question': 'Savol'},
            'createdAt': '2026-11-01T00:00:00Z',
          },
          {
            'id': 'q',
            'details': {'question': 'Faqat savol'},
          },
        ],
        'chats': [
          {'room_id': 'r1'},
        ],
        'documents': [
          {'id': 'd', 'requested_document_type': 'Ishonchnoma'},
        ],
      });
      expect(d.cases.single.number, 'CASE-1');
      expect(d.cases.single.title, 'Mehnat nizosi');
      expect(d.cases.single.deadlineAt, isNotNull);
      expect(d.orders.first.serviceName, 'Maslahat');
      expect(d.orders.last.displayTitle, 'Faqat savol');
      expect(d.chats.single.id, 'r1');
      expect(d.documents.single.displayTitle, 'Ishonchnoma');
    });

    test('ClientOrder without a status flag is not cleared', () {
      expect(ClientOrder.fromJson({'id': 'o'}).cleared, isFalse);
    });
  });

  group('conflict', () {
    test('ConflictResult.fromJson: potential with matches; anything else is clear', () {
      final r = ConflictResult.fromJson(conflictJson());
      expect(r.potential, isTrue);
      expect(r.matches, hasLength(2));
      expect(r.matches.first.caseNumber, 'CASE-2XR8P');
      expect(r.matches.first.reason, 'counterparty_text_match');
      expect(r.matches.last.clientRecordId, 'm7');
      expect(ConflictResult.fromJson(clearJson).potential, isFalse);
      expect(ConflictResult.fromJson({'status': 'weird'}).potential, isFalse);
    });

    test('merge: any potential wins, duplicates dropped, order kept', () {
      final a = ConflictResult.fromJson(conflictJson());
      final b = ConflictResult.fromJson({
        'status': 'potential_conflict',
        'matches': [
          {'client_record_id': 'm7', 'title': 'Yusupov Jasur', 'reason': 'phone_match'},
          {'case_id': 'z', 'reason': 'opponent_match'},
        ],
      });
      final merged = ConflictResult.merge([ConflictResult.clear, a, b]);
      expect(merged.potential, isTrue);
      expect(merged.matches.map((m) => m.reason), ['counterparty_text_match', 'phone_match', 'opponent_match']);
      expect(ConflictResult.merge([ConflictResult.clear]).potential, isFalse);
    });

    test('ConflictQuery body: empty values are not sent, representatives always are', () {
      expect(const ConflictQuery(opponent: 'Sharq Invest').toJson(), {
        'opponent': 'Sharq Invest',
        'representatives': <String>[],
      });
      expect(const ConflictQuery().isEmpty, isTrue);
      expect(const ConflictQuery(phone: '+998901112267', pinfl: '31203856420019', representatives: ['A']).toJson(), {
        'phone': '+998901112267',
        'pinfl': '31203856420019',
        'representatives': ['A'],
      });
    });
  });

  group('ClientInput', () {
    test('splitValues: commas, semicolons, new lines; trims and de-duplicates', () {
      expect(ClientInput.splitValues(' Ali ,  Vali;\nali ;; G\'ani  Aka '), ['Ali', 'Vali', "G'ani Aka"]);
      expect(ClientInput.mergeValues(['A'], ['a', ' B ', '']), ['A', 'B']);
    });

    test('toJson: name always, optional fields only when filled, lists always', () {
      expect(const ClientInput(name: ' Aziz ').toJson(), {
        'name': 'Aziz',
        'opponents': <String>[],
        'representatives': <String>[],
      });
      expect(
        const ClientInput(
          name: 'Aziz',
          phone: '+998901112267',
          pinfl: '31203856420019',
          company: ' Ali Trade ',
          opponents: ['Sharq Invest'],
          representatives: ['Rahimov'],
          notes: ' Izoh ',
        ).toJson(),
        {
          'name': 'Aziz',
          'phone': '+998901112267',
          'pinfl': '31203856420019',
          'company': 'Ali Trade',
          'opponents': ['Sharq Invest'],
          'representatives': ['Rahimov'],
          'notes': 'Izoh',
        },
      );
    });

    test('conflictQueries: first query carries everything, extra opponents checked alone (max 4)', () {
      expect(const ClientInput(name: 'A').conflictQueries, isEmpty);
      final qs = const ClientInput(
        name: 'A',
        phone: '+998901112267',
        opponents: ['O1', 'O2', 'O3', 'O4', 'O5', 'O6', 'O7'],
        representatives: ['R'],
      ).conflictQueries;
      expect(qs.first, const ConflictQuery(phone: '+998901112267', opponent: 'O1', representatives: ['R']));
      expect(qs.skip(1).map((q) => q.opponent), ['O2', 'O3', 'O4', 'O5']);
      expect(qs.skip(1).every((q) => q.phone.isEmpty && q.representatives.isEmpty), isTrue);
    });
  });
}

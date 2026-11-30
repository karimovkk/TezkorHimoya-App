import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/sos/data/models/sos_request.dart';

void main() {
  group('SosRequest.fromJson', () {
    test('reads the main keys', () {
      final r = SosRequest.fromJson({
        'id': 'sos-9',
        'status': 'assigned',
        'category': 'arrest',
        'duty_lawyer': {'id': 'u-7', 'name': 'Dilshod Rahimov'},
        'chat_room_id': 'room-7',
        'created_at': '2026-11-17T08:30:00Z',
      });
      expect(r.id, 'sos-9');
      expect(r.status, 'assigned');
      expect(r.category, 'arrest');
      expect(r.dutyName, 'Dilshod Rahimov');
      expect(r.roomId, 'room-7');
      expect(r.connected, isTrue);
      expect(r.createdAt, DateTime.utc(2026, 11, 17, 8, 30));
    });

    test('duty name falls back to assigned_to, then duty_name', () {
      expect(
        SosRequest.fromJson({
          'assigned_to': {'name': 'Aziza Karimova'},
          'duty_name': 'Boshqa',
        }).dutyName,
        'Aziza Karimova',
      );
      expect(SosRequest.fromJson({'duty_name': ' Jasur Aliyev '}).dutyName, 'Jasur Aliyev');
      // `duty_lawyer` bor, lekin ismi bo'sh — keyingisiga qaraladi.
      expect(
        SosRequest.fromJson({
          'duty_lawyer': {'name': '  '},
          'assigned_to': {'name': 'Aziza'},
        }).dutyName,
        'Aziza',
      );
      expect(SosRequest.fromJson({'duty_lawyer': 'Ali', 'duty_name': ''}).dutyName, isNull);
    });

    test('room falls back to room_id; empty means not connected', () {
      expect(SosRequest.fromJson({'room_id': 'r-2'}).roomId, 'r-2');
      expect(SosRequest.fromJson({'chat_room_id': '', 'room_id': 'r-3'}).roomId, 'r-3');
      final none = SosRequest.fromJson({'chat_room_id': '', 'room_id': null});
      expect(none.roomId, isNull);
      expect(none.connected, isFalse);
    });

    test('defaults: pending status, string id, createdAt key', () {
      final r = SosRequest.fromJson({'id': 15, 'createdAt': '2026-11-17 09:00:00'});
      expect(r.id, '15');
      expect(r.status, SosRequest.defaultStatus);
      expect(r.category, '');
      expect(r.dutyName, isNull);
      expect(r.createdAt, DateTime.utc(2026, 11, 17, 9));
      expect(SosRequest.fromJson({'status': ''}).status, 'pending');
      expect(SosRequest.fromJson(const {}).createdAt, isNull);
    });
  });
}

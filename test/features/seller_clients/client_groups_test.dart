import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_groups.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';

void main() {
  final all = SellerClient.listFromBody(previewClientRows());

  test('groups: active, recent (has activity), conflict', () {
    expect(ClientGroups.count(all, ClientGroup.all), 5);
    expect(ClientGroups.shown(all, ClientGroup.active, '').map((c) => c.id), ['c3', 'c1']);
    expect(ClientGroups.shown(all, ClientGroup.conflict, '').map((c) => c.id), ['c3']);
    // So'nggi — faolligi ma'lum, eng yangisi birinchi.
    expect(ClientGroups.shown(all, ClientGroup.recent, '').map((c) => c.id), ['c3', 'c1', 'c2', 'c5']);
  });

  // 2026-11-26: hamma guruhda — eng yangi faollik birinchi, faolligi noma'lumlar oxirida (ism bo'yicha).
  test('all: latest activity first, unknown activity last', () {
    expect(ClientGroups.shown(all, ClientGroup.all, '').map((c) => c.id), ['c3', 'c1', 'c2', 'c5', 'm1']);
  });

  test('search: name (case and apostrophe insensitive) and phone digits (4+)', () {
    final list = [
      SellerClient.fromJson(clientRow('a', name: "G'ulomov Sardor", phone: '+998901234567')),
      SellerClient.fromJson(clientRow('b', name: 'Rahimova Nilufar', phone: '+998977001234')),
    ];
    expect(ClientGroups.shown(list, ClientGroup.all, 'gʻulom').map((c) => c.id), ['a']);
    expect(ClientGroups.shown(list, ClientGroup.all, '  NILUFAR ').map((c) => c.id), ['b']);
    expect(ClientGroups.shown(list, ClientGroup.all, '7001').map((c) => c.id), ['b']);
    // Uch raqam — telefon bo'yicha qidirilmaydi.
    expect(ClientGroups.shown(list, ClientGroup.all, '700'), isEmpty);
    expect(ClientGroups.shown(list, ClientGroup.all, 'Zafar'), isEmpty);
  });

  test('a hidden phone is never searchable', () {
    final list = [SellerClient.fromJson(clientRow('h', phone: '+998901234567', phoneVisible: false))];
    expect(ClientGroups.shown(list, ClientGroup.all, '1234567'), isEmpty);
  });

  test('a just-added client (no activity yet) is on top by its created date', () {
    final list = SellerClient.listFromBody([
      ...previewClientRows(),
      {...clientRow('new', name: 'Yangi Mijoz', lastActive: null, type: 'manual'), 'created_at': '2026-11-26T08:00:00Z'},
    ]);
    expect(ClientGroups.shown(list, ClientGroup.all, '').first.id, 'new');
  });
}

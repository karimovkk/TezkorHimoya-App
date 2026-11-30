import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_status_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_glyph.dart';

// "Xizmatlarim" kartasidagi holat tanlagichi qoidalari (2026-11-24): qachon
// "Faol" yopiq (web `StatusSwitch.lockActive`) va tanlagich ostida qaysi qator.

ServiceRow _row(Map<String, dynamic> item, {bool verified = true}) {
  final data = ManagedServices.fromJson({
    'profile': {'is_verified': verified, 'verification_status': verified ? 'approved' : 'pending'},
    'items': [item],
  });
  return ServicesOverview.rowOf(data, data.items.single);
}

/// [setup] — xizmat sozlamalari veb-kabinetda yakunlangan (backend yakuniy qiymatni bergan).
Map<String, dynamic> _item({
  String status = 'active',
  bool setup = true,
  bool visible = true,
  bool catalog = true,
  bool rulesPending = false,
}) => {
  'id': 's1',
  'title': 'Xizmat',
  'status': status,
  'is_active': catalog,
  'effective_price': setup ? 300000 : 0,
  'is_marketplace_visible': visible,
  'rules_pending': rulesPending,
};

void main() {
  group('lockOf: "Active" is locked only when the service is not active', () {
    test('an active service is never locked', () {
      final row = _row(_item(rulesPending: true, visible: false));
      expect(ServiceStatusRules.lockOf(row, status: 'active', gateClosed: true), isNull);
    });

    test('catalog off > rules > gate > setup', () {
      expect(
        ServiceStatusRules.lockOf(_row(_item(status: 'paused', catalog: false, visible: false)), status: 'paused'),
        StatusLock.catalog,
      );
      expect(
        ServiceStatusRules.lockOf(_row(_item(status: 'paused', rulesPending: true, visible: false)), status: 'paused'),
        StatusLock.rules,
      );
      expect(
        ServiceStatusRules.lockOf(
          _row(_item(status: 'paused', rulesPending: true, visible: false)),
          status: 'paused',
          self: false,
        ),
        StatusLock.ownerRules,
        reason: 'the member accepts the rules personally',
      );
      final paused = _row(_item(status: 'paused', visible: false));
      expect(ServiceStatusRules.lockOf(paused, status: 'paused', gateClosed: true), StatusLock.rules);
      expect(ServiceStatusRules.lockOf(paused, status: 'paused', gateClosed: true, self: false), isNull);
      expect(ServiceStatusRules.lockOf(paused, status: 'paused'), isNull);
      expect(
        ServiceStatusRules.lockOf(_row(_item(status: 'inactive', setup: false, visible: false)), status: 'inactive'),
        StatusLock.setup,
      );
    });

    test('an unverified profile does not lock (web): the line explains', () {
      final row = _row(_item(status: 'paused', visible: false), verified: false);
      expect(ServiceStatusRules.lockOf(row, status: 'paused'), isNull);
      final active = _row(_item(visible: false), verified: false);
      expect(ServiceStatusRules.noteOf(active, status: 'active'), StatusNote.unverified);
    });

    test('the shown (saving) status decides: picking "Paused" on an unfinished service locks "Active"', () {
      final row = _row(_item(setup: false, visible: false));
      expect(ServiceStatusRules.lockOf(row, status: 'active'), isNull);
      expect(ServiceStatusRules.lockOf(row, status: 'paused'), StatusLock.setup);
    });
  });

  group('noteOf: one line under the selector', () {
    test('the meaning of the status', () {
      expect(ServiceStatusRules.noteOf(_row(_item()), status: 'active'), StatusNote.active);
      final paused = _row(_item(status: 'paused', visible: false));
      expect(ServiceStatusRules.noteOf(paused, status: 'paused'), StatusNote.paused);
      final off = _row(_item(status: 'inactive', visible: false));
      expect(ServiceStatusRules.noteOf(off, status: 'inactive'), StatusNote.inactive);
      // Saqlanayotgan tanlov — uning ma'nosi.
      expect(ServiceStatusRules.noteOf(_row(_item()), status: 'paused'), StatusNote.paused);
    });

    test('a lock wins; a hidden service with its own status says why', () {
      expect(ServiceStatusRules.noteOf(_row(_item()), status: 'paused', lock: StatusLock.rules), StatusNote.lockRules);
      expect(ServiceStatusRules.noteOf(_row(_item()), status: 'paused', lock: StatusLock.setup), StatusNote.lockSetup);
      final unfinished = _row(_item(setup: false, visible: false));
      expect(ServiceStatusRules.noteOf(unfinished, status: 'active'), StatusNote.setupPending);
      final stopped = _row(_item(catalog: false, visible: false));
      expect(ServiceStatusRules.noteOf(stopped, status: 'active'), StatusNote.catalogOff);
      final other = _row(_item(visible: false));
      expect(ServiceStatusRules.noteOf(other, status: 'active'), StatusNote.other);
    });

    test('attention: reasons and locks, not the plain meaning', () {
      expect(ServiceStatusRules.attention(StatusNote.active), isFalse);
      expect(ServiceStatusRules.attention(StatusNote.paused), isFalse);
      expect(ServiceStatusRules.attention(StatusNote.lockRules), isTrue);
      expect(ServiceStatusRules.attention(StatusNote.setupPending), isTrue);
    });
  });

  test('status marks: the row and the saved status', () {
    expect(ServiceStatusMark.ofStatus('active'), ServiceStatusMark.live);
    expect(ServiceStatusMark.ofStatus('paused'), ServiceStatusMark.paused);
    expect(ServiceStatusMark.ofStatus('inactive'), ServiceStatusMark.hidden);
    expect(ServiceStatusMark.ofRow(_row(_item())), ServiceStatusMark.live);
    expect(ServiceStatusMark.ofRow(_row(_item(setup: false, visible: false))), ServiceStatusMark.review);
    expect(
      ServiceStatusMark.ofRow(_row(_item(status: 'paused', rulesPending: true, visible: false))),
      ServiceStatusMark.rules,
    );
    expect(ServiceStatusMark.ofRow(_row(_item(catalog: false, visible: false))), ServiceStatusMark.stopped);
    expect(ServiceStatusMark.ofRow(_row(_item(visible: false), verified: false)), ServiceStatusMark.review);
    expect(ServiceStatusMark.ofRow(_row(_item(visible: false))), ServiceStatusMark.unknown);
    expect(ServiceStatusMark.ofRow(_row(_item(status: 'inactive', visible: false))), ServiceStatusMark.hidden);
    for (final m in ServiceStatusMark.values) {
      expect(m.asset, startsWith('assets/images/glyphs/service_'));
    }
  });
}

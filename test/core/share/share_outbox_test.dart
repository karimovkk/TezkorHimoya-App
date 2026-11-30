import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox_bar.dart';

import '../../helpers/app_harness.dart';

void main() {
  test('put → take hands the files over once; clear deletes temporary copies', () async {
    final dir = Directory.systemTemp.createTempSync('outbox');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = File('${dir.path}/a.pdf')..writeAsBytesSync([1, 2]);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final box = c.read(shareOutboxProvider.notifier);
    box.put([OutboxFile(path: a.path, name: 'a.pdf', size: 2)]);
    expect(c.read(shareOutboxProvider)!.single.isPdf, isTrue);
    expect(box.take()!.single.name, 'a.pdf');
    expect(c.read(shareOutboxProvider), isNull);
    expect(a.existsSync(), isTrue, reason: 'taken — the receiver owns it now');
    box.put([OutboxFile(path: a.path, name: 'a.pdf', size: 2)]);
    box.clear();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(a.existsSync(), isFalse, reason: 'cancelled — the temporary copy is gone');
  });

  testWidgets('the bar shows the file and its action; × cancels', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    List<OutboxFile>? got;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: appHarness(
          Scaffold(
            bottomNavigationBar: ShareOutboxBar(hint: 'hint', actionLabel: 'Upload', onAction: (f) => got = f),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('share-outbox-bar')), findsNothing);
    c.read(shareOutboxProvider.notifier).put(const [OutboxFile(path: '/x/b.pdf', name: 'b.pdf', size: 1, temp: false)]);
    await tester.pump();
    expect(find.text('b.pdf'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('share-outbox-action')));
    await tester.pump();
    expect(got!.single.name, 'b.pdf');
    expect(find.byKey(const ValueKey('share-outbox-bar')), findsNothing);
  });
}

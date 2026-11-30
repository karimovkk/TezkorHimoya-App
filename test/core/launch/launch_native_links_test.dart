import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ilova havolalarining native sozlamalari (manifest, Swift, Kotlin): brauzer
/// yoki sayt havolasi ilovani ochmaydi; faqat ilovaning o'z sxemasi
/// (`tezkorhimoya://open`, `tezkorhimoya://live`) — vidjet, Live Activity va
/// tizim buyruqlari uchun.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final plugin = File('android/app/src/main/kotlin/uz/tezkorhimoya/tezkor_himoya_app/launch/LaunchPlugin.kt')
      .readAsStringSync();
  final bridge = File('ios/Runner/LaunchBridge.swift').readAsStringSync();
  final plist = File('ios/Runner/Info.plist').readAsStringSync();

  test('Android: no link from a browser or a site opens the app', () {
    expect(manifest.contains('android.intent.category.BROWSABLE'), isFalse);
    expect(manifest.contains('android:host="register"'), isFalse);
    expect(manifest.contains('<activity-alias'), isFalse, reason: 'no https App Link alias');
    expect(manifest.contains('android:autoVerify'), isFalse);
  });

  test('Kotlin and Swift post only {to, source, q?} — no code from a link', () {
    expect(plugin.contains('"ref"'), isFalse);
    expect(bridge.contains('"ref"'), isFalse);
    expect(plugin.contains('"to" to "register"'), isFalse);
    expect(bridge.contains('"to": "register"'), isFalse);
  });

  test('iOS: the URL scheme is registered; the bundle name is "Tezkor Himoya" (BACKEND §8)', () {
    expect(plist, contains('<string>tezkorhimoya</string>'));
    expect(RegExp(r'<key>CFBundleName</key>\s*<string>Tezkor Himoya</string>').hasMatch(plist), isTrue);
    expect(plist.contains('LexGo'), isFalse);
  });
}

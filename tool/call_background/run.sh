#!/bin/sh
# Uchrashuv fon effekti — native yadroni (ios/Runner/CallBackgroundEngine.swift) Mac'da haqiqiy surat bilan
# tekshiradi: ilova fonlari (PNG) eksport qilinadi, yadro va tekshiruv kompilyatsiya qilinadi, natija rasmlari —
# build/call_background/call_bg_*.png. Xato bo'lsa — chiqish kodi 1.
set -e
cd "$(dirname "$0")/../.."
flutter test test_preview/call_backdrops_export_test.dart
mkdir -p build/call_background
swiftc -O -target arm64-apple-macos13 -o build/call_background/harness \
  ios/Runner/CallBackgroundEngine.swift tool/call_background/main.swift
build/call_background/harness assets/images/banners/lawyers.jpg build/call_background build/call_backdrops

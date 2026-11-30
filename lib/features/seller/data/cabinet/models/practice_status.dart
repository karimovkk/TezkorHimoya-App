import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokat guvohnomasining tekshiruv holati (web `verificationStatusOf`).
abstract final class PracticeStatus {
  static const notSubmitted = 'not_submitted';
  static const pendingReview = 'pending_review';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const changesRequested = 'changes_requested';
  static const other = 'other';

  static const known = [notSubmitted, pendingReview, approved, rejected, changesRequested];

  /// Bo'sh → `not_submitted`, noma'lum → `other`.
  static String of(Object? v) {
    final s = str(v).trim();
    if (s.isEmpty) return notSubmitted;
    return known.contains(s) ? s : other;
  }
}

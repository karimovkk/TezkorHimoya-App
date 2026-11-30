import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/quality_complaint.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';

/// Qaysi amal bajarilmoqda (bir vaqtda bittasi).
enum UrgentBusy { none, cancel, rate, join, file }

/// Faylni ochish natijasi.
enum UrgentFileResult { opened, failed }

class UrgentActionsState {
  const UrgentActionsState({
    this.busy = UrgentBusy.none,
    this.rated = false,
    this.ratingClosed = false,
    this.givenStars = 0,
    this.complaint,
  });

  final UrgentBusy busy;

  /// Shu ekranda baho yuborildi.
  final bool rated;

  /// Backend oyna yopiq dedi (409).
  final bool ratingClosed;
  final int givenStars;

  /// 1–2 yulduz bilan ochilgan sifat shikoyati.
  final QualityComplaint? complaint;

  bool get idle => busy == UrgentBusy.none;

  UrgentActionsState copyWith({
    UrgentBusy? busy,
    bool? rated,
    bool? ratingClosed,
    int? givenStars,
    QualityComplaint? complaint,
  }) => UrgentActionsState(
    busy: busy ?? this.busy,
    rated: rated ?? this.rated,
    ratingClosed: ratingClosed ?? this.ratingClosed,
    givenStars: givenStars ?? this.givenStars,
    complaint: complaint ?? this.complaint,
  );
}

/// So'rov tafsilotidagi amallar: bekor qilish, baholash, uchrashuvga
/// qo'shilish, fayl ochish.
final urgentActionsProvider = NotifierProvider.autoDispose.family<UrgentActionsController, UrgentActionsState, String>(
  UrgentActionsController.new,
);

class UrgentActionsController extends Notifier<UrgentActionsState> {
  UrgentActionsController(this.requestId);

  final String requestId;

  UrgentRepository get _repo => ref.read(urgentRepositoryProvider);

  @override
  UrgentActionsState build() => const UrgentActionsState();

  void _idle() {
    if (ref.mounted) state = state.copyWith(busy: UrgentBusy.none);
  }

  /// `POST /urgent-advokat/requests/{id}/cancel` (mijozning o'z yo'li,
  /// 2026-11-23). Xato bo'lsa [ApiError]; 409 `urgent_request_not_cancellable`
  /// da yozuv baribir yangilanadi (holati o'zgargan — sahifa uni ko'rsatadi).
  Future<UrgentRequest?> cancel(String reason) async {
    if (!state.idle) return null;
    state = state.copyWith(busy: UrgentBusy.cancel);
    try {
      final updated = await _repo.cancel(requestId, reason);
      if (ref.mounted) {
        final list = ref.read(myUrgentRequestsProvider.notifier);
        if (updated.id == requestId) list.replace(updated);
        unawaited(list.reload());
      }
      return updated;
    } on ApiError catch (e) {
      if (ref.mounted && UrgentRepository.isNotCancellable(e)) {
        unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
      }
      rethrow;
    } finally {
      _idle();
    }
  }

  /// `POST /urgent-advokat/requests/{id}/rating`. Yopiq oyna (409) xato emas.
  Future<void> rate(UrgentRequest r, {required int stars, String comment = '', String complaint = ''}) async {
    if (!state.idle || stars < 1 || stars > 5) return;
    state = state.copyWith(busy: UrgentBusy.rate);
    try {
      final qc = await _repo.rate(requestId, rating: stars, comment: comment, complaint: complaint);
      if (!ref.mounted) return;
      state = UrgentActionsState(rated: true, givenStars: stars, complaint: qc);
      unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
    } on ApiError catch (e) {
      if (!ref.mounted) return;
      if (UrgentRepository.isRatingClosed(e)) {
        state = r.rating.submitted
            ? state.copyWith(busy: UrgentBusy.none, rated: true)
            : state.copyWith(busy: UrgentBusy.none, ratingClosed: true);
        // Yozuv ham yangilansin (muvaffaqiyatdagidek): ro'yxatdagi "Baholash"
        // va qayta ochilgan sahifa oynani yopiq ko'rsin.
        unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
        return;
      }
      _idle();
      rethrow;
    } catch (_) {
      _idle();
      rethrow;
    }
  }

  /// Faol uchrashuvga qo'shilish (join-token). Xato bo'lsa [ApiError].
  Future<CallSession?> joinMeeting(UrgentRequest r, {required String title}) async {
    if (!state.idle || !r.canJoinMeeting) return null;
    state = state.copyWith(busy: UrgentBusy.join);
    try {
      return await _repo.joinMeeting(r, title: title);
    } finally {
      _idle();
    }
  }

  /// Faylni Bearer bilan yuklab, tizim ilovasida ochadi. Backend domenida
  /// bo'lmagan havola tokensiz tashqi brauzerda (faqat https) ochiladi.
  Future<UrgentFileResult> openAttachment(UrgentAttachment a) async {
    if (!state.idle) return UrgentFileResult.failed;
    state = state.copyWith(busy: UrgentBusy.file);
    try {
      final file = await _repo.download(a);
      if (file == null) {
        return await Links.openHttps(a.url) ? UrgentFileResult.opened : UrgentFileResult.failed;
      }
      final ok = await FileOpener.open(file, fallbackName: a.name.isEmpty ? 'file' : a.name);
      return ok ? UrgentFileResult.opened : UrgentFileResult.failed;
    } finally {
      _idle();
    }
  }
}

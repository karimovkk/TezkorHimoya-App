import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

/// So'rov ekranida bajarilayotgan amal (tugma aylanasi uchun).
enum DocBusy { none, refreshing, file, chat }

/// Kirib bo'lmaydigan holat: 403 yoki 404 (so'rov yakuniy holatda to'xtaydi).
enum DocFatal { none, noAccess, notFound }

/// Bir martalik xabarlar (ekran qisqa xabar ko'rsatadi).
enum DocNotice { ready, stillPending, meetingStarted }

/// Hujjat so'rovi ekranining holati (faqat ko'rish).
class DocRequestState {
  const DocRequestState({
    required this.req,
    required this.stage,
    this.busy = DocBusy.none,
    this.fatal = DocFatal.none,
    this.pollStopped = false,
    this.notice,
    this.noticeSeq = 0,
  });

  final DocRequest req;
  final DocStage stage;
  final DocBusy busy;
  final DocFatal fatal;

  /// Avtomatik tekshiruv vaqti tugadi ("holatni tekshirish" qoladi).
  final bool pollStopped;
  final DocNotice? notice;
  final int noticeSeq;

  DocRequestState copyWith({DocRequest? req, DocStage? stage, DocBusy? busy, DocFatal? fatal, bool? pollStopped}) =>
      DocRequestState(
        req: req ?? this.req,
        stage: stage ?? this.stage,
        busy: busy ?? this.busy,
        fatal: fatal ?? this.fatal,
        pollStopped: pollStopped ?? this.pollStopped,
        notice: notice,
        noticeSeq: noticeSeq,
      );

  /// Yangi bir martalik xabar bilan nusxa.
  DocRequestState withNotice(DocNotice n) => DocRequestState(
    req: req,
    stage: stage,
    busy: busy,
    fatal: fatal,
    pollStopped: pollStopped,
    notice: n,
    noticeSeq: noticeSeq + 1,
  );
}

/// Buyurtma bergan amal havolalari (`*_url` yoki `actions.*`). Ishlatishdan
/// oldin `orderActionPath` bilan tekshiriladi.
class OrderUrls {
  const OrderUrls({
    required this.start,
    required this.checklist,
    required this.negotiations,
    required this.cancellationReview,
    required this.secondOpinion,
    required this.complete,
    required this.cancel,
    required this.chat,
    required this.callCreate,
  });

  static const empty = OrderUrls(
    start: '',
    checklist: '',
    negotiations: '',
    cancellationReview: '',
    secondOpinion: '',
    complete: '',
    cancel: '',
    chat: '',
    callCreate: '',
  );

  final String start;
  final String checklist;
  final String negotiations;
  final String cancellationReview;
  final String secondOpinion;
  final String complete;
  final String cancel;
  final String chat;
  final String callCreate;
}

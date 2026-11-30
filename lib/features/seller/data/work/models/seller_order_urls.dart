/// Buyurtma amallari havolalari (server bergan `*_url` yoki `actions.*`).
///
/// Web: `MarketOrder.urls` (`marketplace.ts`).
class SellerOrderUrls {
  const SellerOrderUrls({
    this.start = '',
    this.checklist = '',
    this.cancellationReview = '',
    this.complete = '',
    this.cancel = '',
    this.chat = '',
  });

  final String start;
  final String checklist;
  final String cancellationReview;
  final String complete;
  final String cancel;
  final String chat;
}

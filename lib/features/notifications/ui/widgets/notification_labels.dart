import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import '../../data/models/notification_category.dart';
import '../../data/models/notification_delivery.dart';
import '../../data/models/notification_prefs.dart';
import '../../logic/notification_template.dart';

/// Foydalanuvchi tekshira oladigan tashqi kanallar (yetkazish holati shular uchun).
const inboxDeliveryChannels = {'push', 'telegram', 'email'};

/// "... orqali" qatorida ko'rsatiladigan kanallar (ilova ichidagisi emas).
const viaChannels = {'push', 'telegram', 'email', 'sms', 'secure_chat', 'meeting_invite'};

String notificationCategoryLabel(AppLocalizations l, NotificationCategory? c) => switch (c) {
  null => l.notificationsCatAll,
  NotificationCategory.orders => l.notificationsCatOrders,
  NotificationCategory.chat => l.notificationsCatChat,
  NotificationCategory.documents => l.notificationsCatDocuments,
  // Ko'rsatilmaydigan bo'lim — nomi kerak bo'lsa, tizim xabari kabi.
  NotificationCategory.system || NotificationCategory.hidden => l.notificationsCatSystem,
};

/// Filtr bo'lagidagi belgi (Phosphor; tanlanganda to'ldirilgan) — sarlavhadagi
/// "Xabarlar" va pastki menyudagi "Buyurtmalar" belgilari bilan bir xil.
/// null — "Hammasi" (qo'ng'iroqcha).
IconData notificationFilterIcon(NotificationCategory? c, {bool selected = false}) => switch (c) {
  null => selected ? AppIcons.notificationsFill : AppIcons.notifications,
  NotificationCategory.orders => selected ? AppIcons.ordersNavActive : AppIcons.ordersNav,
  NotificationCategory.chat => selected ? AppIcons.chatsActive : AppIcons.chats,
  NotificationCategory.documents => selected ? AppIcons.documentFill : AppIcons.document,
  NotificationCategory.system || NotificationCategory.hidden => AppIcons.info,
};

/// Bo'lim belgisi. Buyurtmalar — portfel ([AppIcons.experience]): [AppIcons.work]
/// bilan bitta kod nuqtasidagi [AppIcons.roleLawyer] glif jadvalida advokat
/// rasmini olib kelardi (0xe0ee to'qnashuvi).
IconData notificationCategoryIcon(NotificationCategory c) => switch (c) {
  NotificationCategory.orders => AppIcons.experience,
  NotificationCategory.chat => AppIcons.chat,
  NotificationCategory.documents => AppIcons.document,
  NotificationCategory.system || NotificationCategory.hidden => AppIcons.info,
};

/// Bo'lim belgisi rangi (ilova qoidasi — bitta brend ko'ki, belgilar bir
/// rangli; sariq, yashil va qizil yo'q): ish bilan bog'liq bo'limlar
/// (buyurtmalar, xabarlar, hujjatlar) — ko'k, tizim — kulrang. Bo'limlar
/// belgisi bilan farqlanadi.
Color notificationCategoryColor(ColorScheme cs, NotificationCategory c) => switch (c) {
  NotificationCategory.orders || NotificationCategory.chat || NotificationCategory.documents => cs.primary,
  NotificationCategory.system || NotificationCategory.hidden => cs.onSurfaceVariant,
};

/// Sozlama kaliti belgisi.
IconData notificationPrefIcon(NotificationPrefKey k) => switch (k) {
  NotificationPrefKey.push => AppIcons.smartphone,
  NotificationPrefKey.sms => AppIcons.sms,
  NotificationPrefKey.telegram => AppIcons.telegram,
  NotificationPrefKey.email => AppIcons.envelope,
  NotificationPrefKey.orders => notificationCategoryIcon(NotificationCategory.orders),
  NotificationPrefKey.messages => notificationCategoryIcon(NotificationCategory.chat),
};

/// Sozlama kaliti rangi: kanallar — ko'k, mavzular — bo'lim rangi.
Color notificationPrefColor(ColorScheme cs, NotificationPrefKey k) => switch (k) {
  NotificationPrefKey.orders => notificationCategoryColor(cs, NotificationCategory.orders),
  NotificationPrefKey.messages => notificationCategoryColor(cs, NotificationCategory.chat),
  _ => cs.primary,
};

String notificationChannelLabel(AppLocalizations l, String channel) => switch (channel) {
  'in_app' => l.notificationsChannelInApp,
  'push' => l.notificationsChannelPush,
  'telegram' => l.notificationsChannelTelegram,
  'email' => l.notificationsChannelEmail,
  'sms' => l.notificationsChannelSms,
  'secure_chat' => l.notificationsChannelSecureChat,
  'meeting_invite' => l.notificationsChannelMeetingInvite,
  _ => humanizeSlug(channel),
};

String notificationDeliveryLabel(AppLocalizations l, NotificationDelivery d) => switch (d.tone) {
  DeliveryTone.delivered => l.notificationsDeliveryDelivered,
  DeliveryTone.pending => l.notificationsDeliveryPending,
  DeliveryTone.failed => l.notificationsDeliveryFailed,
  DeliveryTone.unknown => d.status.trim().isEmpty ? l.notificationsDeliveryUnknown : humanizeSlug(d.status),
};

String notificationPrefLabel(AppLocalizations l, NotificationPrefKey k) => switch (k) {
  NotificationPrefKey.push => l.notificationsPrefPush,
  NotificationPrefKey.sms => l.notificationsPrefSms,
  NotificationPrefKey.telegram => l.notificationsPrefTelegram,
  NotificationPrefKey.email => l.notificationsPrefEmail,
  NotificationPrefKey.orders => l.notificationsPrefOrders,
  NotificationPrefKey.messages => l.notificationsPrefMessages,
};

/// Buyurtma holati (web `useOrderStatusLabel`): ma'lum so'z tarjima
/// qilinadi, noma'lumi tartiblanib ko'rsatiladi.
String notificationOrderStatusLabel(AppLocalizations l, String status) {
  final s = notificationStatusOf(status);
  return switch (s) {
    'new' => l.notificationsOrderStatusNew,
    'waiting_info' => l.notificationsOrderStatusWaitingInfo,
    'waiting_docs' => l.notificationsOrderStatusWaitingDocs,
    'pending' => l.notificationsOrderStatusPending,
    'cancellation_review' => l.notificationsOrderStatusCancellationReview,
    'seller_selection' => l.notificationsOrderStatusSellerSelection,
    'sent_to_seller' => l.notificationsOrderStatusSentToSeller,
    'accepted' => l.notificationsOrderStatusAccepted,
    'started' => l.notificationsOrderStatusStarted,
    'in_progress' => l.notificationsOrderStatusInProgress,
    'result_ready' => l.notificationsOrderStatusResultReady,
    'quality_check' => l.notificationsOrderStatusQualityCheck,
    'delivered' => l.notificationsOrderStatusDelivered,
    'client_confirmation' => l.notificationsOrderStatusClientConfirmation,
    'completed' => l.notificationsOrderStatusCompleted,
    'rated' => l.notificationsOrderStatusRated,
    'lost' => l.notificationsOrderStatusLost,
    'cancelled' => l.notificationsOrderStatusCancelled,
    'declined' => l.notificationsOrderStatusDeclined,
    'resolution_required' => l.notificationsOrderStatusResolutionRequired,
    'reassigned' => l.notificationsOrderStatusReassigned,
    // Operator yopgan buyurtma ([notificationStatusOf]).
    'closed' => l.notificationsOrderStatusClosed,
    _ => humanizeSlug(s),
  };
}

import 'package:tezkor_himoya_app/core/session/app_user.dart';

/// «Xato va takliflar» murojaat turi (web `FeedbackPage` `KINDS`).
enum FeedbackKind {
  bug,
  idea,
  other;

  /// `POST /support/tickets` `source` (web `SOURCE`).
  String get source => switch (this) {
    bug => 'feedback_bug',
    idea => 'feedback_suggestion',
    other => 'feedback_other',
  };

  /// Murojaat kategoriyasi (web `CATEGORY`).
  String get category => this == bug ? 'technical' : 'general';

  /// Xato — `high`, qolgani — `normal`.
  String get priority => this == bug ? 'high' : 'normal';

  /// `context.feedback_type` (web: `idea` → `suggestion`).
  String get feedbackType => switch (this) {
    bug => 'bug',
    idea => 'suggestion',
    other => 'other',
  };

  /// Murojaatning `source` idan tur (ro'yxat uchun; noma'lum — xato).
  static FeedbackKind ofSource(String source) => switch (source) {
    'feedback_suggestion' => idea,
    'feedback_other' => other,
    _ => bug,
  };
}

/// Web portal roli (`client` | `lawyer` | `advocate`) — `context.role` va sahifa manzili uchun.
String feedbackWebRole(AppRole? role) => switch (role) {
  AppRole.lawyer => 'lawyer',
  AppRole.advocate => 'advocate',
  _ => 'client',
};

/// Bo'lim (web `groupsFor(role)` kalitlari) va uning web portal manzili
/// (`context.module`, `context.page_url`).
class FeedbackModule {
  const FeedbackModule(this.key, this.path);

  final String key;

  /// Portal ichidagi yo'l (`/portal/<rol>` dan keyin; '' — bosh sahifa).
  final String path;

  String pageUrl(String webRole) => path.isEmpty ? '/portal/$webRole' : '/portal/$webRole/$path';
}

/// Rolga ko'ra bo'limlar ro'yxati (web `portalNav.groupsFor`, «Xato va
/// takliflar»ning o'zisiz) — tartib ham webdagidek.
List<FeedbackModule> feedbackModulesFor(AppRole? role) {
  if (role == AppRole.lawyer || role == AppRole.advocate) {
    final advocate = role == AppRole.advocate;
    return [
      const FeedbackModule('dashboard', ''),
      FeedbackModule('newOrders', advocate ? 'opportunities' : 'marketplace'),
      const FeedbackModule('marketplaceOrders', 'marketplace-orders'),
      const FeedbackModule('urgent', 'urgent'),
      const FeedbackModule('documentRequests', 'document-requests'),
      const FeedbackModule('cases', 'cases'),
      const FeedbackModule('clients', 'clients'),
      const FeedbackModule('calendar', 'calendar'),
      const FeedbackModule('tasks', 'tasks'),
      const FeedbackModule('files', 'files'),
      advocate ? const FeedbackModule('organization', 'organization') : const FeedbackModule('documents', 'documents'),
      const FeedbackModule('ai', 'assistant'),
      FeedbackModule('messages', advocate ? 'messages' : 'chat'),
      const FeedbackModule('meetings', 'meetings'),
      const FeedbackModule('services', 'services'),
      const FeedbackModule('profile', 'profile'),
      const FeedbackModule('support', 'support'),
    ];
  }
  return const [
    FeedbackModule('dashboard', ''),
    FeedbackModule('sos', 'sos'),
    FeedbackModule('urgent', 'urgent'),
    FeedbackModule('services', 'services'),
    FeedbackModule('lawyers', 'lawyers'),
    FeedbackModule('ai', 'ai'),
    FeedbackModule('works', 'works'),
    FeedbackModule('marketplaceOrders', 'marketplace-orders'),
    FeedbackModule('documentRequests', 'documents'),
    FeedbackModule('messages', 'messages'),
    FeedbackModule('support', 'support'),
    FeedbackModule('profile', 'profile'),
  ];
}

/// Mavzu kamida shuncha belgi (web `subject.trim().length < 3`).
const feedbackSubjectMin = 3;

/// Mavzu ko'pi bilan (web `maxLength={255}`).
const feedbackSubjectMax = 255;

/// Tafsilot kamida va ko'pi bilan (web `MAX = 1000`).
const feedbackDetailsMin = 10;
const feedbackDetailsMax = 1000;

/// Skrinshot: JPEG data URL (web `context.screenshot`).
class FeedbackShot {
  const FeedbackShot({required this.name, required this.dataUrl, this.mime = 'image/jpeg'});

  final String name;
  final String mime;
  final String dataUrl;
}

/// `POST /support/tickets` tanasining `context` qismi (web `FeedbackPage.submit`).
Map<String, dynamic> feedbackContext({
  required FeedbackKind kind,
  required FeedbackModule module,
  required AppRole? role,
  required bool notifyWhenAnswered,
  FeedbackShot? shot,
}) {
  final webRole = feedbackWebRole(role);
  return {
    'feedback_type': kind.feedbackType,
    'module': module.key,
    'page_url': module.pageUrl(webRole),
    'role': webRole,
    'notify_when_answered': notifyWhenAnswered,
    if (shot != null) 'screenshot': {'name': shot.name, 'mime': shot.mime, 'data_url': shot.dataUrl},
  };
}

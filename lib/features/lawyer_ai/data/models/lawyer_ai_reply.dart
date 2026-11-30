import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Javob turi (backend `intent`).
enum LawyerAiIntent {
  answer('answer'),
  navigation('navigation'),
  search('search'),
  readData('read_data'),
  actionPreview('action_preview'),
  clarification('clarification'),
  permissionDenied('permission_denied'),
  unsupported('unsupported');

  const LawyerAiIntent(this.wire);

  final String wire;

  static LawyerAiIntent? tryParse(String raw) {
    for (final i in values) {
      if (i.wire == raw) return i;
    }
    return null;
  }
}

/// Javobdagi sahifa havolasi — web yo'li (`/portal/advocate/...`) yoki
/// sahifa `page_id` si. Ilova yo'liga `lawyerAiRoute` aylantiradi.
class LawyerAiNav {
  const LawyerAiNav({required this.route, required this.pageId, required this.title, this.params = const {}});

  final String route;
  final String pageId;
  final String title;

  /// Yo'ldagi `{id}` kabi joylar uchun qiymatlar (faqat matn va son).
  final Map<String, String> params;
}

/// Javob nimaga asoslangani (backend sahifasi, ish, hujjat …).
class LawyerAiSource {
  const LawyerAiSource({required this.type, required this.id, required this.title, required this.route});

  final String type;
  final String id;
  final String title;
  final String route;
}

/// Javobdagi taklif (web `CopilotActionPreview`): qoralama sifatida saqlash
/// mumkin bo'lgani ([saveable] — `save_draft`, `draft_client_reply` …) faqat
/// foydalanuvchi bosib, tasdiqlagandan keyin saqlanadi
/// (`POST /api/ai/actions/execute`); qolgani — faqat ko'rish ("bu amalni AI
/// bajarmaydi").
class LawyerAiAction {
  const LawyerAiAction({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    this.entityType = '',
    this.entityId = '',
    this.requiresConfirmation = true,
    this.route = '',
  });

  /// Qoralama sifatida saqlanadigan turlar (web `COPILOT_DRAFT_TYPES`).
  static const draftTypes = {
    'save_draft',
    'save_note',
    'save_work_plan',
    'save_timeline',
    'save_evidence_map',
    'save_meeting_summary',
    'draft_client_reply',
    'draft_complaint',
    'draft_document',
    'create_handoff',
  };

  /// `action_id ?? id`, bo'lmasa — tur.
  final String id;
  final String type;
  final String title;

  /// Taklif matni (bo'sh bo'lishi mumkin — saqlashda javob matni olinadi).
  final String content;

  /// Taklif boshqa ishga tegishli bo'lsa ('' — suhbatdagi ish).
  final String entityType;
  final String entityId;
  final bool requiresConfirmation;

  /// Bajarilmaydigan amal uchun sahifa (web yo'li; ilova yo'liga aylantiriladi).
  final String route;

  /// Qoralama sifatida saqlash mumkinmi.
  bool get saveable => draftTypes.contains(type);
}

/// TH AI javobi: `POST /api/ai/assistant` (`mode: lawyer_copilot`).
///
/// Web manbasi: `law/lib/services/copilotPanel.ts` (`normCopilotReply`).
/// Zaxira kalitlari: `answer ?? message ?? text`, `navigation.route ?? url`,
/// `title ?? label`, manbada `type ?? kind`, `id ?? page_id`,
/// `title ?? label ?? name`, `route ?? url`.
class LawyerAiReply {
  const LawyerAiReply({
    required this.requestId,
    required this.sessionId,
    required this.intent,
    required this.answer,
    this.navigation,
    this.sources = const [],
    this.actions = const [],
    this.provider = '',
    this.partial = false,
  });

  /// Cheklangan rejimdagi provayderlar (javob soddalashtirilgan bo'lishi mumkin).
  static const limitedProviders = {'openai_text_fallback', 'fallback', 'local_navigation'};

  /// Ko'rsatiladigan manbalar soni (web kabi).
  static const maxSources = 6;

  final String requestId;
  final String sessionId;
  final LawyerAiIntent intent;

  /// Javob matni (sodda markdown: sarlavha, ro'yxat, **qalin**). Bo'sh bo'lishi mumkin.
  final String answer;
  final LawyerAiNav? navigation;
  final List<LawyerAiSource> sources;

  /// Takliflar (zaxira provayderda — yo'q, web `showActions`).
  final List<LawyerAiAction> actions;
  final String provider;

  /// Ba'zi vositalar ma'lumotni yuklay olmadi (`tool_results[].ok == false`).
  final bool partial;

  /// Cheklangan rejim (zaxira provayder).
  bool get limited => limitedProviders.contains(provider);

  factory LawyerAiReply.fromJson(Object? raw, {required String requestId, required String sessionId}) {
    final d = dict(raw);
    final nav = dict(d['navigation']);
    final navRoute = str(pickDefined(nav, const ['route', 'url'])).trim();
    final navPage = str(nav['page_id']).trim();
    final navigation = navRoute.isNotEmpty || navPage.isNotEmpty
        ? LawyerAiNav(
            route: navRoute,
            pageId: navPage,
            title: str(pickDefined(nav, const ['title', 'label'])).trim(),
            params: _strMap(nav['params']),
          )
        : null;
    final intent =
        LawyerAiIntent.tryParse(str(d['intent']).trim()) ??
        (navigation != null ? LawyerAiIntent.navigation : LawyerAiIntent.answer);
    final provider = str(dict(d['metadata'])['provider']).trim();
    final partial = listOf(d['tool_results']).any((x) {
      final t = dict(x);
      final r = dict(pickDefined(t, const ['result', 'output']));
      final named = str(pickDefined(t, const ['name', 'tool']) ?? r['tool']).trim().isNotEmpty;
      return named && (t['ok'] == false || r['ok'] == false);
    });
    // Zaxira provayderda takliflar ko'rsatilmaydi (web: `showActions`).
    final fallback = provider == 'openai_text_fallback' || provider == 'fallback';
    final rid = str(d['request_id']).trim();
    final sid = str(d['session_id']).trim();
    return LawyerAiReply(
      requestId: rid.isNotEmpty ? rid : requestId,
      sessionId: sid.isNotEmpty ? sid : sessionId,
      intent: intent,
      answer: str(pickDefined(d, const ['answer', 'message', 'text'])),
      navigation: navigation,
      sources: [for (final x in listOf(d['sources'])) ?_source(dict(x))].take(maxSources).toList(growable: false),
      actions: fallback ? const [] : [for (final x in listOf(d['actions'])) ?_action(dict(x))],
      provider: provider,
      partial: partial,
    );
  }

  static LawyerAiSource? _source(Map<String, dynamic> s) {
    final title = str(pickDefined(s, const ['title', 'label', 'name'])).trim();
    if (title.isEmpty) return null;
    return LawyerAiSource(
      type: str(pickDefined(s, const ['type', 'kind'])).trim(),
      id: str(pickDefined(s, const ['id', 'page_id'])).trim(),
      title: title,
      route: str(pickDefined(s, const ['route', 'url'])).trim(),
    );
  }

  /// Taklif (web `normCopilotReply`): id (`action_id ?? id`, bo'lmasa tur)
  /// va nomi yoki matni bo'lsa ko'rsatiladi. Matn:
  /// `payload.content ?? content ?? preview_content ?? text ?? preview`.
  static LawyerAiAction? _action(Map<String, dynamic> a) {
    final p = dict(pickDefined(a, const ['payload', 'preview']));
    final preview = a['preview'];
    final type = str(pickDefined(a, const ['type', 'action_type', 'kind'])).trim();
    final ownId = str(pickDefined(a, const ['action_id', 'id'])).trim();
    final id = ownId.isNotEmpty ? ownId : type;
    final title = str(pickDefined(a, const ['title', 'label']) ?? p['title'] ?? a['name']).trim();
    final content = str(
      p['content'] ??
          pickDefined(a, const ['content', 'preview_content', 'text']) ??
          (preview is String ? preview : null),
    ).trim();
    if (id.isEmpty || (title.isEmpty && content.isEmpty)) return null;
    return LawyerAiAction(
      id: id,
      type: type,
      title: title,
      content: content,
      entityType: str(a['entity_type'] ?? p['entity_type']).trim(),
      entityId: str(a['entity_id'] ?? p['entity_id']).trim(),
      requiresConfirmation: a['requires_confirmation'] != false,
      route: str(a['route']).trim(),
    );
  }

  static Map<String, String> _strMap(Object? v) => {
    for (final e in dict(v).entries)
      if (e.value is String || e.value is num) e.key: e.value.toString(),
  };
}

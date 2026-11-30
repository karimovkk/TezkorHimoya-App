// Holat belgilari (IconBadge) ko'rinishi: flutter test test_preview/state_icons_preview_test.dart
// → build/previews/state_icons_*.png
//
// - state_icons_motions_{1,2,3}[_dark].png — har harakat: tinch holat va faol qismning 6 lahzasi.
// - state_icons_gallery[_dark].png — jadvaldagi hamma belgilar (tinch holatda).
// - state_icons_colors.png — xato (qizil), kulrang, ogohlantirish va yashil ranglar.
// - state_icons_reviews.png — foydalanuvchi skrinshotidagi "Baholash va sharhlar" (bo'sh).
// - state_icons_search / _notifications / _offline / _320 / _text13 — haqiqiy holat ko'rinishlari.
// - state_icons_rows.png — qatordagi bo'sh holatlar (IconTile o'rniga IconBadge), yordam yozishmasi
//   va AI tarixidagi bo'sh karta (tungi mavzu).
// - state_icons_success[_dark].png — SuccessBadge: "✓" o'yilib chiziladi, nurlar tarqaladi, so'ng tayyor belgi.
// - state_icons_urgent.png — Tezkor advokat holati: "Advokat qidirilmoqda" (lupa qidiradi) va boshqalar.
// - state_icons_dialog_chat_320.png — oyna belgisi o'rtada, tor ekran va katta matnda tugma yozuvi
//   so'z o'rtasidan bo'linmaydi.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/theme/state_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/success_badge.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/my_review.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/logic/reviews_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/reviews_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_no_messages.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

import 'preview_harness.dart';

/// Har harakat uchun namunaviy belgi (jadvaldagi asosiy foydalanuvchisi).
const _rows = <(String, IconData)>[
  ('search · lupa', AppIcons.duoSearch),
  ('lock · qulf', AppIcons.duoLock),
  ('ring · qo\'ng\'iroqcha', AppIcons.duoBell),
  ('typing · chat', AppIcons.duoChats),
  ('typing · sms', AppIcons.duoChatText),
  ('twinkle · yulduz', AppIcons.duoStar),
  ('twinkle · kubok', AppIcons.duoTrophy),
  ('flip · qum soat', AppIcons.duoHourglass),
  ('zap · chaqmoq', AppIcons.duoBolt),
  ('listen · quloqchin', AppIcons.duoSupport),
  ('pop · qalqon', AppIcons.duoShieldCheck),
  ('pop · muhr', AppIcons.duoSealCheck),
  ('swing · yorliq', AppIcons.duoTag),
  ('swing · tarozi', AppIcons.duoScales),
  ('turn · kalit', AppIcons.duoKey),
  ('tick · soat', AppIcons.duoClock),
  ('calendar · taqvim', AppIcons.duoCalendar),
  ('hop · odam', AppIcons.duoUser),
  ('hop · oila', AppIcons.duoFamily),
  ('shake · ogohlantirish', AppIcons.duoWarning),
  ('shake · bekor', AppIcons.cancel),
  ('buzz · telefon', AppIcons.duoMobile),
  ('offline · internet', AppIcons.duoOffline),
  ('send · telegram', AppIcons.duoTelegram),
  ('handshake', AppIcons.duoHandshake),
  ('alarm · sirena', AppIcons.duoSiren),
  ('float · bo\'sh quti', AppIcons.duoEmpty),
  ('float · hujjat', AppIcons.duoDocument),
  ('float · trubka', AppIcons.duoPhone),
];

const _phases = [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9];
const _cell = 70.0;
const _badge = 64.0;
const _label = 118.0;

class _Sheet extends StatelessWidget {
  const _Sheet(this.rows);

  final List<(String, IconData)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: _label),
                  for (final p in _phases)
                    SizedBox(
                      width: _cell,
                      child: Text(p == 0 ? 'tinch' : 't = $p', style: muted, textAlign: TextAlign.center),
                    ),
                ],
              ),
              for (final (name, icon) in rows)
                SizedBox(
                  height: _cell + 4,
                  child: Row(
                    children: [
                      SizedBox(
                        width: _label,
                        child: Text(
                          '$name\n${StateGlyphs.of(icon).motion.name} ${StateGlyphs.of(icon).motion.active.inMilliseconds} ms',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      for (final p in _phases)
                        SizedBox.square(
                          dimension: _cell,
                          child: Center(
                            child: IconBadge(icon: icon, size: _badge, debugPhase: p),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery();

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final icons = [
      for (final (icon, glyph) in StateGlyphs.entries)
        if (seen.add('${glyph.asset ?? glyph.shape ?? glyph.icon}')) icon,
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            children: [
              for (final icon in icons)
                SizedBox.square(
                  dimension: 64,
                  child: Center(child: IconBadge(icon: icon, size: 60, debugPhase: 0)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Colors extends StatelessWidget {
  const _Colors();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final warning = AppTone.warning.colors(cs).$2;
    final rows = <(String, IconData, Color, double)>[
      ('xato · qizil', AppIcons.duoWarning, cs.error, 0.3),
      ('bekor · qizil', AppIcons.cancel, cs.error, 0.3),
      ('internet · kulrang', AppIcons.duoOffline, cs.onSurfaceVariant, 0.45),
      ('soat · kulrang', AppIcons.duoClock, cs.onSurfaceVariant, 0.2),
      ('qum soat · sariq', AppIcons.duoHourglass, warning, 0.4),
      ('hamyon · sariq', AppIcons.duoWallet, warning, 0.45),
      ('tasdiq · yashil', AppIcons.duoCheckCircle, cs.tertiary, 0.2),
      ('kubok · qizil', AppIcons.duoTrophy, cs.error, 0.3),
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (name, icon, color, phase) in rows)
                SizedBox(
                  width: 88,
                  child: Column(
                    children: [
                      IconBadge(icon: icon, color: color, size: 80, debugPhase: phase),
                      Text(name, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyReviews extends ReviewsController {
  @override
  Future<ReviewsData> build() async => const ReviewsData(pending: <ReviewTarget>[], mine: <MyReview>[]);
}

/// Bo'sh holat (haqiqiy `EmptyView`) — sarlavhali sahifa ichida.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child});

  final String Function(AppLocalizations l) title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title(AppLocalizations.of(context)))),
    body: child,
  );
}

/// Kartadagi bo'sh holat qatori — ekranlardagi tuzilma bilan bir xil
/// (belgi, oraliq, sarlavha va izoh).
class _Row extends StatelessWidget {
  const _Row(this.icon, this.size, this.gap, this.title, this.text, {this.grey = false});

  final IconData icon;
  final double size;
  final double gap;
  final String title;
  final String? text;
  final bool grey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Row(
          children: [
            IconBadge(icon: icon, size: size, color: grey ? cs.onSurfaceVariant : null),
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  if (text != null) ...[
                    const SizedBox(height: 2),
                    Text(text!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Row(AppIcons.ordersNav, 48, 11, l.homeWorksEmpty, l.homeWorksEmptyText),
            _Row(AppIcons.star, 46, 9, l.lawyersReviewsEmpty, l.lawyersReviewsEmptyText),
            _Row(AppIcons.store, 46, 9, l.lawyersServicesEmpty, null),
            _Row(AppIcons.inbox, 48, 11, l.sellerCabinetNewOrdersEmpty, l.sellerCabinetNewOrdersEmptyText, grey: true),
            const SupportNoMessages(),
            const SizedBox(height: 12),
            Theme(
              data: AppTheme.aiNight(),
              child: Builder(
                builder: (context) {
                  final cs = Theme.of(context).colorScheme;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: AppColors.aiNight(cs),
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppCard(
                        padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                        child: Column(
                          children: [
                            const IconBadge(icon: AppIcons.duoChats, size: 60),
                            const SizedBox(height: 4),
                            Text(
                              l.aiNoChats,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l.aiNoChatsHint,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Text(' ', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// SuccessBadge "chizilishi" lahzalari va tayyor belgi.
class _SuccessSheet extends StatelessWidget {
  const _SuccessSheet();

  static const _steps = [0.08, 0.2, 0.35, 0.5, 0.65, 0.8, 1.0];

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.labelSmall;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              for (final p in _steps)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SuccessBadge(size: 56, debugProgress: p),
                      Text(p == 1 ? 'tayyor' : '$p', style: muted),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tezkor advokat so'rov sahifasining boshi — har holat (birinchisi: advokat qidirilmoqda).
class _UrgentHeroes extends StatelessWidget {
  const _UrgentHeroes();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final status in ['open_pool', 'claimed', 'in_progress', 'completed', 'cancelled', 'expired'])
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: UrgentStatusHead(request: UrgentRequest.fromJson({'id': 'r-$status', 'status': status})),
            ),
        ],
      ),
    ),
  );
}

/// Oynani ochadigan tugma (oyna belgisi haqiqiy `AlertDialog.icon` da).
class _DialogHost extends StatelessWidget {
  const _DialogHost(this.open);

  final void Function(BuildContext context) open;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Builder(
        builder: (context) => TextButton(onPressed: () => open(context), child: const Text('open')),
      ),
    ),
  );
}

void main() {
  setUpAll(loadPreviewFonts);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  for (final dark in [false, true]) {
    final suffix = dark ? '_dark' : '';
    testWidgets('motion sheets$suffix', (tester) async {
      for (var i = 0; i * 11 < _rows.length; i++) {
        final rows = _rows.skip(i * 11).take(11).toList();
        await savePreview(
          tester,
          'state_icons_motions_${i + 1}$suffix',
          _Sheet(rows),
          dark: dark,
          size: Size(_label + _cell * _phases.length + 24, 60 + rows.length * (_cell + 4)),
        );
      }
    });

    testWidgets('gallery$suffix', (tester) async {
      await savePreview(tester, 'state_icons_gallery$suffix', const _Gallery(), dark: dark, size: const Size(400, 640));
    });
  }

  testWidgets('colours', (tester) async {
    await savePreview(tester, 'state_icons_colors', const _Colors(), size: const Size(400, 300));
  });

  testWidgets('reviews empty (user screenshot)', (tester) async {
    final overrides = [reviewsProvider.overrideWith(_EmptyReviews.new)];
    IconBadge.debugPhaseOverride = 0.3;
    await savePreview(tester, 'state_icons_reviews', const ReviewsScreen(), overrides: overrides);
    IconBadge.debugPhaseOverride = 0;
    await savePreview(tester, 'state_icons_reviews_rest', const ReviewsScreen(), overrides: overrides);
    IconBadge.debugPhaseOverride = 0.3;
    await savePreview(tester, 'state_icons_reviews_dark', const ReviewsScreen(), overrides: overrides, dark: true);
  });

  testWidgets('search, notifications, offline in context', (tester) async {
    IconBadge.debugPhaseOverride = 0.3;
    await savePreview(
      tester,
      'state_icons_search',
      _Page(
        title: (l) => l.lawyersTitle,
        child: Builder(
          builder: (context) {
            final l = AppLocalizations.of(context);
            return EmptyView(icon: AppIcons.duoSearch, title: l.lawyersEmpty, message: l.lawyersEmptyText);
          },
        ),
      ),
    );
    IconBadge.debugPhaseOverride = 0.22;
    await savePreview(
      tester,
      'state_icons_notifications',
      _Page(
        title: (l) => l.notificationsTitle,
        child: Builder(
          builder: (context) =>
              EmptyView(icon: AppIcons.duoBell, message: AppLocalizations.of(context).notificationsEmpty),
        ),
      ),
    );
    IconBadge.debugPhaseOverride = 0.45;
    await savePreview(
      tester,
      'state_icons_offline',
      _Page(
        title: (l) => l.lawyersTitle,
        child: ErrorView(error: ApiError.network(), onRetry: () {}),
      ),
    );
  });

  testWidgets('narrow 320 and text ×1.3', (tester) async {
    IconBadge.debugPhaseOverride = 0.3;
    final overrides = [reviewsProvider.overrideWith(_EmptyReviews.new)];
    await savePreview(
      tester,
      'state_icons_320',
      const ReviewsScreen(),
      overrides: overrides,
      size: const Size(320, 568),
    );
    await savePreview(
      tester,
      'state_icons_text13',
      overrides: overrides,
      MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.3,
        maxScaleFactor: 1.3,
        child: _Page(
          title: (l) => l.lawyersTitle,
          child: Builder(
            builder: (context) {
              final l = AppLocalizations.of(context);
              return EmptyView(icon: AppIcons.duoSearch, title: l.lawyersEmpty, message: l.lawyersEmptyText);
            },
          ),
        ),
      ),
    );
  });

  testWidgets('converted rows, support thread, AI history card', (tester) async {
    IconBadge.debugPhaseOverride = 0.3;
    await savePreview(tester, 'state_icons_rows', const _Rows(), size: const Size(393, 1150));
  });

  testWidgets('success badge: draw-on frames and the finished glyph (light and dark)', (tester) async {
    await savePreview(tester, 'state_icons_success', const _SuccessSheet(), size: const Size(430, 110));
    await savePreview(
      tester,
      'state_icons_success_dark',
      const _SuccessSheet(),
      dark: true,
      size: const Size(430, 110),
    );
  });

  testWidgets('urgent heroes: searching for a lawyer and the other states', (tester) async {
    IconBadge.debugPhaseOverride = 0.3;
    await savePreview(tester, 'state_icons_urgent', const _UrgentHeroes(), size: const Size(393, 1500));
  });

  // "Chatni yakunlash" — endi Material dialog emas, chat sahifasidagi bilan bir xil
  // pastki oyna (showReasonSheet; w1-sheets, 2026-11-23).
  testWidgets('chat complete sheet at 320 pt, text ×1.3: "Yakunlash" stays one word', (tester) async {
    IconBadge.debugPhaseOverride = 0.45;
    await savePreview(
      tester,
      'state_icons_dialog_chat_base',
      MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.3,
        maxScaleFactor: 1.3,
        child: _DialogHost((context) {
          final l = AppLocalizations.of(context);
          showReasonSheet(
            context,
            icon: AppIcons.duoChatText,
            title: l.chatComplete,
            lead: l.chatCompleteConfirm,
            label: l.chatCompleteSummary,
            hint: l.chatCompleteSummaryHint,
            helper: l.chatCompleteSummaryHelp,
            maxLength: 2000,
            confirmLabel: l.chatCompleteSubmit,
            busyLabel: l.chatCompleteBusy,
            keepLabel: l.commonBack,
            submit: (_, _) async {},
          );
        }),
      ),
      size: const Size(320, 640),
    );
    await tester.tap(find.text('open'));
    await captureCurrent(tester, 'state_icons_dialog_chat_320');
  });

  testWidgets('every motion is in the sheets', (tester) async {
    final shown = {for (final (_, icon) in _rows) StateGlyphs.of(icon).motion};
    expect(shown, containsAll(StateMotion.values));
  });
}

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_entry.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_count_pill.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';

import 'package:tezkor_himoya_app/features/profile/logic/account_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/app_version_footer.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/legal_data_group.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/profile_header.dart';

/// Mijozning "Profil" tabi: tepada ekran chetigacha ko'k profil boshi
/// (`ProfileHeader`, 2026-11-16 foydalanuvchi namunasi — avatar, ism, ikki
/// tugma), keyin guruhlangan menyu — ishlarim va sharhlarim; hisob va
/// xavfsizlik; ilova; huquqiy va maxfiylik — va oxirida "Chiqish". Bo'limlar ketma-ket yumshoq paydo bo'ladi. Ko'k bosh status bar
/// ostidan o'tadi; u surilib ketgach status bar ostida sahifa rangidagi qatlam
/// paydo bo'ladi (soat va belgilar o'qilsin).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _scroll = ScrollController();
  final _headerKey = GlobalKey();

  /// Ko'k bosh status bar ostidan chiqib ketdi.
  final _pastHeader = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pastHeader.dispose();
    super.dispose();
  }

  void _onScroll() {
    final box = _headerKey.currentContext?.findRenderObject();
    final height = box is RenderBox && box.hasSize ? box.size.height : 0.0;
    final top = MediaQuery.paddingOf(context).top;
    _pastHeader.value = height > 0 && _scroll.offset > height - top;
  }

  Future<void> _refresh() async {
    final session = ref.read(sessionProvider.notifier);
    await Future.wait<void>([
      ref.refresh(accountProvider.future).then<void>((_) {}, onError: (_) {}),
      session.refreshUser().then<void>((_) {}, onError: (_) {}),
    ]);
  }

  Future<void> _signOut() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l.profileSignOutTitle,
      message: l.profileSignOutText,
      confirmLabel: l.profileSignOut,
      danger: true,
    );
    if (ok) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tfaOn = ref.watch(twoFactorStatusProvider.select((s) => s?.enabled ?? false));
    final lockOn = ref.watch(appLockProvider.select((s) => s.lockEnabled));
    final secured = tfaOn || lockOn;
    final mode = ref.watch(themeModeProvider);

    final languageName = ref.watch(appLanguageProvider).nativeName(l);
    final themeName = switch (mode) {
      ThemeMode.light => l.profileThemeLight,
      ThemeMode.dark => l.profileThemeDark,
      ThemeMode.system => l.profileThemeSystem,
    };

    // Pastki menyu bo'limi ("Buyurtmalar") — o'sha tabga o'tadi, qolganlari ustiga ochiladi. 2026-11-28 (egasi
    // namunasi): chiziqli to'q kulrang belgilar, guruh sarlavhalarisiz, qiymat — o'ngda kulrang.
    MenuTile link(IconData icon, String title, String route, {String? subtitle, String? value, Widget? trailing}) =>
        MenuTile(
          icon: icon,
          title: title,
          subtitle: subtitle,
          value: value,
          trailing: trailing,
          line: true,
          onTap: () => Routes.isTabRoot(route) ? context.go(route) : context.push(route),
        );

    // Bo'limlar ketma-ket paydo bo'ladi (40 ms oraliq, ko'pi bilan 6 qadam);
    // ko'k boshdan keyingilari chetlardan 16 pt ichkarida.
    Widget item(int i, Widget child) => FadeSlideIn(
      delay: Duration(milliseconds: 40 * math.min(i, 6)),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
    );
    final theme = Theme.of(context);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator.adaptive(
            onRefresh: _refresh,
            edgeOffset: top,
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              // iOS'da kontent shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                FadeSlideIn(child: ProfileHeader(key: _headerKey)),
                const SizedBox(height: 18),
                item(
                  1,
                  MenuGroup(
                    line: true,
                    children: [
                      link(AppIcons.ordersNav, l.profileMenuOrders, Routes.orders),
                      link(AppIcons.star, l.profileMenuReviews, Routes.reviews),
                      link(AppIcons.document, l.profileMenuDocumentRequests, Routes.documentRequests),
                      // Advokat so'ragan hujjatlar (2026-11-21): yuborish kerak bo'lganlar soni bilan.
                      // Imkoniyat ishlamasa yoki sahifa yo'li hali yo'q bo'lsa — qator yo'q.
                      if (docRequestsClientEntryVisible(ref, context))
                        link(
                          AppIcons.upload,
                          l.docRequestsMenu,
                          Routes.requestedDocs,
                          trailing: const DocRequestsCountPill(),
                        ),
                      link(AppIcons.bolt, l.profileMenuUrgentRequests, Routes.urgentRequests),
                      // Qo'ng'iroqda yozilgan uchrashuvlar (2026-11-21) — faqat shu telefonda.
                      link(AppIcons.waveform, l.recordingsMenu, Routes.recordings),
                      // Skanerlangan hujjatlar (2026-11-21) — faqat shu telefonda.
                      link(AppIcons.scan, l.scannerMenu, Routes.scans),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                item(
                  2,
                  MenuGroup(
                    line: true,
                    children: [
                      link(AppIcons.person, l.profileMenuPersonal, Routes.settingsProfile),
                      // "Xavfsizlik" (ilova qulfi va 2FA): holat izohda.
                      link(
                        secured ? AppIcons.shieldCheck : AppIcons.shieldWarning,
                        l.securityTitle,
                        Routes.settingsSecurity,
                        subtitle: switch ((tfaOn, lockOn)) {
                          (true, true) => l.securityStatusBoth,
                          (true, false) => l.securityStatusTfa,
                          (false, true) => l.securityStatusLock,
                          (false, false) => l.securityStatusOff,
                        },
                      ),
                      link(AppIcons.sms, l.profileMenuOtpChannel, Routes.settingsOtpChannel),
                      link(AppIcons.devices, l.profileMenuSessions, Routes.settingsSessions),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                item(
                  3,
                  MenuGroup(
                    line: true,
                    children: [
                      link(
                        AppIcons.language,
                        l.profileMenuLanguage,
                        Routes.settingsLanguage,
                        value: languageName,
                        subtitle: themeName,
                      ),
                      link(AppIcons.notifications, l.profileMenuNotifications, Routes.settingsNotifications),
                      // "Xato va takliflar" (2026-11-23, web `/portal/client/feedback`).
                      link(AppIcons.lightbulb, l.supportFbTitle, Routes.supportFeedback),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                item(4, const LegalDataGroup()),
                const SizedBox(height: 18),
                item(
                  5,
                  MenuGroup(
                    line: true,
                    children: [
                      MenuTile(
                        icon: AppIcons.logout,
                        title: l.profileSignOut,
                        destructive: true,
                        line: true,
                        onTap: _signOut,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                item(6, const AppVersionFooter()),
              ],
            ),
          ),
          // Status bar osti: ko'k bosh surilib ketgach — sahifa rangidagi qatlam.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top,
            child: ValueListenableBuilder<bool>(
              valueListenable: _pastHeader,
              builder: (context, past, _) => past
                  ? AnnotatedRegion<SystemUiOverlayStyle>(
                      value: theme.brightness == Brightness.dark
                          ? SystemUiOverlayStyle.light
                          : SystemUiOverlayStyle.dark,
                      child: ColoredBox(color: theme.scaffoldBackgroundColor),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

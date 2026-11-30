import 'dart:math' as math;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

/// Yon menyu (sarlavhadagi burger), foydalanuvchi namunasi (2026-11-15):
/// to'liq ko'k panel chapdan suzib chiqadi, orqa fon ko'kka moyil xiralashadi.
///
/// - Tepada markazda: katta avatar (oq halqa), ism (katta harflarda;
///   tasdiqlangan advokat/yuristda muhr), telefon (yashirilgan) va ID. Rol
///   yozilmaydi (foydalanuvchi qarori).
///   O'ng chetda yarim doira "yopish" tugmasi. Fonda logo qalqoni (xira).
/// - Bo'limlar — oq to'ldirilgan belgi va oq matn, oralarida ingichka chiziq.
///   Rolga qarab, faqat shu hisob ocha oladiganlari (router qoidalari).
/// - Advokat/yurist (2026-11-21, v3 "A" — egasi tasdiqlagan prototip
///   `build/previews/seller_v3/side_menu*.png`; 2026-11-23 — ish joyi
///   bo'limlari): mijozdagidek guruh sarlavhalarisiz ro'yxat, oq to'ldirilgan
///   belgilar, to'rt guruh orasida ingichka to'q tasma — Ish (Buyurtmalar
///   yoki "Tasdiqdan o'tish", rol siyosati ochsa Tezkor so'rovlar, Hujjat
///   so'rovlari, Mening ishlarim; Mijozlar, Vazifalar, Kalendar, Uchrashuvlar,
///   Tashkilot), Hujjatlar va vositalar (Fayllar, Hujjat shablonlari,
///   Mijozlardan hujjatlar, Uchrashuv yozuvlari, Skanerlarim, TH AI), Kabinet
///   (Ish vaqti, Guvohnoma yoki Tajriba, Natijalarim),
///   Yordam («Sozlamalar», Yordam, "Xato va takliflar"). Nomlar "…" bilan
///   kesilmaydi, qator ≥ 48 pt. Chiqish — pastki oyna (`ActionSheet`, qizil).
/// - «Sozlamalar» (2026-11-24, egasi: "burger menu ichida hammasi bor, lekin
///   «Sozlamalar» degan qismi — o'sha qismini ham qil") — ikkala rolda,
///   "Yordam"dan oldin, oq to'ldirilgan tishli g'ildirak; `/settings` sahifasi:
///   shaxsiy ma'lumotlar, xavfsizlik, kodlar, sessiyalar, til va mavzu,
///   xabarnomalar, huquqiy hujjatlar. Mijoz menyusidagi alohida "Shaxsiy
///   ma'lumotlar", "Til va mavzu", "Xabarnoma sozlamalari" va "Huquqiy
///   hujjatlar" qatorlari shu sahifaga o'tdi (bir bo'lim ikki joyda
///   takrorlanmaydi). Mijoz qatorlari ham "…" siz (o'raladi).
/// - Pastda ixcham "Chiqish" tugmasi, ostida kichik versiya yozuvi.
/// - Route sifatida ochiladi: iOS'dagi native (Liquid Glass) pastki menyu
///   uning ostida qoladi.
Future<void> showSideMenu(BuildContext context, {bool verified = false}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.menuScrim(Theme.of(context).colorScheme),
    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => _SideMenu(verified: verified),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return SlideTransition(
        position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(curved),
        child: child,
      );
    },
  );
}

class _Item {
  const _Item(this.icon, this.title, this.route, {this.page, this.group = _Group.work, this.image});

  final IconData icon;
  final String title;
  final String route;

  /// Belgi rasm bo'lsa (oq rangga bo'yaladigan glif — masalan, «Sozlamalar»ning
  /// tishli g'ildiragi: Phosphor'ning to'ldirilgan varianti ilovada yo'q).
  final String? image;

  /// Rol siyosatidagi sahifa (`PageIds`): yashirin bo'lsa — bo'lim yo'q.
  final String? page;

  /// Advokat menyusidagi guruh (sarlavhasiz): guruhlar orasida — ajratgich
  /// tasma ([_GroupGap]), guruh ichida — ingichka chiziq.
  final int group;
}

/// Advokat/yurist menyusidagi guruhlar (2026-11-23).
abstract final class _Group {
  /// Ish: buyurtmalar, ishlar, mijozlar, vazifalar, kalendar, uchrashuvlar.
  static const work = 0;

  /// Hujjatlar va vositalar: fayllar, shablonlar, skanerlar, yozuvlar, TH AI.
  static const tools = 1;

  /// Kabinet: ish vaqti, guvohnoma/tajriba, natijalar.
  static const cabinet = 2;

  /// Yordam: yordam va "Xato va takliflar".
  static const help = 3;
}

class _SideMenu extends ConsumerWidget {
  const _SideMenu({required this.verified});

  /// Tasdiqlangan advokat/yurist: ism yonida muhr.
  final bool verified;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final session = ref.watch(sessionProvider);
    final user = session.user;
    final width = math.min(MediaQuery.sizeOf(context).width * 0.8, 340.0);
    final seller = user?.isSeller ?? false;
    // Faqat shu hisob ocha oladigan bo'limlar (rol siyosati, cheklangan rejim).
    bool allowed(_Item i) =>
        appRedirect(session: session, consentRequired: false, path: Uri.parse(i.route).path) == null &&
        (i.page == null || !session.policy.hides(i.page!));
    final all = seller
        ? _sellerItems(l, session, docRequests: _docRequestsOpen(ref))
        : [for (final (_, group) in _groups(l)) ...group];
    final items = [
      for (final i in all)
        if (allowed(i)) i,
    ];
    final line = on.withValues(alpha: 0.14);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: AppColors.menuGradient(cs),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              clipBehavior: Clip.hardEdge,
              child: Stack(
                children: [
                  // Bezak: logo qalqoni, oq va juda xira — tepada chapda, chetdan chiqib turadi.
                  PositionedDirectional(
                    top: -36,
                    start: -96,
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/images/logo/mark_dark.png',
                        width: 300,
                        color: on.withValues(alpha: 0.07),
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),
                  ),
                  SafeArea(
                    right: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(user: user, verified: verified, seller: seller),
                        Divider(height: 1, thickness: 1, color: line),
                        Expanded(
                          child: _MenuList(
                            line: line,
                            itemCount: items.length,
                            // Advokat menyusi (2026-11-27, B8): guruh ichida chiziq yo'q, faqat guruhlar orasida —
                            // bo'sh joy va ingichka chiziq (har qatorda chiziq bo'lsa guruhlar ko'rinmasdi).
                            separatorBuilder: (_, i) => seller
                                ? (items[i].group != items[i + 1].group
                                      ? _GroupGap(line: line)
                                      : const SizedBox.shrink())
                                : Divider(height: 1, thickness: 1, color: line),
                            itemBuilder: (context, i) => seller
                                ? _SellerRow(item: items[i], onTap: () => _open(context, items[i].route))
                                : _Row(item: items[i], onTap: () => _open(context, items[i].route)),
                          ),
                        ),
                        // "Chiqish" (ixcham), ostida kichik versiya yozuvi (foydalanuvchi talabi).
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: _SignOutButton(onTap: () => _signOut(context, ref, seller: seller)),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                          child: Text(
                            l.commonAppVersion(Env.appVersion),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: on.withValues(alpha: 0.72)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Menyu yopiladi, keyin bo'lim ochiladi: pastki menyu bo'limi (masalan,
  /// "Buyurtmalar") — o'sha tabga o'tib (`go`), qolganlari — ustiga (`push`).
  void _open(BuildContext context, String route) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    if (Routes.isTabRoot(route)) {
      router.go(route);
    } else {
      router.push(route);
    }
  }

  /// Chiqishni tasdiqlash: advokat/yuristda pastki oyna (qizil, ilova uslubi);
  /// mijozda — avvalgidek (mijoz menyusi o'zgarmagan).
  Future<void> _signOut(BuildContext context, WidgetRef ref, {required bool seller}) async {
    final l = AppLocalizations.of(context);
    final ok = seller
        ? await showActionSheet<bool>(
                context,
                builder: (sheet) => ActionSheet(
                  icon: AppIcons.logout,
                  title: l.profileSignOutTitle,
                  lead: l.profileSignOutText,
                  danger: true,
                  confirmLabel: l.profileSignOut,
                  onConfirm: () => Navigator.of(sheet).pop(true),
                  cancelLabel: l.commonBack,
                  onCancel: () => Navigator.of(sheet).pop(false),
                ),
              ) ??
              false
        : await confirmDialog(context, title: l.profileSignOutTitle, confirmLabel: l.profileSignOut, danger: true);
    if (!ok || !context.mounted) return;
    final session = ref.read(sessionProvider.notifier);
    Navigator.of(context).pop();
    await session.signOut();
  }

  /// "Mijozlardan hujjatlar" ko'rinadimi: imkoniyat yoqilgan (widget
  /// testlarida — o'chiq) va backend "ishlamayapti" demagan (ro'yxat o'qilgan
  /// bo'lsa; menyu ochilishi uni o'zi so'ramaydi). Tasdiqlanmagan hisobga
  /// router yopadi (`allowed`).
  static bool _docRequestsOpen(WidgetRef ref) {
    if (!ref.watch(docRequestsEnabledProvider)) return false;
    if (!ref.watch(outgoingDocRequestsProvider.exists)) return true;
    return !(ref.watch(outgoingDocRequestsProvider).value?.unavailable ?? false);
  }

  /// Advokat/yurist menyusi (2026-11-21 prototip `side_menu*.png`; 2026-11-23 —
  /// ish joyi bo'limlari qo'shildi): sarlavhasiz ro'yxat, mijoz menyusidagidek
  /// oq to'ldirilgan belgilar, to'rt guruh ([_Group]; orasida tasma):
  ///
  /// 1. Ish — tasdiqlanmagan hisobda "Tasdiqdan o'tish"; rol siyosati ochsa
  ///    Tezkor so'rovlar, Hujjat so'rovlari, Mening ishlarim; Mijozlar,
  ///    Vazifalar, Kalendar, Uchrashuvlar, Tashkilot (egasi).
  /// 2. Hujjatlar va vositalar — Fayllar, Hujjat shablonlari (yurist),
  ///    Mijozlardan hujjatlar ([docRequests]), Uchrashuv yozuvlari va
  ///    Skanerlarim (tasdiqlanmagan hisobda ham).
  /// 3. Kabinet — Ish vaqti, Guvohnoma (advokat) yoki Tajriba (yurist),
  ///    Natijalarim.
  ///
  /// Pastki menyudagilar (Buyurtmalar, TH AI, Xizmatlarim — 2026-11-23) menyuda yo'q.
  /// 4. Yordam — «Sozlamalar» (2026-11-24), Yordam, "Xato va takliflar"
  ///    (tasdiqlanmagan hisobda ham).
  ///
  /// Qisqa bo'lsin: Shaxsiy ma'lumotlar, Til va mavzu, Xabarnoma sozlamalari —
  /// «Sozlamalar» sahifasida (va Profil tabida), Yutuqlar — Profil tabida
  /// (menyuda alohida qator yo'q). Ko'rinishi `allowed`
  /// da: router qoidalari ([appRedirect] — cheklangan rejim, rol siyosati,
  /// "Uchrashuvlar" ruxsati, yuristga Tashkilot, advokatga Shablonlar yopiq —
  /// umuman chizilmaydi, siyosat yuklanayotganda kutadi).
  static List<_Item> _sellerItems(AppLocalizations l, SessionState s, {required bool docRequests}) {
    final advocate = s.user?.appRole == AppRole.advocate;
    return [
      // Pastki menyudagilar (Buyurtmalar, TH AI, Xizmatlarim) menyuda takrorlanmaydi (2026-11-23, egasi: "bitta
      // bo'limni 2-3 xil qilib yubormang"); tasdiqlanmagan hisobda Buyurtmalar o'rnida — "Tasdiqdan o'tish".
      if (s.sellerLimited) _Item(AppIcons.sealCheckFill, l.sellerKitMenuVerify, Routes.onboarding),
      _Item(AppIcons.lightningFill, l.sellerKitMenuUrgent, Routes.sellerUrgentList, page: PageIds.urgentJobs),
      _Item(
        AppIcons.documentFill,
        l.sellerKitMenuDocuments,
        Routes.sellerDocumentsList,
        page: PageIds.lawyerDocumentRequests,
      ),
      _Item(AppIcons.gavelFill, l.sellerWorkMyCases, Routes.cases, page: PageIds.lawyerWorks),
      _Item(AppIcons.groupFill, l.sellerClientsTitle, Routes.sellerClients),
      _Item(AppIcons.tasksFill, l.tasksTitle, Routes.sellerTasks),
      _Item(AppIcons.calendarFill, l.calendarTitle, Routes.sellerCalendar),
      _Item(AppIcons.videoFill, l.meetingsTitle, Routes.meetings),
      _Item(AppIcons.organizationFill, l.organizationTitle, Routes.organizations, page: PageIds.organization),
      _Item(AppIcons.folderFill, l.workspaceTitle, Routes.sellerFiles, group: _Group.tools),
      _Item(AppIcons.copyFill, l.lawyerTemplatesTitle, Routes.sellerTemplates, group: _Group.tools),
      if (docRequests)
        _Item(AppIcons.documentAddFill, l.docRequestsSellerMenu, Routes.sellerDocRequests, group: _Group.tools),
      _Item(AppIcons.waveformFill, l.recordingsMenu, Routes.recordings, group: _Group.tools),
      // Skanerlangan hujjatlar (2026-11-21) — faqat shu telefonda, tasdiqlanmagan hisobda ham.
      _Item(AppIcons.scanFill, l.scannerMenu, Routes.scans, group: _Group.tools),
      _Item(AppIcons.clockFill, l.sellerCabinetQuickSchedule, Routes.availability, group: _Group.cabinet),
      if (advocate)
        _Item(AppIcons.certificateFill, l.sellerCabinetQuickLicense, Routes.license, group: _Group.cabinet)
      else
        _Item(AppIcons.workActive, l.sellerCabinetQuickExperience, Routes.experience, group: _Group.cabinet),
      // «Natijalarim» (2026-11-25, egasi: "alohida page och, burger menyuga qo'sh").
      if (!s.sellerLimited)
        _Item(AppIcons.chartBarFill, l.sellerStatsTitle, Routes.sellerResults, group: _Group.cabinet),
      _settingsItem(l, group: _Group.help),
      _Item(AppIcons.supportFill, l.commonSupport, Routes.support, group: _Group.help),
      _Item(AppIcons.lightbulbFill, l.supportFbTitle, Routes.supportFeedback, group: _Group.help),
    ];
  }

  /// «Sozlamalar» (2026-11-24): oq to'ldirilgan tishli g'ildirak (glif), `/settings`.
  static _Item _settingsItem(AppLocalizations l, {int group = _Group.work}) => _Item(
    AppIcons.settings,
    l.settingsHubTitle,
    Routes.settings,
    group: group,
    image: AppGlyphs.of(AppIcons.settings),
  );

  static List<(String, List<_Item>)> _groups(AppLocalizations l) {
    final help = (
      l.commonMenuHelpGroup,
      [
        _Item(AppIcons.supportFill, l.commonSupport, Routes.support),
        // "Xato va takliflar" (2026-11-23) — yordamdan keyin.
        _Item(AppIcons.lightbulbFill, l.supportFbTitle, Routes.supportFeedback),
      ],
    );
    // 2026-11-24: shaxsiy ma'lumotlar, til va mavzu, xabarnomalar va huquqiy hujjatlar — «Sozlamalar» sahifasida
    // (menyuda bitta qator, takror yo'q); u "Yordam"dan oldin.
    return [
      (
        l.commonMenuServicesGroup,
        [
          _Item(AppIcons.lightningFill, l.urgentTitle, Routes.urgent),
          // Pastki menyudagi "Buyurtmalar" bilan bir xil belgi; bosilsa — o'sha tab.
          _Item(AppIcons.ordersNavActive, l.profileMenuOrders, Routes.orders),
          _Item(AppIcons.documentAddFill, l.commonMenuDocuments, Routes.documents),
          _Item(AppIcons.folderFill, l.profileMenuDocumentRequests, Routes.documentRequests),
          // Uchrashuv yozuvlari (2026-11-21) — qo'ng'iroqda yozilganlari, shu telefonda.
          _Item(AppIcons.waveformFill, l.recordingsMenu, Routes.recordings),
          // Skanerlangan hujjatlar (2026-11-21) — faqat shu telefonda.
          _Item(AppIcons.scanFill, l.scannerMenu, Routes.scans),
        ],
      ),
      (l.commonMenuAccountGroup, [_settingsItem(l)]),
      help,
    ];
  }
}

/// Menyu tepasi (panel o'rtasida): avatar (oq halqa, bosh harflar), ism
/// katta harflarda (tasdiqlangan advokat/yuristda muhr), telefon
/// (yashirilgan) va ID. Rol yozilmaydi. O'ng chetda yarim doira "yopish".
/// Advokat/yuristda (2026-11-21, prototip `side_menu*.png`) bosh harflar
/// ish kartalaridagi avatar kabi ([PersonAvatar]) va ism "…" bilan
/// kesilmaydi; mijozniki o'zgarmagan.
class _Header extends StatelessWidget {
  const _Header({required this.user, required this.verified, required this.seller});

  final AppUser? user;
  final bool verified;
  final bool seller;

  static String _initials(String name) {
    final b = StringBuffer();
    for (final w in name.split(' ')) {
      if (w.isEmpty) continue;
      b.write(String.fromCharCode(w.runes.first));
      if (b.length >= 2) break;
    }
    return b.isEmpty ? 'TH' : b.toString().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = cs.onPrimary;
    final name = (user?.name ?? '').trim();
    final phone = (user?.phone ?? '').trim();
    final id = (user?.lexgoId ?? '').trim();
    final soft = theme.textTheme.bodyMedium?.copyWith(color: on.withValues(alpha: 0.86));
    // Blok panelning to'liq kengligida — avatar va matnlar aynan o'rtada.
    return Stack(
      clipBehavior: Clip.none,
      alignment: AlignmentDirectional.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 92,
                height: 92,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on,
                  boxShadow: [
                    BoxShadow(color: cs.shadow.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6)),
                  ],
                ),
                child: seller && name.isNotEmpty
                    ? PersonAvatar(name: name, size: 86)
                    : Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: AppColors.avatarGradient(cs),
                          ),
                        ),
                        child: Text(
                          _initials(name),
                          style: theme.textTheme.headlineSmall?.copyWith(color: on, fontWeight: FontWeight.w700),
                        ),
                      ),
              ),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  // Advokatda ism oddiy yozuvda (2026-11-27, B8); mijozda — namunadagidek katta harflarda.
                  text: seller ? name : name.toUpperCase(),
                  children: [
                    if (verified)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Icon(AppIcons.verifiedFill, size: 18, color: on),
                        ),
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
                maxLines: seller ? null : 2,
                overflow: seller ? null : TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: on,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(maskUzPhone(phone), textAlign: TextAlign.center, style: soft),
              ],
              // Rol ("Mijoz", "Advokat") ko'rsatilmaydi — foydalanuvchi qarori (2026-11-15).
              if (id.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(l.commonUserId(id), textAlign: TextAlign.center, style: soft),
              ],
            ],
          ),
        ),
        // Yopish: panel chetidagi yarim doira (namunadagidek).
        PositionedDirectional(
          top: 44,
          end: -22,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            style: IconButton.styleFrom(
              backgroundColor: on.withValues(alpha: 0.16),
              foregroundColor: on,
              fixedSize: const Size.square(56),
            ),
            icon: Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Icon(AppIcons.chevronLeft, color: on, size: 24),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bo'lim qatori: oq to'ldirilgan belgi va oq matn.
class _Row extends StatelessWidget {
  const _Row({required this.item, required this.onTap});

  final _Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return InkWell(
      onTap: onTap,
      splashColor: on.withValues(alpha: 0.12),
      highlightColor: on.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        child: Row(
          children: [
            _RowIcon(item: item, color: on),
            const SizedBox(width: 18),
            // Nom "…" bilan kesilmaydi (2026-11-24 qoidasi): o'raladi, eng uzun so'z sig'magudek bo'lsa — kichrayadi.
            Expanded(
              child: FitText(
                item.title,
                style: theme.textTheme.titleMedium!.copyWith(color: on, fontWeight: FontWeight.w500),
                minScale: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Advokat menyusidagi bo'lim: mijoz qatoridagidek oq to'ldirilgan belgi va
/// oq nom ([_Row] ko'rinishi), lekin nom "…" bilan kesilmaydi — o'raladi,
/// katta matnda eng uzun so'z sig'adi (shrift biroz kichrayadi); bosiladigan
/// joy ≥ 48 pt.
class _SellerRow extends StatelessWidget {
  const _SellerRow({required this.item, required this.onTap});

  final _Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        splashColor: on.withValues(alpha: 0.12),
        highlightColor: on.withValues(alpha: 0.08),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
            child: Row(
              children: [
                _RowIcon(item: item, color: on),
                const SizedBox(width: 18),
                Expanded(
                  child: FitText(
                    item.title,
                    style: theme.textTheme.titleMedium!.copyWith(color: on, fontWeight: FontWeight.w500),
                    minScale: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Qator belgisi: oq to'ldirilgan Phosphor belgisi yoki (rasm berilgan bo'lsa)
/// oqqa bo'yalgan glif — Phosphor belgisining ko'rinadigan o'lchamida (24 pt
/// joy ichida 21 pt).
class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.item, required this.color});

  final _Item item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final image = item.image;
    if (image == null) return Icon(item.icon, color: color, size: 24);
    return SizedBox.square(
      dimension: 24,
      child: Center(
        child: Image.asset(
          image,
          width: 21,
          height: 21,
          color: color,
          colorBlendMode: BlendMode.srcIn,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

/// Advokat menyusidagi guruhlar orasidagi ajratgich (2026-11-23): sarlavhasiz
/// guruhlash — kengroq bo'sh joy (14 pt) va o'rtasida o'sha ingichka chiziq
/// (to'q tasma ko'k fonda chizilish xatosidek ko'rinardi); ekran o'quvchiga
/// ko'rinmaydi.
class _GroupGap extends StatelessWidget {
  const _GroupGap({required this.line});

  final Color line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Divider(height: 1, thickness: 1, color: line),
  );
}

/// Menyu bandlari ro'yxati: pastda yana bandlar bo'lsa (ro'yxat "Chiqish"
/// paneli ostiga kirsa) — chegarada ingichka chiziq va yumshoq so'nish,
/// oxiriga yetganda — yo'qoladi.
class _MenuList extends StatefulWidget {
  const _MenuList({
    required this.line,
    required this.itemCount,
    required this.separatorBuilder,
    required this.itemBuilder,
  });

  final Color line;
  final int itemCount;
  final IndexedWidgetBuilder separatorBuilder;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_MenuList> createState() => _MenuListState();
}

class _MenuListState extends State<_MenuList> {
  final _scroll = ScrollController();

  /// Pastda ko'rinmayotgan bandlar bor.
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted || !_scroll.hasClients) return;
    final more = _scroll.position.extentAfter > 0.5;
    if (more != _more) setState(() => _more = more);
  }

  @override
  Widget build(BuildContext context) {
    final fade = Theme.of(context).colorScheme.shadow.withValues(alpha: 0.12);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _check());
        return false;
      },
      child: Stack(
        children: [
          ListView.separated(
            controller: _scroll,
            padding: EdgeInsets.zero,
            itemCount: widget.itemCount,
            separatorBuilder: widget.separatorBuilder,
            itemBuilder: widget.itemBuilder,
          ),
          if (_more)
            PositionedDirectional(
              key: const ValueKey('side-menu-more-below'),
              start: 0,
              end: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 18,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [fade.withValues(alpha: 0), fade],
                        ),
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: widget.line),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Chiqish": och shaffof yumaloq tugma, belgi va matn — ixcham.
class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = theme.colorScheme.onPrimary;
    final radius = BorderRadius.circular(14);
    return Material(
      color: on.withValues(alpha: 0.18),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: on.withValues(alpha: 0.12),
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(AppIcons.logout, color: on, size: 21),
              const SizedBox(width: 12),
              Text(
                AppLocalizations.of(context).profileSignOut,
                style: theme.textTheme.titleSmall?.copyWith(color: on, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

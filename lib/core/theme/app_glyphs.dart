import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Belgilarning rasm variantlari (foydalanuvchi talabi, 2026-11-16): ChatGPT'da
/// "Xizmatlar" belgilari uslubida yasalgan bir rangli PNG'lar — tekis ko'k
/// shakl, ichki detallari shaffof, fonsiz. Ilova ularni kerakli rangga bo'yaydi
/// (`BlendMode.srcIn`).
///
/// [IconTile] (ro'yxat, menyu, karta belgilari) avval shu yerdan qidiradi;
/// topilmasa Phosphor belgisini chizadi. Yangi belgi yasalsa — rasm
/// `assets/images/glyphs/` ga, moslik [_pairs] ga.
///
/// Manba: `design/glyphs/` (ChatGPT 4 × 4 to'plamlari).
abstract final class AppGlyphs {
  static String _g(String name) => 'assets/images/glyphs/$name.png';
  static String _s(String name) => 'assets/images/services/$name.png';
  static String _st(String name) => 'assets/images/statuses/$name.png';

  /// [icon] ning rasm varianti (yo'q bo'lsa null).
  static String? of(IconData icon) => _byKey['${icon.fontFamily}:${icon.codePoint}'];

  /// Hamma rasm yo'llari (testlar uchun: har biri mavjud va foni shaffof).
  static Set<String> get paths => _byKey.values.toSet();

  static final Map<String, String> _byKey = {
    for (final (icon, path) in _pairs) '${icon.fontFamily}:${icon.codePoint}': path,
  };

  static final List<(IconData, String)> _pairs = [
    // "Xizmatlar" va status belgilari (oldin yasalganlar).
    (AppIcons.carCrash, _s('traffic')),
    (AppIcons.findLawyer, _s('specialists')),
    (AppIcons.lawyersNav, _s('specialists')),
    (AppIcons.checklist, _s('orders')),
    (AppIcons.folder, _s('my_documents')),
    (AppIcons.editNote, _s('documents')),
    (AppIcons.documentAdd, _s('documents')),
    (AppIcons.documentDone, _st('done')),
    (AppIcons.family, _s('family')),
    // 1-to'plam: mutaxassis profili.
    (AppIcons.store, _g('store')),
    (AppIcons.document, _g('document')),
    (AppIcons.file, _g('document')),
    (AppIcons.fileDoc, _g('document')),
    (AppIcons.shieldCheck, _g('shield_check')),
    (AppIcons.shield, _g('shield_check')),
    (AppIcons.star, _g('star')),
    (AppIcons.starFill, _g('star')),
    (AppIcons.trophy, _g('trophy')),
    // Portfel (ish, tajriba) — faqat [AppIcons.experience] orqali: [AppIcons.work]
    // va [AppIcons.roleLawyer] bitta kod nuqtasida (0xe0ee), jadvalda oxirgisi —
    // advokat rasmi — ustun turadi (2026-11-20 tekshiruvi: tajriba kartasida
    // portfel o'rnida advokat chiqardi).
    (AppIcons.experience, _g('briefcase')),
    (AppIcons.gavel, _g('gavel')),
    (AppIcons.trendingUp, _g('trending_up')),
    (AppIcons.success, _g('done_badge')),
    // 2026-11-23: vazifalar (planshet va belgilar) va hujjat skaneri (burchak
    // qavslari ichida varaq) — "Xizmatlar" uslubida, kod bilan chizilgan
    // (`assets/images/glyphs/{checklist,scanner}.png`).
    (AppIcons.tasks, _g('checklist')),
    (AppIcons.scan, _g('scanner')),
    (AppIcons.completed, _g('done_badge')),
    (AppIcons.sealCheckFill, _g('done_badge')),
    (AppIcons.chat, _g('chat')),
    (AppIcons.chatText, _g('chat')),
    (AppIcons.person, _g('person')),
    (AppIcons.filePdf, _g('document')),
    // 2-to'plam.
    (AppIcons.ai, _g('ai')),
    (AppIcons.aiFill, _g('ai')),
    (AppIcons.attach, _g('attach')),
    (AppIcons.authenticator, _g('authenticator')),
    (AppIcons.bank, _g('bank')),
    (AppIcons.bolt, _g('bolt')),
    (AppIcons.calendar, _g('calendar')),
    (AppIcons.calendarCheck, _g('calendar')),
    (AppIcons.campaign, _g('campaign')),
    (AppIcons.certificate, _g('certificate')),
    (AppIcons.channelSms, _g('sms')),
    (AppIcons.sms, _g('sms')),
    (AppIcons.computer, _g('computer')),
    (AppIcons.copy, _g('copy')),
    (AppIcons.dashboard, _g('dashboard')),
    (AppIcons.delete, _g('delete')),
    // 3-to'plam.
    (AppIcons.devices, _g('devices')),
    (AppIcons.download, _g('download')),
    (AppIcons.envelope, _g('envelope')),
    (AppIcons.warning, _g('warning')),
    (AppIcons.error, _g('warning')),
    (AppIcons.gallery, _g('gallery')),
    (AppIcons.group, _g('group')),
    (AppIcons.handshake, _g('handshake')),
    (AppIcons.helpCenter, _g('help')),
    (AppIcons.history, _g('history')),
    (AppIcons.home, _g('home')),
    (AppIcons.hourglass, _g('hourglass')),
    (AppIcons.inbox, _g('inbox')),
    (AppIcons.info, _g('info')),
    (AppIcons.language, _g('language')),
    (AppIcons.layers, _g('layers')),
    // 4-to'plam.
    (AppIcons.lightbulb, _g('lightbulb')),
    (AppIcons.lock, _g('lock')),
    (AppIcons.logout, _g('logout')),
    (AppIcons.medal, _g('medal')),
    (AppIcons.notifications, _g('notifications')),
    (AppIcons.offline, _g('offline')),
    (AppIcons.organization, _g('organization')),
    (AppIcons.pauseCircle, _g('pause')),
    (AppIcons.personAdd, _g('person_add')),
    (AppIcons.smartphone, _g('smartphone')),
    (AppIcons.phoneField, _g('smartphone')),
    (AppIcons.policy, _g('policy')),
    (AppIcons.reply, _g('reply')),
    // 5-to'plam.
    (AppIcons.rocket, _g('rocket')),
    (AppIcons.roleLawyer, _g('lawyer')),
    (AppIcons.scales, _g('scales')),
    (AppIcons.schedule, _g('clock')),
    (AppIcons.send, _g('send')),
    (AppIcons.telegram, _g('send')),
    (AppIcons.settings, _g('settings')),
    (AppIcons.shieldWarning, _g('shield_warning')),
    (AppIcons.signature, _g('signature')),
    (AppIcons.sos, _g('sos')),
    (AppIcons.support, _g('support')),
    (AppIcons.sync, _g('sync')),
    (AppIcons.tablet, _g('tablet')),
    (AppIcons.thumbUp, _g('thumb_up')),
    (AppIcons.timer, _g('timer')),
    (AppIcons.upload, _g('upload')),
    (AppIcons.visibility, _g('visibility')),
    // 6-to'plam.
    (AppIcons.video, _g('video')),
    (AppIcons.duoTag, _g('tag')),
    // Rollar (tayyorlaridan).
    (AppIcons.roleClient, _g('person')),
    (AppIcons.roleAdvocate, _g('gavel')),
    // Duotone variantlari (fonsiz belgilarga o'tkazilgan joylar).
    (AppIcons.duoSealCheck, _g('done_badge')),
    // Advokat/yurist bo'limlari (2026-11-20): kabinet va menyulardagi duotone
    // belgilar ham "Xizmatlar" uslubidagi glif bo'lsin (aralash uslub yo'q).
    // Nom va glif hamma joyda bitta: ish vaqti — soat, guvohnoma — sertifikat,
    // yutuqlar — kubok, tajriba — portfel, profil — odam.
    (AppIcons.duoCalendar, _g('calendar')),
    (AppIcons.duoClock, _g('clock')),
    (AppIcons.duoCertificate, _g('certificate')),
    (AppIcons.duoTrophy, _g('trophy')),
    (AppIcons.duoBriefcase, _g('briefcase')),
    (AppIcons.duoUser, _g('person')),
    (AppIcons.duoHandshake, _g('handshake')),
    (AppIcons.duoFolder, _s('my_documents')),
    (AppIcons.duoBolt, _g('bolt')),
    (AppIcons.duoDocument, _g('document')),
  ];
}

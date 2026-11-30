/// Ilova yo'llari. Ekranlar bir-birini shu konstantalar orqali ochadi:
/// `context.push(Routes.lawyer(id))`. Bo'limlar `app_router.dart` ni import
/// QILMAYDI.
abstract final class Routes {
  // ── Umumiy ──────────────────────────────────────────────────────────
  static const splash = '/splash';

  /// Kirmagan foydalanuvchining birinchi sahifasi (2026-11-18): "Hisob
  /// yaratish" va "Kirish". Kirish, ro'yxatdan o'tish, 2FA va parolni tiklash
  /// uning ichida (`/auth/...`) — orqaga qaytilsa shu sahifa.
  static const welcome = '/auth';

  static const login = '/auth/login';

  /// Ro'yxatdan o'tish: forma va kod — bitta sahifada, qadamma-qadam (holat
  /// `auth` controllerida, URL'da emas).
  static const register = '/auth/register';
  static const twoFactor = '/auth/2fa';

  /// Parolni tiklash: telefon, kod va yangi parol — bitta sahifada.
  static const forgot = '/auth/forgot';

  /// Eski (tokensiz) ro'yxatdan o'tish javobi: ariza ko'rib chiqilmoqda.
  static const pending = '/pending';

  /// Xodim roli: veb-saytdan foydalaning.
  static const useWeb = '/use-web';

  /// Kirgandan keyin majburiy rozilik oynasi.
  static const consents = '/consents';
  static const legalPrefix = '/legal';
  static String legal(String slug) => '/legal/${Uri.encodeComponent(slug)}';

  /// Hujjat ko'ruvchisi (2026-11-20, "Varaq + O'qish"): asl ko'rinishdagi A4
  /// varaqlar va "O'qish" rejimi — alohida to'liq sahifa (ildiz navigatorida,
  /// pastki menyusiz). Faqat `openDocViewer(context, DocViewerArgs)` orqali
  /// (`extra` bilan) ochiladi; `extra` siz — o'zini yopadi. Hamma holatda
  /// ochiq (kirmagan, rozilik kutilmoqda, xodim, tasdiqlanmagan advokat —
  /// ro'yxatdan o'tishdagi hujjat havolalari ham); tashqi havolalar
  /// (Live Activity, vidjet, tezkor menyu) uni ocha olmaydi.
  static const docViewer = '/doc-view';

  /// Mehmon AI (ro'yxatdan o'tmagan, 2 ta savolgacha).
  static const guestAi = '/guest/ai';

  /// Qo'ng'iroq ekrani sahifasining nomi. GoRouter yo'li EMAS (2026-11-21):
  /// `openCall(ref, session)` (`core/calls/active_call.dart`) ekranni ildiz
  /// navigatorida oddiy sahifa qilib ochadi (`RouteSettings.name` — shu) —
  /// `extra` dagi `CallSession` router yangilanganda yo'qolib, qo'ng'iroq
  /// uzilardi. Yo'naltirish istisnolari (`redirect.dart`, `under(call)`)
  /// qoladi — ular kiruvchi qo'ng'iroq sahifasini ([incomingCall]) ham qamraydi.
  static const call = '/call';

  /// Kiruvchi qo'ng'iroq: `context.push(Routes.incomingCall, extra: <payload Map>)`.
  static const incomingCall = '/call/incoming';

  /// Uchrashuvga taklif bo'yicha qo'shilish (2026-11-23, w2-meetings): hamma
  /// kirgan rol — xona a'zosi bo'lmasa ham (`meeting_invite` bildirishnomasi).
  /// Sahifa join-token olib, o'zini yopadi va qo'ng'iroqni ochadi. Rozilik va
  /// tasdiqlanmagan hisob uni to'smaydi (qo'ng'iroq istisnosi kabi).
  static const meetingJoinPath = '/calls/join';

  /// [meetingJoinPath] — xona va qo'ng'iroq bilan.
  static String meetingJoin(String roomId, String callId) =>
      '$meetingJoinPath?room=${Uri.encodeQueryComponent(roomId)}&call=${Uri.encodeQueryComponent(callId)}';

  // ── Ikkala rol uchun umumiy ekranlar ────────────────────────────────
  static const notifications = '/notifications';

  /// "Uchrashuv yozuvlari" (8-band, 2026-11-21): qo'ng'iroqda yozilgan
  /// yozuvlar — faqat shu telefonda. Hamma rol uchun (tasdiqlanmagan advokat
  /// ham), ildiz navigatorida, pastki menyusiz: profil, yon menyu va qo'ng'iroq
  /// tugagandagi "Ochish".
  static const recordings = '/recordings';

  /// "Skanerlarim" (2026-11-21): skanerlangan hujjatlar (PDF) — faqat shu
  /// telefonda. Hamma rol (tasdiqlanmagan advokat ham), ildiz navigatorida,
  /// pastki menyusiz: profil, yon menyu va saqlangandagi xabar ("Skanerlarim").
  static const scans = '/scans';

  /// Skanerdan keyin ko'rib chiqish (tartib, burish, o'chirish, nom, "PDF
  /// saqlash"). Faqat skaner ochadi (`ScanLauncher`) — varaqlar `scanJobProvider`
  /// orqali keladi (`extra` emas); varaqsiz ochilsa — bo'sh holat.
  static const scanReview = '/scans/review';

  /// [scanReview]; [fromList] — "Skanerlarim"dan ochildi (saqlangach o'sha
  /// sahifaga qaytiladi).
  static String scanReviewFor({bool fromList = false}) => fromList ? '$scanReview?from=list' : scanReview;

  /// Yordam (qo'llab-quvvatlash) murojaatlari — hamma rol uchun
  /// (sarlavhadagi naushnik belgisi).
  static const support = '/support';

  /// Yangi murojaat (operator bilan yangi suhbat).
  static const supportNew = '/support/new';

  /// "Xato va takliflar" (2026-11-23, w3-account) — hamma rol (tasdiqlanmagan
  /// advokat ham, web kabi): [supportNew] yo'lining `?kind=feedback` holati —
  /// router alohida formani (`SupportFeedbackScreen`) ochadi.
  static const supportFeedback = '$supportNew?kind=feedback';

  /// Bitta murojaat (operator bilan yozishma).
  static String supportTicket(String id) => '/support/${Uri.encodeComponent(id)}';

  /// «Sozlamalar» (2026-11-24): yon menyudagi qatordan — hisob, xavfsizlik,
  /// ilova va huquqiy sozlamalar bir sahifada. Hamma kirgan rol (tasdiqlanmagan
  /// advokat ham), ildiz navigatorida, pastki menyusiz. Ichki sahifalar
  /// (`/settings/...`) — alohida yo'llar, ustiga ochiladi.
  static const settings = '/settings';
  static const settingsProfile = '/settings/profile';
  static const settingsLanguage = '/settings/language';
  static const settingsSecurity = '/settings/security';

  /// Ilova qulfi PIN-kodi (to'liq ekran, ko'k panel): `mode` — `create`
  /// (yoqish), `change`, `off` (o'chirish), `verify` (qo'shimcha ruxsat).
  /// Natija — `true` (bajarildi) yoki `null` (bekor qilindi).
  static const settingsAppLockPin = '/settings/security/pin';
  static String appLockPin(String mode) => '$settingsAppLockPin?mode=$mode';
  static const settingsSessions = '/settings/sessions';
  static const settingsOtpChannel = '/settings/otp-channel';
  static const settingsNotifications = '/settings/notifications';
  static const settingsLegal = '/settings/legal';

  // ── Mijoz (pastki menyu: home, lawyers, ai, orders, profile) ────────
  static const clientHome = '/c/home';
  static const lawyers = '/c/lawyers';

  /// Filtrlangan advokatlar ro'yxati (bosh sahifadan): faqat bo'sh bo'lmagan parametrlar.
  /// [view]: `areas` — kartalar (filtrsiz), `all` — barcha mutaxassislar ro'yxati.
  /// [category]: kategoriya kaliti (slug'dan, xeshsiz — `mehnat_va_ish_haqi`) —
  /// shu kategoriyaning xizmatlari; topilmasa [area] (yo'nalish so'zlari) ishlaydi.
  static String lawyersFiltered({
    String q = '',
    String area = '',
    String category = '',
    String region = '',
    String type = '',
    String view = '',
  }) {
    final params = {
      if (q.trim().isNotEmpty) 'q': q.trim(),
      if (category.isNotEmpty) 'category': category,
      if (area.isNotEmpty) 'area': area,
      if (region.isNotEmpty) 'region': region,
      if (type.isNotEmpty) 'type': type,
      if (view.isNotEmpty) 'view': view,
    };
    return params.isEmpty ? lawyers : Uri(path: lawyers, queryParameters: params).toString();
  }

  static String lawyer(String id) => '/c/lawyers/${Uri.encodeComponent(id)}';

  /// Mutaxassisning xizmati sahifasi: muddat, hujjatlar va mutaxassis bahosi
  /// (faqat ma'lumot).
  static String lawyerService(String lawyerId, String serviceId) =>
      '/c/lawyers/${Uri.encodeComponent(lawyerId)}/services/${Uri.encodeComponent(serviceId)}';

  /// Xizmat sahifasi, mutaxassis tanlanmagan (Xizmatlar tabidagi kategoriya
  /// xizmati): ma'lumot va shu xizmatni ko'rsatadigan mutaxassislar.
  /// (`services` nomi band — advokatning o'z xizmatlari.)
  static String serviceDetail(String serviceId) => '/c/lawyers/service/${Uri.encodeComponent(serviceId)}';

  /// Mijozning chatlari — pastki menyuda emas (2026-11-18, foydalanuvchi
  /// qarori): sarlavhadagi "Xabarlar" tugmasidan `push` bilan ochiladi. Yo'llar
  /// avvalgidek — havolalar, bildirishnomalar va Live Activity ishlayveradi.
  static const clientChats = '/c/chats';
  static String clientChat(String roomId) => '/c/chats/${Uri.encodeComponent(roomId)}';
  static const ai = '/c/ai';

  /// AI yordamchiga savol bilan kirish: AiHomeScreen `q` ni o'qib, avtomatik yuboradi.
  /// `t` — bir martalik belgi: bir xil savolni qayta yuborish ham yangi yo'l bo'ladi.
  static String aiAsk(String q) => '$ai?q=${Uri.encodeQueryComponent(q)}&t=${DateTime.now().millisecondsSinceEpoch}';
  static String aiChat(String chatId) => '/c/ai/${Uri.encodeComponent(chatId)}';
  static const clientProfile = '/c/profile';

  static const urgent = '/c/urgent';

  /// Shoshilinch yuridik yordam (SOS) — mijoz uchun ma'lumot va ishonch telefoni.
  static const sos = '/c/sos';
  static String urgentNew(String serviceKind) => '/c/urgent/new?kind=${Uri.encodeQueryComponent(serviceKind)}';
  static const urgentRequests = '/c/urgent/requests';
  static String urgentRequest(String id) => '/c/urgent/requests/${Uri.encodeComponent(id)}';

  static const documents = '/c/documents';
  static String documentTemplate(String id) => '/c/documents/${Uri.encodeComponent(id)}';
  static const documentRequests = '/c/document-requests';
  static String documentRequest(String id) => '/c/document-requests/${Uri.encodeComponent(id)}';

  /// "So'ralgan hujjatlar" (2026-11-21, 2-band): advokat mijozdan so'ragan
  /// hujjatlar — menyu ustida, ildiz navigatorida (profil qatori, bosh sahifa
  /// kartasi, bildirishnoma).
  static const requestedDocs = '/c/requested-documents';

  /// [requestedDocs] — `?focus=<id>` bilan o'sha so'rovga suriladi (bo'sh id — ro'yxatning o'zi).
  static String requestedDoc(String id) =>
      id.trim().isEmpty ? requestedDocs : '$requestedDocs?focus=${Uri.encodeQueryComponent(id.trim())}';

  /// Buyurtmalar — pastki menyudagi bo'lim (2026-11-18, "Xabarlar" o'rnida):
  /// `go` bilan ochiladi ([isTabRoot]). Bitta buyurtma ([order]) — ustiga `push`.
  static const orders = '/c/orders';
  static String order(String id) => '/c/orders/${Uri.encodeComponent(id)}';

  /// Buyurtma sahifasi baholash bo'limiga surilgan holda (ro'yxatdagi "Baholash").
  static String orderRate(String id) => '${order(id)}?focus=rate';

  static const reviews = '/c/profile/reviews';

  // ── Advokat / yurist (pastki menyu, 2026-11-21 — v3 "A": Bosh sahifa,
  // Buyurtmalar, Xizmatlarim, Profil; "Xabarlar" — sarlavhadagi tugmada) ──
  static const cabinet = '/s/cabinet';

  /// "Buyurtmalar" tabi (ildiz): bitta qator kapsula filtr — Yangi · Faol ·
  /// Yakunlangan ([sectionNew], [sectionActive], [sectionDone]).
  static const sellerRequests = '/s/requests';

  /// "Buyurtmalar" tabining filtri (`?section=`, [sellerRequestsAt]).
  /// Yangi — javob kutayotgan biriktirishlar va takliflar.
  static const sectionNew = 'new';

  /// Faol — ishdagi buyurtmalar.
  static const sectionActive = 'active';

  /// Yakunlangan.
  static const sectionDone = 'done';

  /// Eski qiymatlar — havolalar (bildirishnoma, vidjet, Siri, eski kabinet)
  /// ishlashda davom etadi: [sectionOffers] — "Yangi", [sectionOrders] —
  /// "Faol" (filtrni tab o'zi tanlaydi); [sectionUrgent] va
  /// [sectionDocuments] — alohida sahifalar ([sellerUrgentList],
  /// [sellerDocumentsList]; router yo'naltiradi — `sellerSectionRedirect`).
  static const sectionOffers = 'offers';
  static const sectionOrders = 'orders';
  static const sectionUrgent = 'urgent';
  static const sectionDocuments = 'documents';

  /// "Buyurtmalar" tabi aniq filtrida (bildirishnoma, bosh sahifadagi
  /// "Barchasi"): tab avval boshqa filtrda qolgan bo'lsa ham shu filtr
  /// ochiladi. Tab ildizi — `go` bilan ([isTabRoot]).
  static String sellerRequestsAt(String section) => '$sellerRequests?section=${Uri.encodeQueryComponent(section)}';

  /// Yangi buyurtma takliflari (`GET /orders`, qabul/rad etish). page_id: opportunities.
  static String sellerOffer(String id) => '/s/requests/offers/${Uri.encodeComponent(id)}';

  /// Marketplace buyurtmasi (sotuvchi ko'rinishi).
  static String sellerOrder(String id) => '/s/requests/orders/${Uri.encodeComponent(id)}';

  /// "Tezkor so'rovlar" ro'yxati — alohida sahifa (2026-11-21: Buyurtmalar
  /// tabidan chiqdi; bosh sahifa to'ri va yon menyudan `push`, eski
  /// `?section=urgent` havolasidan `go`). Menyu ustida, orqaga — ochilgan
  /// joyga (`go` bilan — Buyurtmalar tabiga). page_id: urgent_jobs.
  static const sellerUrgentList = '/s/requests/urgent';

  /// Biriktirilgan Tezkor advokat so'rovi. page_id: urgent_jobs.
  static String sellerUrgent(String id) => '$sellerUrgentList/${Uri.encodeComponent(id)}';

  /// "Hujjat so'rovlari" ro'yxati — alohida sahifa ([sellerUrgentList] kabi).
  /// page_id: lawyer_document_requests.
  static const sellerDocumentsList = '/s/requests/documents';

  /// Hujjat so'rovi (advokat ishi). page_id: lawyer_document_requests.
  static String sellerDocument(String id) => '$sellerDocumentsList/${Uri.encodeComponent(id)}';

  /// "Mijozlardan hujjatlar" (2026-11-21, 2-band): advokat/yurist mijozlardan
  /// so'ragan hujjatlar — menyu ustida, ildiz navigatorida (yon menyu,
  /// buyurtma sahifasidagi "Hammasini ko'rish", bildirishnoma). Tasdiqlanmagan
  /// hisobga yopiq (bosh sahifaga).
  static const sellerDocRequests = '/s/doc-requests';

  /// [sellerDocRequests] — `?client=<id>` (bitta mijozniki) va `?focus=<id>`
  /// (o'sha so'rov); faqat bo'sh bo'lmagan parametrlar qo'shiladi.
  static String sellerDocRequestsFor({String client = '', String focus = ''}) {
    final q = <String, String>{
      if (client.trim().isNotEmpty) 'client': client.trim(),
      if (focus.trim().isNotEmpty) 'focus': focus.trim(),
    };
    return q.isEmpty ? sellerDocRequests : Uri(path: sellerDocRequests, queryParameters: q).toString();
  }

  /// Advokatning chatlari — pastki menyuda emas (2026-11-21, mijozdagi
  /// [clientChats] kabi): sarlavhadagi "Xabarlar" tugmasidan `push` bilan,
  /// menyu ustida ochiladi. Yo'llar o'zgarmagan — bildirishnoma, Live
  /// Activity, tezkor menyu va [chatFor] havolalari ishlayveradi.
  static const sellerChats = '/s/chats';
  static String sellerChat(String roomId) => '/s/chats/${Uri.encodeComponent(roomId)}';

  /// TH AI — advokat va yurist yordamchisi: 2026-11-23 dan pastki menyuning
  /// "AI" tabi (egasi), bosh sahifadagi AI maydoni ham shu tabni ochadi.
  /// Tasdiqlanmagan hisobga yopiq (`sellerLimitedAllows` da yo'q — bosh
  /// sahifaga). Tashqi havolalar (Siri, vidjet, Live Activity, bildirishnoma,
  /// `core/launch`) uni ochmaydi — savol faqat ilova ichidan keladi.
  static const sellerAi = '/s/ai';

  /// TH AI biror ish, buyurtma, chat yoki hujjat bilan (`lawyerAiAboutRoute`,
  /// `?page=&entity=&id=&room=&title=&c_*=`): o'sha sahifa USTIDA, ildiz
  /// navigatorida (`push`) — "orqaga" o'sha sahifaga qaytadi. Tab ([sellerAi])
  /// emas: tabga `go` sahifalar zanjirini yo'qotardi va tab suhbati bitta
  /// (bosh sahifa) kontekstida qoladi. Qoidalari [sellerAi] niki bilan bir xil.
  static const sellerAiAbout = '/s/assistant';

  /// TH AI'ga savol bilan (bosh sahifadagi maydon): sahifa `q` ni bir marta
  /// yuboradi; `t` — bir martalik belgi (qayta qurilish, orqaga qaytish yoki
  /// router yangilanishida savol takror ketmaydi).
  static String sellerAiAsk(String q) =>
      '$sellerAi?q=${Uri.encodeQueryComponent(q)}&t=${DateTime.now().millisecondsSinceEpoch}';

  /// "Natijalarim" sahifasi (2026-11-21) — bosh sahifadagi Mijozlar,
  /// Buyurtmalar va Reyting kartalaridan `push`, menyu ustida; faqat o'qish.
  /// `?tab=clients|orders|rating` — ochiladigan bo'lim ([sellerResultsAt]).
  /// Tasdiqlanmagan hisobga yopiq (bosh sahifaga).
  static const sellerResults = '/s/results';
  static String sellerResultsAt(String tab) => '$sellerResults?tab=${Uri.encodeQueryComponent(tab)}';

  // ── Ish joyi (2026-11-23, web bilan tenglik): mijozlar, kalendar, vazifalar,
  // fayllar, shablonlar, uchrashuvlar, tashkilot. Hammasi menyu ustida (ildiz
  // navigatorida), "orqaga" — ochilgan joyga. Tasdiqlanmagan hisobga yopiq
  // (`sellerLimitedAllows` da yo'q — bosh sahifaga; web `PENDING_ALLOWED`),
  // mijozga — yopiq (`/s/*`). Ichki sahifalar (formalar, kalkulyator, papkalar,
  // vazifa va mijoz tafsilotlari bundan mustasno) sahifalarning o'zidan
  // `MaterialPageRoute` bilan ochiladi. ──

  /// "Mijozlar" — mijozlar bazasi: ro'yxat, qo'lda qo'shish, ziddiyat tekshiruvi.
  static const sellerClients = '/s/clients';

  /// Mijoz kartasi (`GET /lawyers/me/clients/{id}`).
  static String sellerClient(String id) => '$sellerClients/${Uri.encodeComponent(id)}';

  /// "Kalendar": sud majlislari, muddatlar, kalkulyator.
  static const sellerCalendar = '/s/calendar';

  /// [sellerCalendar]: `?day=YYYY-MM-DD` — tanlanadigan kun, `?case=<id>` —
  /// yangi voqea shu ishga bog'lanadi (filtr emas), `?new=1` — sahifa ochilgach
  /// "Yangi voqea" formasi. Faqat bo'sh bo'lmagan parametrlar qo'shiladi.
  static String sellerCalendarAt({String day = '', String caseId = '', bool create = false}) {
    final q = <String, String>{
      if (day.trim().isNotEmpty) 'day': day.trim(),
      if (caseId.trim().isNotEmpty) 'case': caseId.trim(),
      if (create) 'new': '1',
    };
    return q.isEmpty ? sellerCalendar : Uri(path: sellerCalendar, queryParameters: q).toString();
  }

  /// "Vazifalar".
  static const sellerTasks = '/s/tasks';

  /// [sellerTasks]: `?client=<id>` — faqat shu mijoz vazifalari (MD 2026-11-26 §1); `?case=<id>` — faqat shu ish vazifalari (yangisi shu ishga
  /// bog'lanadi), `?new=1` — forma, `?focus=` — filtr (`today|todo|doing|review|done`)
  /// yoki vazifa id si (tafsiloti ochiladi).
  static String sellerTasksAt({String caseId = '', bool create = false, String focus = '', String clientId = ''}) {
    final q = <String, String>{
      if (caseId.trim().isNotEmpty) 'case': caseId.trim(),
      if (clientId.trim().isNotEmpty) 'client': clientId.trim(),
      if (create) 'new': '1',
      if (focus.trim().isNotEmpty) 'focus': focus.trim(),
    };
    return q.isEmpty ? sellerTasks : Uri(path: sellerTasks, queryParameters: q).toString();
  }

  /// Yangi vazifa formasi (sahifasiz — kalendardan): `?due=YYYY-MM-DD`, `?case=<id>`. Saqlangach
  /// vazifa bilan yopiladi (`context.push<Object?>` natijasi).
  static const sellerTaskNew = '/s/tasks/new';

  static String sellerTaskNewAt({String due = '', String caseId = ''}) {
    final q = <String, String>{
      if (due.trim().isNotEmpty) 'due': due.trim(),
      if (caseId.trim().isNotEmpty) 'case': caseId.trim(),
    };
    return q.isEmpty ? sellerTaskNew : Uri(path: sellerTaskNew, queryParameters: q).toString();
  }

  /// "Fayllar" — ish fayllari (1 GB).
  static const sellerFiles = '/s/files';

  /// [sellerFiles]: `?folder=<id>` — papka, `?case=<id>` — faqat shu ishning fayllari.
  static String sellerFilesAt({String folderId = '', String caseId = ''}) {
    final q = <String, String>{
      if (folderId.trim().isNotEmpty) 'folder': folderId.trim(),
      if (caseId.trim().isNotEmpty) 'case': caseId.trim(),
    };
    return q.isEmpty ? sellerFiles : Uri(path: sellerFiles, queryParameters: q).toString();
  }

  /// "Hujjat shablonlari" — faqat yurist (advokatga — bosh sahifa).
  static const sellerTemplates = '/s/templates';

  /// "Uchrashuvlar" (Faol · Rejalashtirilgan · O'tgan, "Yangi uchrashuv",
  /// qo'ng'iroqlar tarixi) — `meetingsOpenFor` ochiq bo'lsa
  /// (`core/session/call_permissions.dart`), aks holda bosh sahifa.
  static const meetings = '/s/meetings';

  /// "Qo'ng'iroqlar" (2026-11-23, egasi: bosh sahifada "Uchrashuvlar" o'rniga) — qo'ng'iroqlar tarixi
  /// (`GET /calls/invited`; `meetings.manage` shart emas — tashqi advokatga ham ochiq).
  static const sellerCalls = '/s/calls';

  /// "Tashkilot" (advokat tashkiloti egasi): tashkilotlar ro'yxati va yaratish.
  /// Rol siyosati `organization` ni yopsa (oddiy advokat) va yuristga — bosh sahifa.
  static const organizations = '/s/organization';

  /// Bitta tashkilot (egasining sahifasi: a'zolar, ish yuklamasi).
  static String organization(String id) => '$organizations/${Uri.encodeComponent(id)}';

  static const sellerProfile = '/s/profile';
  static const sellerProfileEdit = '/s/profile/edit';

  /// "Mijozlar sizni qanday ko'radi" (2026-11-21) — ommaviy profil ko'rinishi,
  /// menyu ustida.
  static const sellerPublicProfile = '/s/profile/public';

  /// Ishlar. page_id: lawyer_works.
  static const cases = '/s/cases';
  static String caseDetail(String id) => '/s/cases/${Uri.encodeComponent(id)}';

  /// "Xizmatlarim" — pastki menyu bo'limi (2026-11-21; avval alohida sahifa
  /// edi): `go` bilan ochiladi ([isTabRoot]), `push` qilinmaydi.
  static const services = '/s/services';
  static const availability = '/s/availability';
  static const onboarding = '/s/onboarding';
  static const license = '/s/license';
  static const achievements = '/s/achievements';
  static const experience = '/s/experience';

  /// Chat xonasini ochib, darhol qo'ng'iroqqa qo'shilish (`meeting_invite`).
  static String chatJoin({required bool seller, required String roomId, required String callId}) =>
      '${chatFor(seller: seller, roomId: roomId)}?join=${Uri.encodeQueryComponent(callId)}';

  /// Chat xonasi joriy rolga mos yo'lda.
  static String chatFor({required bool seller, required String roomId}) =>
      seller ? sellerChat(roomId) : clientChat(roomId);

  /// Pastki menyu bo'limlarining ildiz sahifalari (mijoz, keyin advokat) —
  /// menyudagi tartibda.
  static const clientTabs = [clientHome, lawyers, ai, orders, clientProfile];

  /// Advokat/yurist pastki menyusi (2026-11-23, egasi): Bosh sahifa, Buyurtmalar, TH AI, Xizmatlarim, Profil
  /// ("Vazifalarim" — bosh sahifadagi "Bo'limlar"da va yon menyuda).
  static const sellerTabs = [cabinet, sellerRequests, sellerAi, services, sellerProfile];

  /// [location] pastki menyu bo'limining ildizimi (so'rov qismi hisobga
  /// olinmaydi). Bunday yo'l `go` bilan ochiladi: `push` uni joriy bo'lim
  /// ichiga qo'yadi (menyuda boshqa bo'lim belgilangan bo'lib qoladi), boshqa
  /// sahifa ustidan esa router'ni buzadi (takroriy sahifa kaliti).
  static bool isTabRoot(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    return clientTabs.contains(path) || sellerTabs.contains(path);
  }
}

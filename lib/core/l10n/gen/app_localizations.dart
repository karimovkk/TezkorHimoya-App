import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('uz'),
    Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
  ];

  /// No description provided for @aiTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sun\'iy intellekt'**
  String get aiTitle;

  /// No description provided for @aiNewChat.
  ///
  /// In uz, this message translates to:
  /// **'Yangi chat'**
  String get aiNewChat;

  /// No description provided for @aiChatsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Chatlar'**
  String get aiChatsTitle;

  /// No description provided for @aiNoChats.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha chatlar yo\'q'**
  String get aiNoChats;

  /// No description provided for @aiNoChatsHint.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy savolingizni yozing. TH AI qonun moddalariga tayanib javob beradi.'**
  String get aiNoChatsHint;

  /// No description provided for @aiGroupToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get aiGroupToday;

  /// No description provided for @aiGroupYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get aiGroupYesterday;

  /// No description provided for @aiGroupWeek.
  ///
  /// In uz, this message translates to:
  /// **'Shu hafta'**
  String get aiGroupWeek;

  /// No description provided for @aiGroupOlder.
  ///
  /// In uz, this message translates to:
  /// **'Oldinroq'**
  String get aiGroupOlder;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qanday yordam bera olaman?'**
  String get aiEmptyTitle;

  /// No description provided for @aiEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Vaziyatingiz, hujjat yoki ish haqida so\'rang. TH AI qonun moddalariga tayanib javob beradi.'**
  String get aiEmptyText;

  /// No description provided for @aiHi.
  ///
  /// In uz, this message translates to:
  /// **'Salom, {name}'**
  String aiHi(String name);

  /// No description provided for @aiCapCites.
  ///
  /// In uz, this message translates to:
  /// **'Qonunga havolalar bilan'**
  String get aiCapCites;

  /// No description provided for @aiCapPrivate.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy ma\'lumotlar yashiriladi'**
  String get aiCapPrivate;

  /// No description provided for @aiCapAlways.
  ///
  /// In uz, this message translates to:
  /// **'24/7 javob beradi'**
  String get aiCapAlways;

  /// No description provided for @aiSuggestion1.
  ///
  /// In uz, this message translates to:
  /// **'Meni so\'roqqa chaqirishdi. Qanday huquqlarim bor?'**
  String get aiSuggestion1;

  /// No description provided for @aiSuggestion2.
  ///
  /// In uz, this message translates to:
  /// **'Ijara shartnomasini qanday tuzaman?'**
  String get aiSuggestion2;

  /// No description provided for @aiSuggestion3.
  ///
  /// In uz, this message translates to:
  /// **'3 oydan beri ish haqim to\'lanmayapti.'**
  String get aiSuggestion3;

  /// No description provided for @aiSuggestion4.
  ///
  /// In uz, this message translates to:
  /// **'MChJ ochib, savdo belgimni himoya qilmoqchiman.'**
  String get aiSuggestion4;

  /// No description provided for @aiInputHint.
  ///
  /// In uz, this message translates to:
  /// **'TH AI\'ga xabar yozing…'**
  String get aiInputHint;

  /// No description provided for @aiSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get aiSend;

  /// No description provided for @aiDisclaimer.
  ///
  /// In uz, this message translates to:
  /// **'TH AI xato qilishi mumkin. Yakuniy huquqiy qaror advokatda qoladi.'**
  String get aiDisclaimer;

  /// No description provided for @aiPrivacyNote.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy ma\'lumotlar (telefon, email, JShShIR, pasport) yuborishdan oldin yashiriladi.'**
  String get aiPrivacyNote;

  /// No description provided for @aiGuestDailyLimit.
  ///
  /// In uz, this message translates to:
  /// **'Mehmon savollari tugadi. Davom etish uchun ro\'yxatdan o\'ting yoki kiring.'**
  String get aiGuestDailyLimit;

  /// No description provided for @aiGuestTotalLimit.
  ///
  /// In uz, this message translates to:
  /// **'Mehmon uchun savollar tugadi. Davom etish uchun ro\'yxatdan o\'ting.'**
  String get aiGuestTotalLimit;

  /// No description provided for @aiLimitReached.
  ///
  /// In uz, this message translates to:
  /// **'Mehmon savollari tugadi. Davom etish uchun telefon raqamingizni tasdiqlang.'**
  String get aiLimitReached;

  /// No description provided for @aiGuestGateTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mehmon savollari tugadi'**
  String get aiGuestGateTitle;

  /// No description provided for @aiGuestGateText.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'ting va savol berishda davom eting.'**
  String get aiGuestGateText;

  /// No description provided for @aiGuestRegister.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tish'**
  String get aiGuestRegister;

  /// No description provided for @aiGuestLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get aiGuestLogin;

  /// No description provided for @aiGuestRemaining.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tmasdan qolgan savollar: {count}'**
  String aiGuestRemaining(int count);

  /// No description provided for @aiSources.
  ///
  /// In uz, this message translates to:
  /// **'Manbalar'**
  String get aiSources;

  /// No description provided for @aiCheckedDocs.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilgan hujjatlar'**
  String get aiCheckedDocs;

  /// No description provided for @aiMoreSources.
  ///
  /// In uz, this message translates to:
  /// **'Yana {count} ta manba'**
  String aiMoreSources(int count);

  /// No description provided for @aiShowMore.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq ko\'rsatish'**
  String get aiShowMore;

  /// No description provided for @aiShowLess.
  ///
  /// In uz, this message translates to:
  /// **'Qisqartirish'**
  String get aiShowLess;

  /// No description provided for @aiOpenSource.
  ///
  /// In uz, this message translates to:
  /// **'Moddani ochish'**
  String get aiOpenSource;

  /// No description provided for @aiCreateDocRequest.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi yaratish'**
  String get aiCreateDocRequest;

  /// No description provided for @aiThinkingSub.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekiston qonunchiligi asosida'**
  String get aiThinkingSub;

  /// No description provided for @aiElapsed.
  ///
  /// In uz, this message translates to:
  /// **'O\'tgan vaqt'**
  String get aiElapsed;

  /// No description provided for @aiSlow.
  ///
  /// In uz, this message translates to:
  /// **'Javob tayyorlanmoqda. Murakkab savolga javob bir daqiqadan ko\'proq vaqt olishi mumkin.'**
  String get aiSlow;

  /// No description provided for @aiStepThinking.
  ///
  /// In uz, this message translates to:
  /// **'Savol tahlil qilinmoqda'**
  String get aiStepThinking;

  /// No description provided for @aiStepSearching.
  ///
  /// In uz, this message translates to:
  /// **'Qonunchilik bazasidan qidirilmoqda'**
  String get aiStepSearching;

  /// No description provided for @aiStepReading.
  ///
  /// In uz, this message translates to:
  /// **'Qonun hujjatlari o\'rganilmoqda'**
  String get aiStepReading;

  /// No description provided for @aiStepSelecting.
  ///
  /// In uz, this message translates to:
  /// **'Tegishli moddalar tanlanmoqda'**
  String get aiStepSelecting;

  /// No description provided for @aiStepWriting.
  ///
  /// In uz, this message translates to:
  /// **'Javob yozilmoqda'**
  String get aiStepWriting;

  /// No description provided for @aiStepVerifying.
  ///
  /// In uz, this message translates to:
  /// **'Javob manbalar bilan tekshirilmoqda'**
  String get aiStepVerifying;

  /// No description provided for @aiLabelBadge.
  ///
  /// In uz, this message translates to:
  /// **'Sun\'iy intellekt yaratgan'**
  String get aiLabelBadge;

  /// No description provided for @aiLabelText.
  ///
  /// In uz, this message translates to:
  /// **'Bu yuridik maslahat emas. Advokat yoki yurist bilan tekshiring.'**
  String get aiLabelText;

  /// No description provided for @aiNotSent.
  ///
  /// In uz, this message translates to:
  /// **'Savolga javob olinmadi.'**
  String get aiNotSent;

  /// No description provided for @aiHeroTitle.
  ///
  /// In uz, this message translates to:
  /// **'TH AI'**
  String get aiHeroTitle;

  /// No description provided for @aiHeroLead.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy savolingizga qonun moddalariga havolalar bilan bir zumda javob oling.'**
  String get aiHeroLead;

  /// No description provided for @aiSuggestionsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tez-tez so\'raladigan savollar'**
  String get aiSuggestionsTitle;

  /// No description provided for @aiHistoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi suhbatlar'**
  String get aiHistoryTitle;

  /// No description provided for @aiTyping.
  ///
  /// In uz, this message translates to:
  /// **'Javob yozilmoqda…'**
  String get aiTyping;

  /// No description provided for @aiScrollDown.
  ///
  /// In uz, this message translates to:
  /// **'Pastga'**
  String get aiScrollDown;

  /// Bir qatorli yo'riqnoma variantlari — uzunidan qisqasiga, har biri alohida qatorda. Maydonga bir qatorda to'liq sig'adigan eng uzuni ko'rsatiladi (web: lxClient.aiHero.ph).
  ///
  /// In uz, this message translates to:
  /// **'Vaziyatingizni oddiy so\'zlar bilan yozing — Tezkor Himoya tushunadi va yechimga yo\'naltiradi\nVaziyatingizni oddiy so\'zlar bilan yozing — Tezkor Himoya tushunadi\nVaziyatingizni oddiy so\'zlar bilan yozing\nVaziyatni oddiy so\'zlar bilan yozing\nVaziyatingizni yozing…\nVaziyatni yozing…'**
  String get aiAskHints;

  /// No description provided for @aiWorkAskAi.
  ///
  /// In uz, this message translates to:
  /// **'TH AI\'dan so\'rash'**
  String get aiWorkAskAi;

  /// No description provided for @aiWorkQueueAi.
  ///
  /// In uz, this message translates to:
  /// **'TH AI: navbatni ko\'rib chiqish'**
  String get aiWorkQueueAi;

  /// No description provided for @aiWorkAiMade.
  ///
  /// In uz, this message translates to:
  /// **'AI tayyorlagan'**
  String get aiWorkAiMade;

  /// No description provided for @aiWorkShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get aiWorkShare;

  /// No description provided for @aiWorkCaseTools.
  ///
  /// In uz, this message translates to:
  /// **'AI vositalari'**
  String get aiWorkCaseTools;

  /// No description provided for @aiWorkCaseToolsSummary.
  ///
  /// In uz, this message translates to:
  /// **'Xulosa, xronologiya, savollar va boshqalar'**
  String get aiWorkCaseToolsSummary;

  /// No description provided for @aiWorkCaseToolsLead.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu ishning materiallari asosida; shaxsiy ma\'lumotlar tashqi AI\'ga yuborilishidan oldin niqoblanadi.'**
  String get aiWorkCaseToolsLead;

  /// No description provided for @aiWorkCaseToolSummary.
  ///
  /// In uz, this message translates to:
  /// **'Ish xulosasi'**
  String get aiWorkCaseToolSummary;

  /// No description provided for @aiWorkCaseToolChronology.
  ///
  /// In uz, this message translates to:
  /// **'Xronologiya'**
  String get aiWorkCaseToolChronology;

  /// No description provided for @aiWorkCaseToolMissingDocs.
  ///
  /// In uz, this message translates to:
  /// **'Yetishmayotgan hujjatlar'**
  String get aiWorkCaseToolMissingDocs;

  /// No description provided for @aiWorkCaseToolQuestions.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga savollar'**
  String get aiWorkCaseToolQuestions;

  /// No description provided for @aiWorkCaseToolCompare.
  ///
  /// In uz, this message translates to:
  /// **'Versiyalarni solishtirish'**
  String get aiWorkCaseToolCompare;

  /// No description provided for @aiWorkCaseToolRunning.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda…'**
  String get aiWorkCaseToolRunning;

  /// No description provided for @aiWorkCaseToolApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan · {date}'**
  String aiWorkCaseToolApproved(String date);

  /// No description provided for @aiWorkCaseToolDraft.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlanmagan natija'**
  String get aiWorkCaseToolDraft;

  /// No description provided for @aiWorkCaseEditHint.
  ///
  /// In uz, this message translates to:
  /// **'Matnni tahrirlab, tasdiqlang. Tasdiqlangan variant telefoningizda saqlanadi.'**
  String get aiWorkCaseEditHint;

  /// No description provided for @aiWorkCaseApprove.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get aiWorkCaseApprove;

  /// No description provided for @aiWorkCaseSaved.
  ///
  /// In uz, this message translates to:
  /// **'Natija tasdiqlandi va saqlandi'**
  String get aiWorkCaseSaved;

  /// No description provided for @aiWorkCaseSaveError.
  ///
  /// In uz, this message translates to:
  /// **'Natijani saqlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get aiWorkCaseSaveError;

  /// No description provided for @aiWorkCaseRegenerate.
  ///
  /// In uz, this message translates to:
  /// **'Yangidan tayyorlash'**
  String get aiWorkCaseRegenerate;

  /// No description provided for @aiWorkCaseError.
  ///
  /// In uz, this message translates to:
  /// **'AI natijasini olib bo\'lmadi.'**
  String get aiWorkCaseError;

  /// No description provided for @aiWorkCaseErrDenied.
  ///
  /// In uz, this message translates to:
  /// **'Bu ish uchun AI vositalari ruxsat etilmagan.'**
  String get aiWorkCaseErrDenied;

  /// No description provided for @aiWorkCaseErrRate.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlar juda ko\'p. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get aiWorkCaseErrRate;

  /// No description provided for @aiWorkCaseEmptyResult.
  ///
  /// In uz, this message translates to:
  /// **'AI bo\'sh natija qaytardi. Birozdan so\'ng qayta tayyorlang.'**
  String get aiWorkCaseEmptyResult;

  /// Buyurtmalar qidiruvi yo'riqnomasi — uzunidan qisqasiga, har biri alohida qatorda (HintFit).
  ///
  /// In uz, this message translates to:
  /// **'Xizmat, ISH raqami yoki mijoz\nXizmat yoki mijoz\nQidirish'**
  String get aiWorkSearchOrders;

  /// Tezkor so'rovlar qidiruvi yo'riqnomasi (HintFit variantlari).
  ///
  /// In uz, this message translates to:
  /// **'Mijoz, ISH raqami, ehtiyoj yoki xizmat\nMijoz, ISH yoki xizmat\nQidirish'**
  String get aiWorkSearchUrgent;

  /// Hujjat so'rovlari qidiruvi yo'riqnomasi (HintFit variantlari).
  ///
  /// In uz, this message translates to:
  /// **'Mijoz, hujjat yoki xizmat\nMijoz yoki hujjat\nQidirish'**
  String get aiWorkSearchDocs;

  /// Ishlar qidiruvi yo'riqnomasi (HintFit variantlari).
  ///
  /// In uz, this message translates to:
  /// **'Mijoz, ish turi, raqam yoki keyingi qadam\nMijoz, ish turi yoki raqam\nQidirish'**
  String get aiWorkSearchCases;

  /// No description provided for @aiWorkSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get aiWorkSearchClear;

  /// No description provided for @aiWorkFilters.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlar'**
  String get aiWorkFilters;

  /// No description provided for @aiWorkFiltersCount.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlar: {n}'**
  String aiWorkFiltersCount(int n);

  /// No description provided for @aiWorkFilterReset.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlarni tozalash'**
  String get aiWorkFilterReset;

  /// No description provided for @aiWorkFilterShow.
  ///
  /// In uz, this message translates to:
  /// **'Natijalarni ko\'rsatish'**
  String get aiWorkFilterShow;

  /// No description provided for @aiWorkOwner.
  ///
  /// In uz, this message translates to:
  /// **'Kim olgan'**
  String get aiWorkOwner;

  /// No description provided for @aiWorkOwnerAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get aiWorkOwnerAll;

  /// No description provided for @aiWorkOwnerFree.
  ///
  /// In uz, this message translates to:
  /// **'Olinmagan'**
  String get aiWorkOwnerFree;

  /// No description provided for @aiWorkOwnerMine.
  ///
  /// In uz, this message translates to:
  /// **'Men olgan'**
  String get aiWorkOwnerMine;

  /// No description provided for @aiWorkOwnerOthers.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa advokat olgan'**
  String get aiWorkOwnerOthers;

  /// No description provided for @aiWorkKind.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat turi'**
  String get aiWorkKind;

  /// No description provided for @aiWorkKindAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha turlar'**
  String get aiWorkKindAll;

  /// No description provided for @aiWorkPeriod.
  ///
  /// In uz, this message translates to:
  /// **'Davr'**
  String get aiWorkPeriod;

  /// No description provided for @aiWorkPeriodAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha vaqt'**
  String get aiWorkPeriodAll;

  /// No description provided for @aiWorkPeriodToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get aiWorkPeriodToday;

  /// No description provided for @aiWorkPeriodWeek.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi 7 kun'**
  String get aiWorkPeriodWeek;

  /// No description provided for @aiWorkPeriodMonth.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi 30 kun'**
  String get aiWorkPeriodMonth;

  /// No description provided for @aiWorkSort.
  ///
  /// In uz, this message translates to:
  /// **'Saralash'**
  String get aiWorkSort;

  /// No description provided for @aiWorkSortAttention.
  ///
  /// In uz, this message translates to:
  /// **'Muhimligi bo\'yicha'**
  String get aiWorkSortAttention;

  /// No description provided for @aiWorkSortNew.
  ///
  /// In uz, this message translates to:
  /// **'Avval yangilari'**
  String get aiWorkSortNew;

  /// No description provided for @aiWorkSortOld.
  ///
  /// In uz, this message translates to:
  /// **'Avval eskilari'**
  String get aiWorkSortOld;

  /// No description provided for @aiWorkFlow.
  ///
  /// In uz, this message translates to:
  /// **'Ish turi'**
  String get aiWorkFlow;

  /// No description provided for @aiWorkFlowAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get aiWorkFlowAll;

  /// No description provided for @aiWorkDocType.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat turi'**
  String get aiWorkDocType;

  /// No description provided for @aiWorkDocTypeAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha turlar'**
  String get aiWorkDocTypeAll;

  /// No description provided for @aiWorkCaseStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holat'**
  String get aiWorkCaseStatus;

  /// No description provided for @aiWorkCaseStatusAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha holatlar'**
  String get aiWorkCaseStatusAll;

  /// No description provided for @aiWorkEmptyFiltered.
  ///
  /// In uz, this message translates to:
  /// **'Filtrga mos ish topilmadi'**
  String get aiWorkEmptyFiltered;

  /// No description provided for @aiWorkEmptyFilteredText.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruv yoki filtrlarni o\'zgartiring yoki tozalang.'**
  String get aiWorkEmptyFilteredText;

  /// No description provided for @aiWorkDoneGroup.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlanganlar'**
  String get aiWorkDoneGroup;

  /// No description provided for @aiWorkCancelledGroup.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilinganlar'**
  String get aiWorkCancelledGroup;

  /// No description provided for @aiWorkDocLate.
  ///
  /// In uz, this message translates to:
  /// **'24 soatdan beri kutmoqda'**
  String get aiWorkDocLate;

  /// No description provided for @aiWorkReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ko\'rish: so\'rovni Tezkor Himoya operatori boshqaradi.'**
  String get aiWorkReadOnly;

  /// No description provided for @aiWorkSourceTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muharrir nimadan boshlansin?'**
  String get aiWorkSourceTitle;

  /// No description provided for @aiWorkSourceLead.
  ///
  /// In uz, this message translates to:
  /// **'Tanlaganingiz muharrirda ochiladi. Manbani almashtirsangiz, joriy muharrir sessiyasi yopiladi.'**
  String get aiWorkSourceLead;

  /// No description provided for @aiWorkSourceError.
  ///
  /// In uz, this message translates to:
  /// **'Manbani o\'zgartirib bo\'lmadi. Qayta urining.'**
  String get aiWorkSourceError;

  /// No description provided for @aiWorkSourceClaimFirst.
  ///
  /// In uz, this message translates to:
  /// **'Muharrirni ochishdan oldin ishni umumiy navbatdan olish kerak.'**
  String get aiWorkSourceClaimFirst;

  /// No description provided for @aiWorkSourceDocxOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat .docx fayl manba bo\'la oladi.'**
  String get aiWorkSourceDocxOnly;

  /// No description provided for @aiWorkSourceUploadHint.
  ///
  /// In uz, this message translates to:
  /// **'O\'zingizdagi .docx faylni yuklang'**
  String get aiWorkSourceUploadHint;

  /// No description provided for @aiWorkSourceTemplate.
  ///
  /// In uz, this message translates to:
  /// **'Toza shablon'**
  String get aiWorkSourceTemplate;

  /// No description provided for @aiWorkSourceBlank.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh hujjat'**
  String get aiWorkSourceBlank;

  /// No description provided for @aiWorkSourceAiDraft.
  ///
  /// In uz, this message translates to:
  /// **'AI tayyorlagan loyiha'**
  String get aiWorkSourceAiDraft;

  /// No description provided for @aiWorkSourceAttachment.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz yuborgan fayl'**
  String get aiWorkSourceAttachment;

  /// No description provided for @aiWorkSourceUpload.
  ///
  /// In uz, this message translates to:
  /// **'O\'z faylimni yuklayman'**
  String get aiWorkSourceUpload;

  /// No description provided for @aiWorkSourceCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi manba'**
  String get aiWorkSourceCurrent;

  /// No description provided for @aiWorkSourceChanged.
  ///
  /// In uz, this message translates to:
  /// **'Muharrir manbasi o\'zgartirildi'**
  String get aiWorkSourceChanged;

  /// No description provided for @aiWorkSourceEntry.
  ///
  /// In uz, this message translates to:
  /// **'Muharrir manbasi'**
  String get aiWorkSourceEntry;

  /// No description provided for @aiWorkSourceEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu ish uchun boshqa manba yo\'q. O\'z faylingizni yuklashingiz mumkin.'**
  String get aiWorkSourceEmpty;

  /// No description provided for @authTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get authTitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoyaga kirish'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqamingiz bilan tizimga kiring'**
  String get authLoginSubtitle;

  /// No description provided for @authLoginNote.
  ///
  /// In uz, this message translates to:
  /// **'Telefon va parolingiz faqat xavfsiz kirish uchun ishlatiladi.'**
  String get authLoginNote;

  /// No description provided for @authLoginFailed.
  ///
  /// In uz, this message translates to:
  /// **'Telefon yoki parol noto‘g‘ri.'**
  String get authLoginFailed;

  /// No description provided for @authRetryIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish: {seconds} s'**
  String authRetryIn(int seconds);

  /// No description provided for @authForgotPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parolni unutdingizmi?'**
  String get authForgotPassword;

  /// No description provided for @authNoAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz yo\'qmi?'**
  String get authNoAccount;

  /// No description provided for @authCreateAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisob yaratish'**
  String get authCreateAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz bormi?'**
  String get authHaveAccount;

  /// No description provided for @authGoLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get authGoLogin;

  /// No description provided for @authGuestAi.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tmasdan AI yordamchiga savol bering'**
  String get authGuestAi;

  /// No description provided for @authServerError.
  ///
  /// In uz, this message translates to:
  /// **'Xatolik yuz berdi. Birozdan so\'ng qayta urining.'**
  String get authServerError;

  /// No description provided for @authTwoFaStartError.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash bosqichini boshlab bo\'lmadi. Qaytadan kirib ko\'ring.'**
  String get authTwoFaStartError;

  /// No description provided for @authLoginRequired.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz yaratildi. Xavfsizlik uchun tizimga ikki bosqichli tasdiqlash bilan kiring.'**
  String get authLoginRequired;

  /// No description provided for @authAccountCreated.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz yaratildi. Telefon raqamingiz va parolingiz bilan tizimga kiring.'**
  String get authAccountCreated;

  /// No description provided for @authPhoneExists.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefon raqami allaqachon ro\'yxatdan o\'tgan. Hisobingizga kiring.'**
  String get authPhoneExists;

  /// No description provided for @authTwoFaTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ikki bosqichli tasdiqlash'**
  String get authTwoFaTitle;

  /// No description provided for @authTwoFaSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'{phone} raqamiga yuborilgan kodni kiriting'**
  String authTwoFaSubtitle(String phone);

  /// No description provided for @authTwoFaTotpSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Authenticator ilovangizdagi 6 xonali kodni kiriting'**
  String get authTwoFaTotpSubtitle;

  /// No description provided for @authTwoFaVerify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash va kirish'**
  String get authTwoFaVerify;

  /// No description provided for @authTwoFaTimedOut.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash vaqti tugadi. Qaytadan kiring va ilovadagi yangi kodni kiriting.'**
  String get authTwoFaTimedOut;

  /// No description provided for @authTwoFaSignInAgain.
  ///
  /// In uz, this message translates to:
  /// **'Qaytadan kirish'**
  String get authTwoFaSignInAgain;

  /// No description provided for @authTwoFaMissing.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash bosqichi topilmadi. Qaytadan kiring.'**
  String get authTwoFaMissing;

  /// No description provided for @authOtpIncorrect.
  ///
  /// In uz, this message translates to:
  /// **'Kod noto\'g\'ri. Qayta urinib ko\'ring.'**
  String get authOtpIncorrect;

  /// No description provided for @authOtpExpired.
  ///
  /// In uz, this message translates to:
  /// **'Kod muddati tugadi. Yangisini so\'rang.'**
  String get authOtpExpired;

  /// No description provided for @authOtpExpiresIn.
  ///
  /// In uz, this message translates to:
  /// **'Kod yana {time} amal qiladi'**
  String authOtpExpiresIn(String time);

  /// No description provided for @authOtpBlockedFor.
  ///
  /// In uz, this message translates to:
  /// **'Kodni {time} dan keyin qayta kiritish mumkin.'**
  String authOtpBlockedFor(String time);

  /// No description provided for @authOtpBlockedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kod kiritish vaqtincha bloklandi'**
  String get authOtpBlockedTitle;

  /// No description provided for @authOtpBlockedOver.
  ///
  /// In uz, this message translates to:
  /// **'Blok muddati tugadi'**
  String get authOtpBlockedOver;

  /// No description provided for @authOtpBlockedOverText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod so\'rang. Eski kod endi amal qilmaydi.'**
  String get authOtpBlockedOverText;

  /// No description provided for @authOtpNewCode.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod olish'**
  String get authOtpNewCode;

  /// No description provided for @authOtpResend.
  ///
  /// In uz, this message translates to:
  /// **'Kodni qayta yuborish'**
  String get authOtpResend;

  /// No description provided for @authOtpResendIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish: {time}'**
  String authOtpResendIn(String time);

  /// No description provided for @authOtpResent.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod yuborildi. Oldingi kod endi amal qilmaydi.'**
  String get authOtpResent;

  /// No description provided for @authOtpResendError.
  ///
  /// In uz, this message translates to:
  /// **'Kodni qayta yuborib bo\'lmadi. Birozdan so\'ng urinib ko\'ring.'**
  String get authOtpResendError;

  /// No description provided for @authChannelPickerLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodini qayerdan olasiz?'**
  String get authChannelPickerLabel;

  /// No description provided for @authChannelPickerHint.
  ///
  /// In uz, this message translates to:
  /// **'Keyinchalik profil sozlamalarida o\'zgartirishingiz mumkin.'**
  String get authChannelPickerHint;

  /// No description provided for @authChannelTelegramBot.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya Telegram boti'**
  String get authChannelTelegramBot;

  /// No description provided for @authChannelTelegramBotDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod Tezkor Himoya Verification Codes Telegram botidan keladi.'**
  String get authChannelTelegramBotDesc;

  /// No description provided for @authChannelSms.
  ///
  /// In uz, this message translates to:
  /// **'SMS'**
  String get authChannelSms;

  /// No description provided for @authChannelSmsDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod shu telefon raqamiga SMS bo\'lib keladi.'**
  String get authChannelSmsDesc;

  /// No description provided for @authChannelGateway.
  ///
  /// In uz, this message translates to:
  /// **'Telegram Verification Codes'**
  String get authChannelGateway;

  /// No description provided for @authChannelGatewayDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod Telegramning rasmiy tasdiqlash xizmati orqali keladi.'**
  String get authChannelGatewayDesc;

  /// No description provided for @authSentToTelegramBot.
  ///
  /// In uz, this message translates to:
  /// **'Kod Tezkor Himoya Telegram botiga yuborildi. Botni oching va kelgan 6 xonali kodni kiriting.'**
  String get authSentToTelegramBot;

  /// No description provided for @authSentToSms.
  ///
  /// In uz, this message translates to:
  /// **'Kod {phone} raqamiga SMS orqali yuborildi.'**
  String authSentToSms(String phone);

  /// No description provided for @authSentToGateway.
  ///
  /// In uz, this message translates to:
  /// **'Kod {phone} raqamiga Telegram Verification Codes orqali yuborildi.'**
  String authSentToGateway(String phone);

  /// No description provided for @authChannelUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'{method} orqali kod yuborib bo\'lmadi. Bu usul vaqtincha ishlamayapti. Boshqa usulni tanlang yoki birozdan so\'ng qayta urining.'**
  String authChannelUnavailable(String method);

  /// No description provided for @authOtherMethod.
  ///
  /// In uz, this message translates to:
  /// **'Kodni boshqa usulda olish'**
  String get authOtherMethod;

  /// No description provided for @authSendVia.
  ///
  /// In uz, this message translates to:
  /// **'{method} orqali yuborish'**
  String authSendVia(String method);

  /// No description provided for @authOpenTelegram.
  ///
  /// In uz, this message translates to:
  /// **'Telegramda kod olish'**
  String get authOpenTelegram;

  /// No description provided for @authRoleClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get authRoleClient;

  /// No description provided for @authRoleLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get authRoleLawyer;

  /// No description provided for @authRoleAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get authRoleAdvocate;

  /// No description provided for @authFirstName.
  ///
  /// In uz, this message translates to:
  /// **'Ism'**
  String get authFirstName;

  /// No description provided for @authLastName.
  ///
  /// In uz, this message translates to:
  /// **'Familiya'**
  String get authLastName;

  /// No description provided for @authRegion.
  ///
  /// In uz, this message translates to:
  /// **'Viloyat'**
  String get authRegion;

  /// No description provided for @authRegionTashkent.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent shahri'**
  String get authRegionTashkent;

  /// No description provided for @authRegionSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand'**
  String get authRegionSamarkand;

  /// No description provided for @authRegionFergana.
  ///
  /// In uz, this message translates to:
  /// **'Farg\'ona'**
  String get authRegionFergana;

  /// No description provided for @authRegionBukhara.
  ///
  /// In uz, this message translates to:
  /// **'Buxoro'**
  String get authRegionBukhara;

  /// No description provided for @authRegionNamangan.
  ///
  /// In uz, this message translates to:
  /// **'Namangan'**
  String get authRegionNamangan;

  /// No description provided for @authRegionAndijan.
  ///
  /// In uz, this message translates to:
  /// **'Andijon'**
  String get authRegionAndijan;

  /// No description provided for @authRegionKashkadarya.
  ///
  /// In uz, this message translates to:
  /// **'Qashqadaryo'**
  String get authRegionKashkadarya;

  /// No description provided for @authRegionKhorezm.
  ///
  /// In uz, this message translates to:
  /// **'Xorazm'**
  String get authRegionKhorezm;

  /// No description provided for @authRegionJizzakh.
  ///
  /// In uz, this message translates to:
  /// **'Jizzax'**
  String get authRegionJizzakh;

  /// No description provided for @authRegionNavoi.
  ///
  /// In uz, this message translates to:
  /// **'Navoiy'**
  String get authRegionNavoi;

  /// No description provided for @authRegionKarakalpakstan.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpog\'iston Respublikasi'**
  String get authRegionKarakalpakstan;

  /// No description provided for @authRegionSyrdarya.
  ///
  /// In uz, this message translates to:
  /// **'Sirdaryo'**
  String get authRegionSyrdarya;

  /// No description provided for @authRegionSurkhandarya.
  ///
  /// In uz, this message translates to:
  /// **'Surxondaryo'**
  String get authRegionSurkhandarya;

  /// No description provided for @authRegionTashkentRegion.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent viloyati'**
  String get authRegionTashkentRegion;

  /// No description provided for @authPasswordHint.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 8 ta belgidan foydalaning.'**
  String get authPasswordHint;

  /// No description provided for @authStartError.
  ///
  /// In uz, this message translates to:
  /// **'Ro‘yxatdan o‘tishni boshlab bo‘lmadi. Qayta urining.'**
  String get authStartError;

  /// No description provided for @authVerifyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Telefonni tasdiqlang'**
  String get authVerifyTitle;

  /// No description provided for @authPendingTitle.
  ///
  /// In uz, this message translates to:
  /// **'So‘rovingiz yuborildi'**
  String get authPendingTitle;

  /// No description provided for @authPendingHint.
  ///
  /// In uz, this message translates to:
  /// **'Admin tasdiqlagach tizimga kira olasiz.'**
  String get authPendingHint;

  /// No description provided for @authPendingToLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirishga o‘tish'**
  String get authPendingToLogin;

  /// No description provided for @authResetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Parolni tiklash'**
  String get authResetTitle;

  /// No description provided for @authResetSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqamingizni kiriting. Biz tasdiqlash kodini yuboramiz.'**
  String get authResetSubtitle;

  /// No description provided for @authResetNewPassword.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol'**
  String get authResetNewPassword;

  /// No description provided for @authResetDone.
  ///
  /// In uz, this message translates to:
  /// **'Parol yangilandi'**
  String get authResetDone;

  /// No description provided for @authResetDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Endi yangi parol bilan tizimga kirishingiz mumkin.'**
  String get authResetDoneText;

  /// No description provided for @authResetBackToLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirishga qaytish'**
  String get authResetBackToLogin;

  /// No description provided for @authResetError.
  ///
  /// In uz, this message translates to:
  /// **'Amalni bajarib bo\'lmadi. Qayta urining.'**
  String get authResetError;

  /// No description provided for @authStaffText.
  ///
  /// In uz, this message translates to:
  /// **'Bu xodim hisobi. Xodimlar ish joyi faqat veb-saytda ishlaydi. Uni brauzerda oching.'**
  String get authStaffText;

  /// No description provided for @authStaffOpenWeb.
  ///
  /// In uz, this message translates to:
  /// **'Veb-saytni ochish'**
  String get authStaffOpenWeb;

  /// No description provided for @authSignOut.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get authSignOut;

  /// No description provided for @authLoginHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingizga kiring'**
  String get authLoginHeadline;

  /// Sarlavha va izohdagi \u00a0 — bo'linmas bo'shliq (qator chiroyli bo'linsin, tire qator boshiga tushmasin).
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy yordam doim yoningizda'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat va yuristlar, AI yordamchi va kerakli hujjatlar bitta ilovada.'**
  String get authWelcomeSubtitle;

  /// No description provided for @authOr.
  ///
  /// In uz, this message translates to:
  /// **'yoki'**
  String get authOr;

  /// No description provided for @authConsentDocsLoading.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar yuklanmoqda…'**
  String get authConsentDocsLoading;

  /// No description provided for @authConsentMissing.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish uchun hujjatlarga rozilik bildiring.'**
  String get authConsentMissing;

  /// No description provided for @authChannelSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'{phone} raqamini tasdiqlash uchun 6 xonali kod yuboramiz.'**
  String authChannelSubtitle(String phone);

  /// No description provided for @authOtpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kodni kiriting'**
  String get authOtpTitle;

  /// No description provided for @authRegisterStep.
  ///
  /// In uz, this message translates to:
  /// **'{total} qadamdan {step}-qadam'**
  String authRegisterStep(int step, int total);

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqamingizni kod bilan tasdiqlaymiz.'**
  String get authRegisterSubtitle;

  /// No description provided for @authProEntryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat yoki yuristmisiz?'**
  String get authProEntryTitle;

  /// No description provided for @authProEntrySubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlaringizni mijozlarga taklif qiling'**
  String get authProEntrySubtitle;

  /// No description provided for @authProAccountAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Advokat hisobi'**
  String get authProAccountAdvocate;

  /// No description provided for @authProAccountLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Yurist hisobi'**
  String get authProAccountLawyer;

  /// No description provided for @authProChange.
  ///
  /// In uz, this message translates to:
  /// **'O\'zgartirish'**
  String get authProChange;

  /// No description provided for @authProSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kim bo\'lib ishlaysiz?'**
  String get authProSheetTitle;

  /// No description provided for @authProSheetRule.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik litsenziyangiz bo\'lsa «{advocate}»ni, bo\'lmasa «{lawyer}»ni tanlang.'**
  String authProSheetRule(String advocate, String lawyer);

  /// No description provided for @authProSheetNote.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdan o\'tgach profil va hujjatlaringizni to\'ldirasiz. Tezkor Himoya tekshirgach, profilingiz mijozlarga ko\'rinadi.'**
  String get authProSheetNote;

  /// No description provided for @authProStayClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz sifatida davom etish'**
  String get authProStayClient;

  /// No description provided for @authConsentAddedForPro.
  ///
  /// In uz, this message translates to:
  /// **'«{terms}»ga advokat va yuristlar uchun hujjatlar qo\'shildi. Ular bilan tanishib, qayta belgilang.'**
  String authConsentAddedForPro(String terms);

  /// No description provided for @authGetCode.
  ///
  /// In uz, this message translates to:
  /// **'Kod olish'**
  String get authGetCode;

  /// No description provided for @authGetCodeIn.
  ///
  /// In uz, this message translates to:
  /// **'Kod olish: {time}'**
  String authGetCodeIn(String time);

  /// No description provided for @authOpeningLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirish sahifasi ochilmoqda…'**
  String get authOpeningLogin;

  /// No description provided for @authConsentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shartlarga roziman'**
  String get authConsentTitle;

  /// No description provided for @authConsentText.
  ///
  /// In uz, this message translates to:
  /// **'{docs} bilan tanishib chiqdim va ularga roziman.'**
  String authConsentText(String docs);

  /// No description provided for @authConsentAnd.
  ///
  /// In uz, this message translates to:
  /// **' va '**
  String get authConsentAnd;

  /// No description provided for @authRegisterDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisob yaratildi'**
  String get authRegisterDoneTitle;

  /// No description provided for @authSigningIn.
  ///
  /// In uz, this message translates to:
  /// **'Ilovaga kirilmoqda…'**
  String get authSigningIn;

  /// No description provided for @authResetCodeSent.
  ///
  /// In uz, this message translates to:
  /// **'Agar {phone} raqami ro\'yxatdan o\'tgan bo\'lsa, kod hisobingizda tanlangan usulda yuborildi.'**
  String authResetCodeSent(String phone);

  /// No description provided for @authResetPasswordTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi parol o\'rnating'**
  String get authResetPasswordTitle;

  /// No description provided for @authResetPasswordSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 8 ta belgi. Eslab qolishingiz oson bo\'lsin.'**
  String get authResetPasswordSubtitle;

  /// No description provided for @authResetRepeat.
  ///
  /// In uz, this message translates to:
  /// **'Parolni takrorlang'**
  String get authResetRepeat;

  /// No description provided for @authResetMismatch.
  ///
  /// In uz, this message translates to:
  /// **'Parollar bir xil emas'**
  String get authResetMismatch;

  /// No description provided for @authRegionInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Viloyatni ro\'yxatdan qayta tanlang.'**
  String get authRegionInvalid;

  /// No description provided for @calendarTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kalendar'**
  String get calendarTitle;

  /// No description provided for @calendarAddTooltip.
  ///
  /// In uz, this message translates to:
  /// **'Yangi voqea'**
  String get calendarAddTooltip;

  /// No description provided for @calendarPrevMonth.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi oy'**
  String get calendarPrevMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi oy'**
  String get calendarNextMonth;

  /// No description provided for @calendarToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get calendarToday;

  /// No description provided for @calendarDayToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun, {date}'**
  String calendarDayToday(String date);

  /// No description provided for @calendarDayTomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga, {date}'**
  String calendarDayTomorrow(String date);

  /// No description provided for @calendarWeekdays.
  ///
  /// In uz, this message translates to:
  /// **'Du,Se,Ch,Pa,Ju,Sh,Ya'**
  String get calendarWeekdays;

  /// No description provided for @calendarCellEvents.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta voqea'**
  String calendarCellEvents(int count);

  /// No description provided for @calendarDayEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu kunga voqea va vazifa yo\'q.'**
  String get calendarDayEmpty;

  /// No description provided for @calendarAddEvent.
  ///
  /// In uz, this message translates to:
  /// **'Voqea qo\'shish'**
  String get calendarAddEvent;

  /// No description provided for @calendarUpcoming.
  ///
  /// In uz, this message translates to:
  /// **'Yaqinlashayotgan'**
  String get calendarUpcoming;

  /// No description provided for @calendarEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha voqea yo\'q'**
  String get calendarEmptyTitle;

  /// No description provided for @calendarEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Sud majlislari, uchrashuvlar va muddatlar shu yerda ko\'rinadi.'**
  String get calendarEmptyText;

  /// No description provided for @calendarTypeHearing.
  ///
  /// In uz, this message translates to:
  /// **'Sud majlisi'**
  String get calendarTypeHearing;

  /// No description provided for @calendarTypeInvestigative.
  ///
  /// In uz, this message translates to:
  /// **'Tergov harakati'**
  String get calendarTypeInvestigative;

  /// No description provided for @calendarTypeMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv'**
  String get calendarTypeMeeting;

  /// No description provided for @calendarTypeFilingDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat topshirish muddati'**
  String get calendarTypeFilingDeadline;

  /// No description provided for @calendarTypeAppealDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya muddati'**
  String get calendarTypeAppealDeadline;

  /// No description provided for @calendarTypeDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Muddat'**
  String get calendarTypeDeadline;

  /// No description provided for @calendarTypeOther.
  ///
  /// In uz, this message translates to:
  /// **'Voqea'**
  String get calendarTypeOther;

  /// No description provided for @calendarReminderNone.
  ///
  /// In uz, this message translates to:
  /// **'Eslatmasiz'**
  String get calendarReminderNone;

  /// No description provided for @calendarReminderAtStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlanish vaqtida'**
  String get calendarReminderAtStart;

  /// No description provided for @calendarReminderMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa oldin'**
  String calendarReminderMinutes(int n);

  /// No description provided for @calendarReminderHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat oldin'**
  String calendarReminderHours(int n);

  /// No description provided for @calendarReminderDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun oldin'**
  String calendarReminderDays(int n);

  /// No description provided for @calendarStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get calendarStatusCancelled;

  /// No description provided for @calendarStatusDone.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazildi'**
  String get calendarStatusDone;

  /// No description provided for @calendarActionIcs.
  ///
  /// In uz, this message translates to:
  /// **'Telefon kalendariga qo\'shish'**
  String get calendarActionIcs;

  /// No description provided for @calendarActionCase.
  ///
  /// In uz, this message translates to:
  /// **'Ishni ochish'**
  String get calendarActionCase;

  /// No description provided for @calendarActionDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get calendarActionDelete;

  /// No description provided for @calendarDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Voqeani o\'chirasizmi?'**
  String get calendarDeleteTitle;

  /// No description provided for @calendarDeleteText.
  ///
  /// In uz, this message translates to:
  /// **'«{title}» kalendardan o\'chiriladi.'**
  String calendarDeleteText(String title);

  /// No description provided for @calendarDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Voqea o\'chirildi'**
  String get calendarDeleted;

  /// No description provided for @calendarDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Voqea o\'chirilmadi'**
  String get calendarDeleteFailed;

  /// No description provided for @calendarIcsFailed.
  ///
  /// In uz, this message translates to:
  /// **'.ics faylni yuklab bo\'lmadi'**
  String get calendarIcsFailed;

  /// No description provided for @calendarFormTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi voqea'**
  String get calendarFormTitle;

  /// No description provided for @calendarGroupTime.
  ///
  /// In uz, this message translates to:
  /// **'Vaqti'**
  String get calendarGroupTime;

  /// No description provided for @calendarGroupMore.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shimcha'**
  String get calendarGroupMore;

  /// No description provided for @calendarFieldType.
  ///
  /// In uz, this message translates to:
  /// **'Turi'**
  String get calendarFieldType;

  /// No description provided for @calendarFieldTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nomi'**
  String get calendarFieldTitle;

  /// No description provided for @calendarFieldTitleHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, mehnat nizosi bo\'yicha majlis'**
  String get calendarFieldTitleHint;

  /// No description provided for @calendarFieldDate.
  ///
  /// In uz, this message translates to:
  /// **'Sana'**
  String get calendarFieldDate;

  /// No description provided for @calendarFieldStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlanishi'**
  String get calendarFieldStart;

  /// No description provided for @calendarFieldEnd.
  ///
  /// In uz, this message translates to:
  /// **'Tugashi'**
  String get calendarFieldEnd;

  /// No description provided for @calendarFieldEndNone.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rsatilmagan'**
  String get calendarFieldEndNone;

  /// No description provided for @calendarEndClear.
  ///
  /// In uz, this message translates to:
  /// **'Tugash vaqtini olib tashlash'**
  String get calendarEndClear;

  /// No description provided for @calendarFieldLocation.
  ///
  /// In uz, this message translates to:
  /// **'Manzil'**
  String get calendarFieldLocation;

  /// No description provided for @calendarFieldLocationHint.
  ///
  /// In uz, this message translates to:
  /// **'Sud yoki manzil'**
  String get calendarFieldLocationHint;

  /// No description provided for @calendarFieldReminder.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma'**
  String get calendarFieldReminder;

  /// No description provided for @calendarFieldCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get calendarFieldCase;

  /// No description provided for @calendarCaseNone.
  ///
  /// In uz, this message translates to:
  /// **'Ishga bog\'lanmagan'**
  String get calendarCaseNone;

  /// No description provided for @calendarCaseSheet.
  ///
  /// In uz, this message translates to:
  /// **'Ishni tanlang'**
  String get calendarCaseSheet;

  /// No description provided for @calendarCasesFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar ro\'yxatini yuklab bo\'lmadi'**
  String get calendarCasesFailed;

  /// No description provided for @calendarCreated.
  ///
  /// In uz, this message translates to:
  /// **'Voqea qo\'shildi'**
  String get calendarCreated;

  /// No description provided for @calendarErrTitle.
  ///
  /// In uz, this message translates to:
  /// **'Voqea nomini yozing'**
  String get calendarErrTitle;

  /// No description provided for @calendarErrEnd.
  ///
  /// In uz, this message translates to:
  /// **'Tugash vaqti boshlanishidan keyin bo\'lsin'**
  String get calendarErrEnd;

  /// No description provided for @calendarCalcTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muddat kalkulyatori'**
  String get calendarCalcTitle;

  /// No description provided for @calendarCalcKind.
  ///
  /// In uz, this message translates to:
  /// **'Muddat turi'**
  String get calendarCalcKind;

  /// No description provided for @calendarCalcAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya'**
  String get calendarCalcAppeal;

  /// No description provided for @calendarCalcDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat topshirish'**
  String get calendarCalcDocument;

  /// No description provided for @calendarCalcComplaint.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat'**
  String get calendarCalcComplaint;

  /// No description provided for @calendarCalcGeneral.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get calendarCalcGeneral;

  /// No description provided for @calendarCalcRuleMonth.
  ///
  /// In uz, this message translates to:
  /// **'1 oy'**
  String get calendarCalcRuleMonth;

  /// No description provided for @calendarCalcRuleDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun'**
  String calendarCalcRuleDays(int n);

  /// No description provided for @calendarCalcBaseDate.
  ///
  /// In uz, this message translates to:
  /// **'Asos sana'**
  String get calendarCalcBaseDate;

  /// No description provided for @calendarCalcBaseDateNote.
  ///
  /// In uz, this message translates to:
  /// **'Qaror yoki hujjat sanasi'**
  String get calendarCalcBaseDateNote;

  /// No description provided for @calendarCalcPickDate.
  ///
  /// In uz, this message translates to:
  /// **'Sanani tanlang'**
  String get calendarCalcPickDate;

  /// No description provided for @calendarCalcEventTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kalendar yozuvi nomi'**
  String get calendarCalcEventTitle;

  /// No description provided for @calendarCalcEventTitleHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, Ivanov ishi bo\'yicha apellyatsiya'**
  String get calendarCalcEventTitleHint;

  /// No description provided for @calendarCalcAdd.
  ///
  /// In uz, this message translates to:
  /// **'Kalendarga qo\'shish'**
  String get calendarCalcAdd;

  /// No description provided for @calendarCalcAddNote.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma 1 kun oldin'**
  String get calendarCalcAddNote;

  /// No description provided for @calendarCalcSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Hisoblash'**
  String get calendarCalcSubmit;

  /// No description provided for @calendarCalcResult.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgi muddat'**
  String get calendarCalcResult;

  /// No description provided for @calendarCalcAdded.
  ///
  /// In uz, this message translates to:
  /// **'Kalendarga qo\'shildi, eslatma rejalashtirildi.'**
  String get calendarCalcAdded;

  /// No description provided for @calendarCalcNotAdded.
  ///
  /// In uz, this message translates to:
  /// **'Kalendarga qo\'shilmadi.'**
  String get calendarCalcNotAdded;

  /// No description provided for @calendarCalcError.
  ///
  /// In uz, this message translates to:
  /// **'Hisoblab bo\'lmadi. Sanani tekshiring.'**
  String get calendarCalcError;

  /// No description provided for @calendarCalcErrBase.
  ///
  /// In uz, this message translates to:
  /// **'Asos sanani tanlang'**
  String get calendarCalcErrBase;

  /// No description provided for @calendarCalcShow.
  ///
  /// In uz, this message translates to:
  /// **'Kalendarda ko\'rish'**
  String get calendarCalcShow;

  /// No description provided for @calendarCaseSelected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan ish'**
  String get calendarCaseSelected;

  /// No description provided for @calendarEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Voqeani tahrirlash'**
  String get calendarEditTitle;

  /// No description provided for @calendarFormLead.
  ///
  /// In uz, this message translates to:
  /// **'Sud majlisi, uchrashuv yoki muddatni kalendarga qo\'shing.'**
  String get calendarFormLead;

  /// No description provided for @calendarEditLead.
  ///
  /// In uz, this message translates to:
  /// **'Saqlaganingizdan keyin voqea kalendarda yangilanadi.'**
  String get calendarEditLead;

  /// No description provided for @calendarSectionType.
  ///
  /// In uz, this message translates to:
  /// **'Voqea turi'**
  String get calendarSectionType;

  /// No description provided for @calendarQuickTomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get calendarQuickTomorrow;

  /// No description provided for @calendarQuickWeek.
  ///
  /// In uz, this message translates to:
  /// **'Bir haftadan keyin'**
  String get calendarQuickWeek;

  /// No description provided for @calendarReminderCaption.
  ///
  /// In uz, this message translates to:
  /// **'Voqeadan qancha oldin eslatamiz'**
  String get calendarReminderCaption;

  /// No description provided for @calendarReminderChipMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String calendarReminderChipMinutes(int n);

  /// No description provided for @calendarReminderChipHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat'**
  String calendarReminderChipHours(int n);

  /// No description provided for @calendarReminderChipDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun'**
  String calendarReminderChipDays(int n);

  /// No description provided for @calendarActionEdit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get calendarActionEdit;

  /// No description provided for @calendarUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Voqea saqlandi'**
  String get calendarUpdated;

  /// No description provided for @calendarUpcomingMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana ko\'rsatish'**
  String get calendarUpcomingMore;

  /// No description provided for @calendarCalcToolLead.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya, shikoyat va hujjat muddatlarini hisoblang'**
  String get calendarCalcToolLead;

  /// No description provided for @calendarCalcHeroLead.
  ///
  /// In uz, this message translates to:
  /// **'Qaror yoki hujjat sanasidan oxirgi kunni hisoblaymiz.'**
  String get calendarCalcHeroLead;

  /// No description provided for @calendarCalcRuleCaption.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {rule}'**
  String calendarCalcRuleCaption(String rule);

  /// No description provided for @calendarAddChoose.
  ///
  /// In uz, this message translates to:
  /// **'Nima qo\'shamiz?'**
  String get calendarAddChoose;

  /// No description provided for @calendarAddEventShort.
  ///
  /// In uz, this message translates to:
  /// **'Voqea'**
  String get calendarAddEventShort;

  /// No description provided for @calendarAddEventLead.
  ///
  /// In uz, this message translates to:
  /// **'Sud majlisi, uchrashuv yoki muddat'**
  String get calendarAddEventLead;

  /// No description provided for @calendarAddTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get calendarAddTask;

  /// No description provided for @calendarAddTaskLead.
  ///
  /// In uz, this message translates to:
  /// **'O\'zingiz uchun. «Vazifalarim»da ham ko\'rinadi'**
  String get calendarAddTaskLead;

  /// No description provided for @calendarDayTasks.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get calendarDayTasks;

  /// No description provided for @calendarTaskCreated.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa qo\'shildi'**
  String get calendarTaskCreated;

  /// No description provided for @calendarTaskFailed.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani o\'zgartirib bo\'lmadi'**
  String get calendarTaskFailed;

  /// No description provided for @calendarAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get calendarAdd;

  /// No description provided for @calendarTaskDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get calendarTaskDone;

  /// No description provided for @calendarTaskReopen.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ochish'**
  String get calendarTaskReopen;

  /// No description provided for @callBackgroundTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fon effektlari'**
  String get callBackgroundTitle;

  /// No description provided for @callBackgroundBlurSection.
  ///
  /// In uz, this message translates to:
  /// **'Xiralashtirish'**
  String get callBackgroundBlurSection;

  /// No description provided for @callBackgroundImageSection.
  ///
  /// In uz, this message translates to:
  /// **'Fon'**
  String get callBackgroundImageSection;

  /// No description provided for @callBackgroundNone.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get callBackgroundNone;

  /// No description provided for @callBackgroundBlurLight.
  ///
  /// In uz, this message translates to:
  /// **'Yengil'**
  String get callBackgroundBlurLight;

  /// No description provided for @callBackgroundBlurStrong.
  ///
  /// In uz, this message translates to:
  /// **'Kuchli'**
  String get callBackgroundBlurStrong;

  /// No description provided for @callBackgroundStudio.
  ///
  /// In uz, this message translates to:
  /// **'Studiya'**
  String get callBackgroundStudio;

  /// No description provided for @callBackgroundOffice.
  ///
  /// In uz, this message translates to:
  /// **'Ofis'**
  String get callBackgroundOffice;

  /// No description provided for @callBackgroundBrand.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'k'**
  String get callBackgroundBrand;

  /// No description provided for @callBackgroundWarm.
  ///
  /// In uz, this message translates to:
  /// **'Iliq'**
  String get callBackgroundWarm;

  /// No description provided for @callBackgroundOff.
  ///
  /// In uz, this message translates to:
  /// **'O\'chiq'**
  String get callBackgroundOff;

  /// No description provided for @callBackgroundBlurLightName.
  ///
  /// In uz, this message translates to:
  /// **'Yengil xiralashtirish'**
  String get callBackgroundBlurLightName;

  /// No description provided for @callBackgroundBlurStrongName.
  ///
  /// In uz, this message translates to:
  /// **'Kuchli xiralashtirish'**
  String get callBackgroundBlurStrongName;

  /// No description provided for @callBackgroundImageName.
  ///
  /// In uz, this message translates to:
  /// **'Fon: {name}'**
  String callBackgroundImageName(String name);

  /// No description provided for @callBackgroundCameraOff.
  ///
  /// In uz, this message translates to:
  /// **'Kamera yoqilganda fon qo\'llanadi.'**
  String get callBackgroundCameraOff;

  /// No description provided for @callBackgroundBackCamera.
  ///
  /// In uz, this message translates to:
  /// **'Fon faqat old kamerada ishlaydi.'**
  String get callBackgroundBackCamera;

  /// No description provided for @callBackgroundFailed.
  ///
  /// In uz, this message translates to:
  /// **'Fonni qo\'llab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get callBackgroundFailed;

  /// No description provided for @callBackgroundPrivate.
  ///
  /// In uz, this message translates to:
  /// **'Fon telefoningizda almashtiriladi. Xonangiz suhbatdoshga ko\'rinmaydi.'**
  String get callBackgroundPrivate;

  /// No description provided for @callBackgroundHint.
  ///
  /// In uz, this message translates to:
  /// **'Xiralashtirish yoki fonni tanlang.'**
  String get callBackgroundHint;

  /// No description provided for @callQualityVideoPaused.
  ///
  /// In uz, this message translates to:
  /// **'Internet sust, video vaqtincha o\'chirildi'**
  String get callQualityVideoPaused;

  /// No description provided for @callQualityVideoBack.
  ///
  /// In uz, this message translates to:
  /// **'Internet tiklandi, video qaytdi'**
  String get callQualityVideoBack;

  /// No description provided for @callQualitySharing.
  ///
  /// In uz, this message translates to:
  /// **'{name} ekranini ko\'rsatmoqda'**
  String callQualitySharing(String name);

  /// No description provided for @callQualityScreenOf.
  ///
  /// In uz, this message translates to:
  /// **'{name} ekrani'**
  String callQualityScreenOf(String name);

  /// No description provided for @callQualityCameraOf.
  ///
  /// In uz, this message translates to:
  /// **'{name} kamerasi'**
  String callQualityCameraOf(String name);

  /// No description provided for @callQualityZoomReset.
  ///
  /// In uz, this message translates to:
  /// **'Asl o\'lcham'**
  String get callQualityZoomReset;

  /// No description provided for @callQualityLayoutGrid.
  ///
  /// In uz, this message translates to:
  /// **'Panjara ko\'rinishi'**
  String get callQualityLayoutGrid;

  /// No description provided for @callQualityLayoutSpeaker.
  ///
  /// In uz, this message translates to:
  /// **'So\'zlovchi ko\'rinishi'**
  String get callQualityLayoutSpeaker;

  /// No description provided for @callQualityPin.
  ///
  /// In uz, this message translates to:
  /// **'Katta ko\'rsatish'**
  String get callQualityPin;

  /// No description provided for @callQualityUnpin.
  ///
  /// In uz, this message translates to:
  /// **'Mahkamlashni olib tashlash'**
  String get callQualityUnpin;

  /// No description provided for @callQualityPinned.
  ///
  /// In uz, this message translates to:
  /// **'Mahkamlangan'**
  String get callQualityPinned;

  /// No description provided for @callRecordingStart.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olish'**
  String get callRecordingStart;

  /// No description provided for @callRecordingStop.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olishni to\'xtatish'**
  String get callRecordingStop;

  /// No description provided for @callRecordingWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Javob kutilmoqda'**
  String get callRecordingWaiting;

  /// No description provided for @callRecordingStartTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvni yozib olasizmi?'**
  String get callRecordingStartTitle;

  /// No description provided for @callRecordingLeadSeller.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz yoziladi. Yozuv sizning telefoningizda saqlanadi va Tezkor Himoyaga yuklanmaydi. Avval mijozdan rozilik so\'raladi.'**
  String get callRecordingLeadSeller;

  /// No description provided for @callRecordingWebNote.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz veb-saytdan kirgan bo\'lsa, undan rozilik so\'ralmaydi. U faqat yozib olinayotganini ko\'radi.'**
  String get callRecordingWebNote;

  /// No description provided for @callRecordingLeadClient.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz yoziladi. Yozuv sizning telefoningizda saqlanadi va Tezkor Himoyaga yuklanmaydi. Advokat ruxsat bergach yozib olish boshlanadi.'**
  String get callRecordingLeadClient;

  /// No description provided for @callRecordingLeadNoClient.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz yoziladi. Yozuv sizning telefoningizda saqlanadi. Barcha ishtirokchilarga xabar beriladi.'**
  String get callRecordingLeadNoClient;

  /// No description provided for @callRecordingVideoNote.
  ///
  /// In uz, this message translates to:
  /// **'Video yozilmaydi.'**
  String get callRecordingVideoNote;

  /// No description provided for @callRecordingAskConsent.
  ///
  /// In uz, this message translates to:
  /// **'Rozilik so\'rash'**
  String get callRecordingAskConsent;

  /// No description provided for @callRecordingAskPermission.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat so\'rash'**
  String get callRecordingAskPermission;

  /// No description provided for @callRecordingStartNow.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olishni boshlash'**
  String get callRecordingStartNow;

  /// No description provided for @callRecordingWaitingConsent.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz roziligi kutilmoqda'**
  String get callRecordingWaitingConsent;

  /// No description provided for @callRecordingWaitingPermission.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ruxsati kutilmoqda'**
  String get callRecordingWaitingPermission;

  /// No description provided for @callRecordingWaitingLead.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz yoziladi. Javob bo\'lmasa, yozib olish boshlanmaydi.'**
  String get callRecordingWaitingLead;

  /// No description provided for @callRecordingConsentTitle.
  ///
  /// In uz, this message translates to:
  /// **'{name} suhbatni yozib olmoqchi'**
  String callRecordingConsentTitle(String name);

  /// No description provided for @callRecordingConsentLead.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz yoziladi. Yozuv uning telefonida saqlanadi va Tezkor Himoyaga yuklanmaydi. Uni faqat o\'zi ulasha oladi. Rozimisiz?'**
  String get callRecordingConsentLead;

  /// No description provided for @callRecordingConsentYes.
  ///
  /// In uz, this message translates to:
  /// **'Roziman'**
  String get callRecordingConsentYes;

  /// No description provided for @callRecordingConsentNo.
  ///
  /// In uz, this message translates to:
  /// **'Rozi emasman'**
  String get callRecordingConsentNo;

  /// No description provided for @callRecordingAskTitle.
  ///
  /// In uz, this message translates to:
  /// **'{name} yozib olishga ruxsat so\'rayapti'**
  String callRecordingAskTitle(String name);

  /// No description provided for @callRecordingAskLead.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ovoz. Yozuv uning telefonida saqlanadi va Tezkor Himoyaga yuklanmaydi; barcha ishtirokchilar xabardor bo\'ladi.'**
  String get callRecordingAskLead;

  /// No description provided for @callRecordingAllow.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat berish'**
  String get callRecordingAllow;

  /// No description provided for @callRecordingDeny.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish'**
  String get callRecordingDeny;

  /// No description provided for @callRecordingSeconds.
  ///
  /// In uz, this message translates to:
  /// **'{s} s'**
  String callRecordingSeconds(int s);

  /// No description provided for @callRecordingRecording.
  ///
  /// In uz, this message translates to:
  /// **'Yozilmoqda'**
  String get callRecordingRecording;

  /// No description provided for @callRecordingByOthers.
  ///
  /// In uz, this message translates to:
  /// **'{names} uchrashuvni yozib olmoqda'**
  String callRecordingByOthers(String names);

  /// No description provided for @callRecordingStartedBy.
  ///
  /// In uz, this message translates to:
  /// **'{name} yozib olishni boshladi'**
  String callRecordingStartedBy(String name);

  /// No description provided for @callRecordingStoppedBy.
  ///
  /// In uz, this message translates to:
  /// **'{name} yozib olishni to\'xtatdi'**
  String callRecordingStoppedBy(String name);

  /// No description provided for @callRecordingConsentGiven.
  ///
  /// In uz, this message translates to:
  /// **'{name} rozi bo\'ldi, yozib olish boshlandi'**
  String callRecordingConsentGiven(String name);

  /// No description provided for @callRecordingConsentRefused.
  ///
  /// In uz, this message translates to:
  /// **'{name} rozi bo\'lmadi, yozib olinmaydi'**
  String callRecordingConsentRefused(String name);

  /// No description provided for @callRecordingRefusedStopped.
  ///
  /// In uz, this message translates to:
  /// **'{name} rozi bo\'lmadi. Yozib olish to\'xtatildi, yozuv o\'chirildi'**
  String callRecordingRefusedStopped(String name);

  /// No description provided for @callRecordingRefusedDeleted.
  ///
  /// In uz, this message translates to:
  /// **'{name} rozi bo\'lmadi, yozuv o\'chirildi'**
  String callRecordingRefusedDeleted(String name);

  /// No description provided for @callRecordingRefusedDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'{name} rozi bo\'lmadi. Yozuvni «Uchrashuv yozuvlari» bo\'limidan o\'chiring'**
  String callRecordingRefusedDeleteFailed(String name);

  /// No description provided for @callRecordingAllowedBy.
  ///
  /// In uz, this message translates to:
  /// **'{name} ruxsat berdi, yozib olish boshlandi'**
  String callRecordingAllowedBy(String name);

  /// No description provided for @callRecordingDeniedBy.
  ///
  /// In uz, this message translates to:
  /// **'{name} rad etdi, yozib olinmaydi'**
  String callRecordingDeniedBy(String name);

  /// No description provided for @callRecordingNoAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javob bo\'lmadi, yozib olish boshlanmadi'**
  String get callRecordingNoAnswer;

  /// No description provided for @callRecordingWebClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz veb-saytdan kirgan. U faqat yozib olinayotganini ko\'radi'**
  String get callRecordingWebClient;

  /// No description provided for @callRecordingNeedApprover.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olish uchun advokat ruxsati kerak. Hozir uchrashuvda advokat yo\'q'**
  String get callRecordingNeedApprover;

  /// No description provided for @callRecordingNotifyFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilarga xabar berib bo\'lmadi, yozib olish boshlanmadi'**
  String get callRecordingNotifyFailed;

  /// No description provided for @callRecordingFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get callRecordingFailed;

  /// No description provided for @callRecordingNoAudio.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz kelmayapti, yozuv to\'xtatildi'**
  String get callRecordingNoAudio;

  /// No description provided for @callRecordingTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv juda qisqa, saqlanmadi'**
  String get callRecordingTooShort;

  /// No description provided for @callRecordingDiskFull.
  ///
  /// In uz, this message translates to:
  /// **'Telefon xotirasi to\'ldi. Yozuv to\'xtatildi va saqlandi'**
  String get callRecordingDiskFull;

  /// No description provided for @callRecordingLimit.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv 4 soatga yetdi. U to\'xtatildi va saqlandi'**
  String get callRecordingLimit;

  /// No description provided for @callRecordingStopTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olishni to\'xtatish'**
  String get callRecordingStopTitle;

  /// No description provided for @callRecordingStopLead.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv telefoningizga saqlanadi.'**
  String get callRecordingStopLead;

  /// No description provided for @callRecordingStopConfirm.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatish va saqlash'**
  String get callRecordingStopConfirm;

  /// No description provided for @callRecordingKeep.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get callRecordingKeep;

  /// No description provided for @callRecordingSaved.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv saqlandi'**
  String get callRecordingSaved;

  /// No description provided for @callRecordingSavedWhere.
  ///
  /// In uz, this message translates to:
  /// **'«Uchrashuv yozuvlari» bo\'limida'**
  String get callRecordingSavedWhere;

  /// No description provided for @callRecordingSavedAfterCall.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv yozuvi saqlandi · {duration}'**
  String callRecordingSavedAfterCall(String duration);

  /// No description provided for @callRecordingShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get callRecordingShare;

  /// No description provided for @callRecordingOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochish'**
  String get callRecordingOpen;

  /// No description provided for @callRecordingNewcomer.
  ///
  /// In uz, this message translates to:
  /// **'Bu uchrashuv yozib olinmoqda'**
  String get callRecordingNewcomer;

  /// No description provided for @callRecordingA11y.
  ///
  /// In uz, this message translates to:
  /// **'Yozib olinmoqda'**
  String get callRecordingA11y;

  /// No description provided for @callRingMissed.
  ///
  /// In uz, this message translates to:
  /// **'Javobsiz qo\'ng\'iroq'**
  String get callRingMissed;

  /// No description provided for @callRingMissedFrom.
  ///
  /// In uz, this message translates to:
  /// **'Javobsiz qo\'ng\'iroq: {name}'**
  String callRingMissedFrom(String name);

  /// No description provided for @callRingSupport.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya yordam xizmati'**
  String get callRingSupport;

  /// No description provided for @callRingMeetingMissed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davom etmoqda. Sizni {name} taklif qildi.'**
  String callRingMeetingMissed(String name);

  /// No description provided for @callRingMeetingMissedNoName.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davom etmoqda. Siz hali qo\'shilmagansiz.'**
  String get callRingMeetingMissedNoName;

  /// No description provided for @callRoomTimeLeft.
  ///
  /// In uz, this message translates to:
  /// **'Qoldi {time}'**
  String callRoomTimeLeft(String time);

  /// No description provided for @callRoomPausedTime.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatildi · {time}'**
  String callRoomPausedTime(String time);

  /// No description provided for @callRoomTimeWarning.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv tugashiga 2 daqiqa qoldi'**
  String get callRoomTimeWarning;

  /// No description provided for @callRoomTimeWarningHost.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv tugashiga 2 daqiqa qoldi. Uni «Yana» menyusida uzaytirish mumkin.'**
  String get callRoomTimeWarningHost;

  /// No description provided for @callRoomTimeUp.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv vaqti tugadi'**
  String get callRoomTimeUp;

  /// No description provided for @callRoomLiveLeft.
  ///
  /// In uz, this message translates to:
  /// **'qoldi'**
  String get callRoomLiveLeft;

  /// No description provided for @callRoomLivePaused.
  ///
  /// In uz, this message translates to:
  /// **'to\'xtatildi'**
  String get callRoomLivePaused;

  /// No description provided for @callRoomPausedShort.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatildi'**
  String get callRoomPausedShort;

  /// No description provided for @callRoomMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana'**
  String get callRoomMore;

  /// No description provided for @callRoomPeopleCount.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilar · {n}'**
  String callRoomPeopleCount(int n);

  /// No description provided for @callRoomPeopleTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilar'**
  String get callRoomPeopleTitle;

  /// No description provided for @callRoomInvite.
  ///
  /// In uz, this message translates to:
  /// **'Odam qo\'shish'**
  String get callRoomInvite;

  /// No description provided for @callRoomPause.
  ///
  /// In uz, this message translates to:
  /// **'Pauza · {n} daqiqa'**
  String callRoomPause(int n);

  /// No description provided for @callRoomPauseHint.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt hisoblanmaydi, mikrofon va kamera o\'chib turadi'**
  String get callRoomPauseHint;

  /// No description provided for @callRoomResume.
  ///
  /// In uz, this message translates to:
  /// **'Davom ettirish'**
  String get callRoomResume;

  /// No description provided for @callRoomResumeHint.
  ///
  /// In uz, this message translates to:
  /// **'Hisoblagich yana ishlaydi'**
  String get callRoomResumeHint;

  /// No description provided for @callRoomFreeExtend.
  ///
  /// In uz, this message translates to:
  /// **'+{n} daqiqa qo\'shish'**
  String callRoomFreeExtend(int n);

  /// No description provided for @callRoomFreeExtendHint.
  ///
  /// In uz, this message translates to:
  /// **'Faqat bir marta'**
  String get callRoomFreeExtendHint;

  /// No description provided for @callRoomEndAll.
  ///
  /// In uz, this message translates to:
  /// **'Hamma uchun tugatish'**
  String get callRoomEndAll;

  /// No description provided for @callRoomEndAllHint.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv barcha ishtirokchilar uchun yopiladi'**
  String get callRoomEndAllHint;

  /// No description provided for @callRoomLeave.
  ///
  /// In uz, this message translates to:
  /// **'O\'zim chiqish'**
  String get callRoomLeave;

  /// No description provided for @callRoomLeaveHint.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv qolganlar uchun davom etadi'**
  String get callRoomLeaveHint;

  /// No description provided for @callRoomPausedToast.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv to\'xtatildi, vaqt hisoblanmayapti.'**
  String get callRoomPausedToast;

  /// No description provided for @callRoomExtendedToast.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv uzaytirildi.'**
  String get callRoomExtendedToast;

  /// No description provided for @callRoomFreeUsed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shimcha daqiqalar allaqachon ishlatilgan.'**
  String get callRoomFreeUsed;

  /// No description provided for @callRoomActionGone.
  ///
  /// In uz, this message translates to:
  /// **'Bu amal siz uchun yopiq.'**
  String get callRoomActionGone;

  /// No description provided for @callRoomPauseError.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvni to\'xtatib bo\'lmadi.'**
  String get callRoomPauseError;

  /// No description provided for @callRoomResumeError.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvni davom ettirib bo\'lmadi.'**
  String get callRoomResumeError;

  /// No description provided for @callRoomExtendError.
  ///
  /// In uz, this message translates to:
  /// **'Uzaytirib bo\'lmadi.'**
  String get callRoomExtendError;

  /// No description provided for @callRoomHost.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilotchi'**
  String get callRoomHost;

  /// No description provided for @callRoomStatusLive.
  ///
  /// In uz, this message translates to:
  /// **'Ulandi'**
  String get callRoomStatusLive;

  /// No description provided for @callRoomStatusInvited.
  ///
  /// In uz, this message translates to:
  /// **'Taklif qilingan'**
  String get callRoomStatusInvited;

  /// No description provided for @callRoomStatusLeft.
  ///
  /// In uz, this message translates to:
  /// **'Chiqdi'**
  String get callRoomStatusLeft;

  /// No description provided for @callRoomStatusDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etdi'**
  String get callRoomStatusDeclined;

  /// No description provided for @callRoomStatusRemoved.
  ///
  /// In uz, this message translates to:
  /// **'Chiqarilgan'**
  String get callRoomStatusRemoved;

  /// No description provided for @callRoomStatusSpeaking.
  ///
  /// In uz, this message translates to:
  /// **'Gapirmoqda'**
  String get callRoomStatusSpeaking;

  /// No description provided for @callRoomYouSuffix.
  ///
  /// In uz, this message translates to:
  /// **'{name} (siz)'**
  String callRoomYouSuffix(String name);

  /// No description provided for @callRoomMute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozini o\'chirish'**
  String get callRoomMute;

  /// No description provided for @callRoomUnmute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozini yoqish'**
  String get callRoomUnmute;

  /// No description provided for @callRoomRemove.
  ///
  /// In uz, this message translates to:
  /// **'Chiqarish'**
  String get callRoomRemove;

  /// No description provided for @callRoomRemoveTitle.
  ///
  /// In uz, this message translates to:
  /// **'{name} uchrashuvdan chiqarilsinmi?'**
  String callRoomRemoveTitle(String name);

  /// No description provided for @callRoomRemoveLead.
  ///
  /// In uz, this message translates to:
  /// **'U bu uchrashuvga qayta kira olmaydi.'**
  String get callRoomRemoveLead;

  /// No description provided for @callRoomPeopleEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali hech kim qo\'shilmagan'**
  String get callRoomPeopleEmpty;

  /// No description provided for @callRoomMicOn.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofon yoqiq'**
  String get callRoomMicOn;

  /// No description provided for @callRoomActionFailed.
  ///
  /// In uz, this message translates to:
  /// **'Bajarib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get callRoomActionFailed;

  /// No description provided for @callRoomInviteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Odam qo\'shish'**
  String get callRoomInviteTitle;

  /// No description provided for @callRoomInviteSearch.
  ///
  /// In uz, this message translates to:
  /// **'Ism, telefon yoki Tezkor Himoya ID'**
  String get callRoomInviteSearch;

  /// No description provided for @callRoomInviteStart.
  ///
  /// In uz, this message translates to:
  /// **'Kimni taklif qilmoqchisiz? Ism, telefon yoki Tezkor Himoya ID yozing.'**
  String get callRoomInviteStart;

  /// No description provided for @callRoomInviteEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hech kim topilmadi'**
  String get callRoomInviteEmpty;

  /// No description provided for @callRoomInviteSend.
  ///
  /// In uz, this message translates to:
  /// **'Taklif yuborish'**
  String get callRoomInviteSend;

  /// No description provided for @callRoomInviteSendN.
  ///
  /// In uz, this message translates to:
  /// **'Taklif yuborish · {n}'**
  String callRoomInviteSendN(int n);

  /// No description provided for @callRoomInviteSent.
  ///
  /// In uz, this message translates to:
  /// **'Taklif yuborildi'**
  String get callRoomInviteSent;

  /// No description provided for @callRoomInviteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Taklif yuborilmadi'**
  String get callRoomInviteFailed;

  /// No description provided for @callRoomInviteFailedN.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta taklif yuborilmadi'**
  String callRoomInviteFailedN(int n);

  /// No description provided for @callRoomRoleClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijozingiz'**
  String get callRoomRoleClient;

  /// No description provided for @callRoomRoleAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get callRoomRoleAdvokat;

  /// No description provided for @callRoomRoleYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get callRoomRoleYurist;

  /// No description provided for @callRoomRoleOperator.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya xodimi'**
  String get callRoomRoleOperator;

  /// No description provided for @callRoomChatTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv chati'**
  String get callRoomChatTitle;

  /// No description provided for @callRoomChatNote.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar faqat shu qo\'ng\'iroq davomida ko\'rinadi va saqlanmaydi.'**
  String get callRoomChatNote;

  /// No description provided for @callRoomChatEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha xabar yo\'q. Uchrashuv ichida yozishingiz mumkin.'**
  String get callRoomChatEmpty;

  /// No description provided for @callRoomChatHint.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yozing…'**
  String get callRoomChatHint;

  /// No description provided for @callRoomChatContacts.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa ma\'lumotlarini (telefon, e-pochta, havola, Telegram) yuborib bo\'lmaydi. Aloqa faqat Tezkor Himoya ichida.'**
  String get callRoomChatContacts;

  /// No description provided for @callRoomChatFailed.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yuborilmadi. Qayta urinib ko\'ring.'**
  String get callRoomChatFailed;

  /// No description provided for @callRoomRoomChat.
  ///
  /// In uz, this message translates to:
  /// **'Xona chatini ochish'**
  String get callRoomRoomChat;

  /// No description provided for @callRoomRoomChatHint.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar va yozishmalar tarixi saqlanadi'**
  String get callRoomRoomChatHint;

  /// No description provided for @callRoomUnread.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta yangi xabar'**
  String callRoomUnread(int n);

  /// No description provided for @callRoomExtendPaused.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv to\'xtatilgan. Avval uni davom ettiring'**
  String get callRoomExtendPaused;

  /// No description provided for @callsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq'**
  String get callsTitle;

  /// No description provided for @callsSomeone.
  ///
  /// In uz, this message translates to:
  /// **'Kimdir'**
  String get callsSomeone;

  /// No description provided for @callsIncomingAudio.
  ///
  /// In uz, this message translates to:
  /// **'Kiruvchi qo\'ng\'iroq'**
  String get callsIncomingAudio;

  /// No description provided for @callsIncomingVideo.
  ///
  /// In uz, this message translates to:
  /// **'Kiruvchi video qo\'ng\'iroq'**
  String get callsIncomingVideo;

  /// No description provided for @callsIncomingMeet.
  ///
  /// In uz, this message translates to:
  /// **'Video uchrashuvga taklif'**
  String get callsIncomingMeet;

  /// No description provided for @callsIncomingMeetAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio uchrashuvga taklif'**
  String get callsIncomingMeetAudio;

  /// No description provided for @callsAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish'**
  String get callsAccept;

  /// No description provided for @callsDecline.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish'**
  String get callsDecline;

  /// No description provided for @callsConnecting.
  ///
  /// In uz, this message translates to:
  /// **'Ulanmoqda…'**
  String get callsConnecting;

  /// No description provided for @callsRinging.
  ///
  /// In uz, this message translates to:
  /// **'Chaqirilmoqda…'**
  String get callsRinging;

  /// No description provided for @callsWaitingOthers.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa ishtirokchilar kutilmoqda…'**
  String get callsWaitingOthers;

  /// No description provided for @callsLive.
  ///
  /// In uz, this message translates to:
  /// **'Ulandi'**
  String get callsLive;

  /// No description provided for @callsReconnecting.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa tiklanmoqda…'**
  String get callsReconnecting;

  /// No description provided for @callsEnded.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq tugadi'**
  String get callsEnded;

  /// No description provided for @callsError.
  ///
  /// In uz, this message translates to:
  /// **'Ulanish muammosi'**
  String get callsError;

  /// No description provided for @callsMicMute.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonni o\'chirish'**
  String get callsMicMute;

  /// No description provided for @callsMicUnmute.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonni yoqish'**
  String get callsMicUnmute;

  /// No description provided for @callsCamOn.
  ///
  /// In uz, this message translates to:
  /// **'Kamerani yoqish'**
  String get callsCamOn;

  /// No description provided for @callsCamOff.
  ///
  /// In uz, this message translates to:
  /// **'Kamerani o\'chirish'**
  String get callsCamOff;

  /// No description provided for @callsCamUpgrade.
  ///
  /// In uz, this message translates to:
  /// **'Videoni yoqish'**
  String get callsCamUpgrade;

  /// No description provided for @callsSwitchCam.
  ///
  /// In uz, this message translates to:
  /// **'Kamerani almashtirish'**
  String get callsSwitchCam;

  /// No description provided for @callsSpeakerOn.
  ///
  /// In uz, this message translates to:
  /// **'Karnayni yoqish'**
  String get callsSpeakerOn;

  /// No description provided for @callsSpeakerOff.
  ///
  /// In uz, this message translates to:
  /// **'Karnayni o\'chirish'**
  String get callsSpeakerOff;

  /// No description provided for @callsEnd.
  ///
  /// In uz, this message translates to:
  /// **'Tugatish'**
  String get callsEnd;

  /// No description provided for @callsEndConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni tugatasizmi?'**
  String get callsEndConfirm;

  /// No description provided for @callsMicDenied.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonga ruxsat berilmadi. Telefon sozlamalarida Tezkor Himoya uchun mikrofonni yoqing.'**
  String get callsMicDenied;

  /// No description provided for @callsCamDenied.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga ruxsat berilmadi. Telefon sozlamalarida Tezkor Himoya uchun kamerani yoqing.'**
  String get callsCamDenied;

  /// No description provided for @callsMicOff.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofon o\'chiq'**
  String get callsMicOff;

  /// No description provided for @callsDeclinedBy.
  ///
  /// In uz, this message translates to:
  /// **'{name} qo\'ng\'iroqni rad etdi'**
  String callsDeclinedBy(String name);

  /// No description provided for @callsEmptyEnding.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatdosh chiqib ketdi. Uchrashuv {s} soniyadan keyin tugaydi'**
  String callsEmptyEnding(int s);

  /// No description provided for @callsYou.
  ///
  /// In uz, this message translates to:
  /// **'Siz'**
  String get callsYou;

  /// No description provided for @callsModeAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio'**
  String get callsModeAudio;

  /// No description provided for @callsModeVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get callsModeVideo;

  /// No description provided for @callsUpgradedToVideo.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq video rejimga o\'tdi.'**
  String get callsUpgradedToVideo;

  /// No description provided for @callsCamOffState.
  ///
  /// In uz, this message translates to:
  /// **'Kamera o\'chiq'**
  String get callsCamOffState;

  /// No description provided for @callsNoAnswer.
  ///
  /// In uz, this message translates to:
  /// **'{name} qo\'ng\'iroqni rad etdi. Qo\'ng\'iroqni tugatib, keyinroq qayta urinib ko\'ring yoki chat orqali yozing.'**
  String callsNoAnswer(String name);

  /// No description provided for @callsPaused.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv to\'xtatildi, vaqt hisoblanmayapti. Davom etganda mikrofon va kamera qayta yoqiladi.'**
  String get callsPaused;

  /// No description provided for @callsResumed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davom etmoqda.'**
  String get callsResumed;

  /// No description provided for @callsMutedByHost.
  ///
  /// In uz, this message translates to:
  /// **'Sizni tashkilotchi ovozsiz qildi'**
  String get callsMutedByHost;

  /// No description provided for @callsLiveAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get callsLiveAudio;

  /// No description provided for @callsLiveVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video qo\'ng\'iroq'**
  String get callsLiveVideo;

  /// No description provided for @callsDropped.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa uzilib qoldi. Qo\'ng\'iroq hali davom etmoqda, qayta ulanishingiz mumkin.'**
  String get callsDropped;

  /// No description provided for @callsBackToCall.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqqa qaytish'**
  String get callsBackToCall;

  /// No description provided for @callsBackToCallTime.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqqa qaytish · {time}'**
  String callsBackToCallTime(String time);

  /// No description provided for @callsKindAudio.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya · audio qo\'ng\'iroq'**
  String get callsKindAudio;

  /// No description provided for @callsKindVideo.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya · video qo\'ng\'iroq'**
  String get callsKindVideo;

  /// No description provided for @callsMessage.
  ///
  /// In uz, this message translates to:
  /// **'Xabar'**
  String get callsMessage;

  /// No description provided for @callsNoCamera.
  ///
  /// In uz, this message translates to:
  /// **'Kamerasiz'**
  String get callsNoCamera;

  /// No description provided for @callsMute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozsiz'**
  String get callsMute;

  /// No description provided for @callsSpeaker.
  ///
  /// In uz, this message translates to:
  /// **'Karnay'**
  String get callsSpeaker;

  /// No description provided for @callsAudioOut.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz'**
  String get callsAudioOut;

  /// No description provided for @callsChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get callsChat;

  /// No description provided for @callsMinimize.
  ///
  /// In uz, this message translates to:
  /// **'Kichraytirish'**
  String get callsMinimize;

  /// No description provided for @callsEndedTime.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq tugadi · {time}'**
  String callsEndedTime(String time);

  /// No description provided for @callsNoReply.
  ///
  /// In uz, this message translates to:
  /// **'Javob bermadi'**
  String get callsNoReply;

  /// No description provided for @callsRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get callsRejected;

  /// No description provided for @callsLost.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa uzildi'**
  String get callsLost;

  /// No description provided for @callsCantConnect.
  ///
  /// In uz, this message translates to:
  /// **'Ulanib bo\'lmadi'**
  String get callsCantConnect;

  /// No description provided for @callsReconnect.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ulanish'**
  String get callsReconnect;

  /// No description provided for @callsReconnectingHint.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq uzilmadi, kuting'**
  String get callsReconnectingHint;

  /// No description provided for @callsRouteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz qayerdan chiqsin?'**
  String get callsRouteTitle;

  /// No description provided for @callsRouteHeadset.
  ///
  /// In uz, this message translates to:
  /// **'Quloqchin'**
  String get callsRouteHeadset;

  /// No description provided for @callsEndsCurrent.
  ///
  /// In uz, this message translates to:
  /// **'hozirgisi tugaydi'**
  String get callsEndsCurrent;

  /// No description provided for @callsJoined.
  ///
  /// In uz, this message translates to:
  /// **'{name} qo\'shildi'**
  String callsJoined(String name);

  /// No description provided for @callsLeft.
  ///
  /// In uz, this message translates to:
  /// **'{name} chiqdi'**
  String callsLeft(String name);

  /// No description provided for @callsDroppedHint.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq hali davom etmoqda, qayta ulanishingiz mumkin.'**
  String get callsDroppedHint;

  /// No description provided for @callsUnlock.
  ///
  /// In uz, this message translates to:
  /// **'Qulfni ochish'**
  String get callsUnlock;

  /// No description provided for @callsReplyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabar bilan javob berish'**
  String get callsReplyTitle;

  /// No description provided for @callsReplyHint.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq rad etiladi, xabar chatga boradi'**
  String get callsReplyHint;

  /// No description provided for @callsReplyBusy.
  ///
  /// In uz, this message translates to:
  /// **'Hozir gaplasha olmayman.'**
  String get callsReplyBusy;

  /// No description provided for @callsReplyLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq o\'zim qo\'ng\'iroq qilaman.'**
  String get callsReplyLater;

  /// No description provided for @callsReplyWrite.
  ///
  /// In uz, this message translates to:
  /// **'Chatga yozib qoldiring, iltimos.'**
  String get callsReplyWrite;

  /// No description provided for @callsReplyCustom.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa xabar…'**
  String get callsReplyCustom;

  /// No description provided for @chatTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get chatTitle;

  /// No description provided for @chatRoomTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chat'**
  String get chatRoomTitle;

  /// No description provided for @chatSecured.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya himoyasida'**
  String get chatSecured;

  /// No description provided for @chatConnecting.
  ///
  /// In uz, this message translates to:
  /// **'Ulanmoqda…'**
  String get chatConnecting;

  /// No description provided for @chatReconnecting.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ulanmoqda…'**
  String get chatReconnecting;

  /// No description provided for @chatParticipants.
  ///
  /// In uz, this message translates to:
  /// **'{count} ishtirokchi'**
  String chatParticipants(int count);

  /// No description provided for @chatSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat qidirish'**
  String get chatSearchHint;

  /// No description provided for @chatFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get chatFilterAll;

  /// No description provided for @chatFilterUnread.
  ///
  /// In uz, this message translates to:
  /// **'O‘qilmagan'**
  String get chatFilterUnread;

  /// No description provided for @chatListNoMatch.
  ///
  /// In uz, this message translates to:
  /// **'Topilmadi. Boshqa nom yoki raqam bilan qidirib ko\'ring.'**
  String get chatListNoMatch;

  /// No description provided for @chatUnreadEmpty.
  ///
  /// In uz, this message translates to:
  /// **'O‘qilmagan xabar yo‘q. Hamma suhbatlar o‘qilgan.'**
  String get chatUnreadEmpty;

  /// No description provided for @chatNoMessages.
  ///
  /// In uz, this message translates to:
  /// **'Hali xabar yo‘q'**
  String get chatNoMessages;

  /// No description provided for @chatOpenToRead.
  ///
  /// In uz, this message translates to:
  /// **'O\'qish uchun suhbatni oching'**
  String get chatOpenToRead;

  /// No description provided for @chatHiddenMessage.
  ///
  /// In uz, this message translates to:
  /// **'Yashirin xabar'**
  String get chatHiddenMessage;

  /// No description provided for @chatYouPrefix.
  ///
  /// In uz, this message translates to:
  /// **'Siz:'**
  String get chatYouPrefix;

  /// No description provided for @chatRoomFallback.
  ///
  /// In uz, this message translates to:
  /// **'Chat #{n}'**
  String chatRoomFallback(int n);

  /// No description provided for @chatUnreadCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta o\'qilmagan'**
  String chatUnreadCount(int n);

  /// No description provided for @chatToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get chatYesterday;

  /// No description provided for @chatVoiceNote.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get chatVoiceNote;

  /// No description provided for @chatCallStarted.
  ///
  /// In uz, this message translates to:
  /// **'Video qo‘ng‘iroq boshlandi'**
  String get chatCallStarted;

  /// No description provided for @chatFileGeneric.
  ///
  /// In uz, this message translates to:
  /// **'Fayl'**
  String get chatFileGeneric;

  /// No description provided for @chatImageGeneric.
  ///
  /// In uz, this message translates to:
  /// **'Rasm'**
  String get chatImageGeneric;

  /// No description provided for @chatPlaceholder.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yozing…'**
  String get chatPlaceholder;

  /// No description provided for @chatCaptionHint.
  ///
  /// In uz, this message translates to:
  /// **'Izoh qo‘shing (ixtiyoriy)…'**
  String get chatCaptionHint;

  /// No description provided for @chatSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get chatSend;

  /// No description provided for @chatSafetyNote.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqam, Telegram yoki tashqi havolalar bloklanadi. Hammasini Tezkor Himoya ichida saqlang.'**
  String get chatSafetyNote;

  /// No description provided for @chatAttach.
  ///
  /// In uz, this message translates to:
  /// **'Fayl biriktirish'**
  String get chatAttach;

  /// No description provided for @chatAttachMedia.
  ///
  /// In uz, this message translates to:
  /// **'Rasm yoki video'**
  String get chatAttachMedia;

  /// No description provided for @chatAttachDoc.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yoki fayl'**
  String get chatAttachDoc;

  /// No description provided for @chatAttachSending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get chatAttachSending;

  /// No description provided for @chatAttachLoading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda…'**
  String get chatAttachLoading;

  /// No description provided for @chatAttachFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni yuborib bo\'lmadi. Qayta urining.'**
  String get chatAttachFailed;

  /// No description provided for @chatAttachTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl hajmi {mb} MB dan oshmasligi kerak.'**
  String chatAttachTooBig(int mb);

  /// No description provided for @chatAttachType.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi faylni yuborib bo\'lmaydi. PDF, Word, Excel, matn, rasm, audio, MP4/MOV video yoki ZIP yuboring.'**
  String get chatAttachType;

  /// No description provided for @chatAttachQuota.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar uchun joy tugadi: {quota} dan {used} band.'**
  String chatAttachQuota(String quota, String used);

  /// No description provided for @chatAttachBroken.
  ///
  /// In uz, this message translates to:
  /// **'Fayl shikastlangan, uni yuborib bo\'lmaydi.'**
  String get chatAttachBroken;

  /// No description provided for @chatAttachDownload.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab olish'**
  String get chatAttachDownload;

  /// No description provided for @chatTrayTitle.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta fayl tayyor'**
  String chatTrayTitle(int n);

  /// No description provided for @chatTrayClear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get chatTrayClear;

  /// No description provided for @chatImageOpen.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni ochish'**
  String get chatImageOpen;

  /// No description provided for @chatReply.
  ///
  /// In uz, this message translates to:
  /// **'Javob berish'**
  String get chatReply;

  /// No description provided for @chatReplyingTo.
  ///
  /// In uz, this message translates to:
  /// **'{name} ga javob'**
  String chatReplyingTo(String name);

  /// No description provided for @chatReplyCancel.
  ///
  /// In uz, this message translates to:
  /// **'Javobni bekor qilish'**
  String get chatReplyCancel;

  /// No description provided for @chatCopy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olish'**
  String get chatCopy;

  /// No description provided for @chatCopied.
  ///
  /// In uz, this message translates to:
  /// **'Matndan nusxa olindi'**
  String get chatCopied;

  /// No description provided for @chatRetrySend.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish'**
  String get chatRetrySend;

  /// No description provided for @chatDiscard.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get chatDiscard;

  /// No description provided for @chatSendFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmadi'**
  String get chatSendFailed;

  /// No description provided for @chatBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Bu xabar bloklandi.'**
  String get chatBlocked;

  /// No description provided for @chatHiddenContent.
  ///
  /// In uz, this message translates to:
  /// **'Xabar matni yashirin'**
  String get chatHiddenContent;

  /// No description provided for @chatHiddenQuote.
  ///
  /// In uz, this message translates to:
  /// **'Yashirilgan xabar'**
  String get chatHiddenQuote;

  /// No description provided for @chatUnknownSender.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchi'**
  String get chatUnknownSender;

  /// No description provided for @chatNoticeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim xabari'**
  String get chatNoticeSystem;

  /// No description provided for @chatNoticeResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get chatNoticeResult;

  /// No description provided for @chatFinished.
  ///
  /// In uz, this message translates to:
  /// **'Chat yakunlandi. Yangi xabar yuborib bo\'lmaydi'**
  String get chatFinished;

  /// No description provided for @chatReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu chat yopilgan. Tarixni o\'qish mumkin, lekin yangi xabar, fayl va qo\'ng\'iroq yo\'q'**
  String get chatReadOnly;

  /// No description provided for @chatPrivateRoom.
  ///
  /// In uz, this message translates to:
  /// **'Bu chat sizga ochiq emas'**
  String get chatPrivateRoom;

  /// No description provided for @chatWsSessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya muddati tugadi va xabar yuborilmadi. Qaytadan kiring.'**
  String get chatWsSessionExpired;

  /// No description provided for @chatWsForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu chatga xabar yuborishga ruxsatingiz yo\'q.'**
  String get chatWsForbidden;

  /// No description provided for @chatWsSendFailed.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yuborilmadi. Qayta urining.'**
  String get chatWsSendFailed;

  /// No description provided for @chatAudioCall.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo‘ng‘iroq'**
  String get chatAudioCall;

  /// No description provided for @chatVideoCall.
  ///
  /// In uz, this message translates to:
  /// **'Video qo‘ng‘iroq'**
  String get chatVideoCall;

  /// No description provided for @chatCallFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘ng‘iroqni boshlab bo‘lmadi. Qayta urining.'**
  String get chatCallFailed;

  /// No description provided for @chatIncomingCall.
  ///
  /// In uz, this message translates to:
  /// **'Kiruvchi qo‘ng‘iroq'**
  String get chatIncomingCall;

  /// No description provided for @chatCallJoin.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘shilish'**
  String get chatCallJoin;

  /// No description provided for @chatCallDismiss.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish'**
  String get chatCallDismiss;

  /// No description provided for @chatCallLineStarted.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘ng‘iroq boshlandi'**
  String get chatCallLineStarted;

  /// No description provided for @chatCallLineEnded.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘ng‘iroq yakunlandi'**
  String get chatCallLineEnded;

  /// No description provided for @chatCallOver.
  ///
  /// In uz, this message translates to:
  /// **'Qo‘ng‘iroq allaqachon yakunlangan'**
  String get chatCallOver;

  /// No description provided for @chatCallMissed.
  ///
  /// In uz, this message translates to:
  /// **'Javobsiz qo‘ng‘iroq'**
  String get chatCallMissed;

  /// No description provided for @chatCallBack.
  ///
  /// In uz, this message translates to:
  /// **'Qayta qo‘ng‘iroq'**
  String get chatCallBack;

  /// No description provided for @chatCallAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish'**
  String get chatCallAccept;

  /// No description provided for @chatCallNoAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javob berilmadi'**
  String get chatCallNoAnswer;

  /// No description provided for @chatCallMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String chatCallMinutes(int n);

  /// No description provided for @chatCallSeconds.
  ///
  /// In uz, this message translates to:
  /// **'{n} soniya'**
  String chatCallSeconds(int n);

  /// No description provided for @chatCancellationDiscussion.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish muhokamasi'**
  String get chatCancellationDiscussion;

  /// No description provided for @chatNotAvailable.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar profilingiz tasdiqlangandan keyin ochiladi.'**
  String get chatNotAvailable;

  /// No description provided for @chatRoleClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get chatRoleClient;

  /// No description provided for @chatRoleSeller.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis'**
  String get chatRoleSeller;

  /// No description provided for @chatRoleAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get chatRoleAdvokat;

  /// No description provided for @chatRoleYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get chatRoleYurist;

  /// No description provided for @chatRoleDuty.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat'**
  String get chatRoleDuty;

  /// No description provided for @chatRoleOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator'**
  String get chatRoleOperator;

  /// No description provided for @chatStatusClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get chatStatusClosed;

  /// No description provided for @chatKindUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor advokat'**
  String get chatKindUrgent;

  /// No description provided for @chatKindOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get chatKindOrder;

  /// No description provided for @chatKindCase.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar'**
  String get chatKindCase;

  /// No description provided for @chatKindOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get chatKindOther;

  /// No description provided for @chatWorkId.
  ///
  /// In uz, this message translates to:
  /// **'Ish raqami'**
  String get chatWorkId;

  /// No description provided for @chatServiceTrafficAccidentConsultation.
  ///
  /// In uz, this message translates to:
  /// **'YTH bo‘yicha konsultatsiya'**
  String get chatServiceTrafficAccidentConsultation;

  /// No description provided for @chatServiceExpressVideoConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch videokonsultatsiya'**
  String get chatServiceExpressVideoConsultation;

  /// No description provided for @chatServiceVideoConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan videokonsultatsiya'**
  String get chatServiceVideoConsultation;

  /// No description provided for @chatServiceChatConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Chat orqali konsultatsiya'**
  String get chatServiceChatConsultation;

  /// No description provided for @chatServiceSecondOpinionSingle.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — yakka advokat'**
  String get chatServiceSecondOpinionSingle;

  /// No description provided for @chatServiceSecondOpinionGroup.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — advokatlar guruhi'**
  String get chatServiceSecondOpinionGroup;

  /// No description provided for @chatServiceUrgentConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch konsultatsiya'**
  String get chatServiceUrgentConsultation;

  /// No description provided for @chatUrgentStatusOpenPool.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatda'**
  String get chatUrgentStatusOpenPool;

  /// No description provided for @chatUrgentStatusClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Olingan'**
  String get chatUrgentStatusClaimed;

  /// No description provided for @chatUrgentStatusScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan'**
  String get chatUrgentStatusScheduled;

  /// No description provided for @chatUrgentStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get chatUrgentStatusInProgress;

  /// No description provided for @chatUrgentStatusMeetingActive.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv ketyapti'**
  String get chatUrgentStatusMeetingActive;

  /// No description provided for @chatUrgentStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get chatUrgentStatusCompleted;

  /// No description provided for @chatUrgentStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get chatUrgentStatusCancelled;

  /// No description provided for @chatUrgentStatusExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tdi'**
  String get chatUrgentStatusExpired;

  /// No description provided for @chatComplete.
  ///
  /// In uz, this message translates to:
  /// **'Chatni yakunlash'**
  String get chatComplete;

  /// No description provided for @chatCompleteConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Chatni yakunlaysizmi? Yakunlangach, bu chatga yangi xabar yuborib bo‘lmaydi.'**
  String get chatCompleteConfirm;

  /// No description provided for @chatCompleteSummary.
  ///
  /// In uz, this message translates to:
  /// **'Xulosa'**
  String get chatCompleteSummary;

  /// No description provided for @chatCompleteSummaryHint.
  ///
  /// In uz, this message translates to:
  /// **'Guruh chat konsultatsiyasi yakunlandi.'**
  String get chatCompleteSummaryHint;

  /// No description provided for @chatCompleteSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlash'**
  String get chatCompleteSubmit;

  /// No description provided for @chatCompletedOk.
  ///
  /// In uz, this message translates to:
  /// **'Chat yakunlandi'**
  String get chatCompletedOk;

  /// No description provided for @chatCompleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Chatni yakunlab bo‘lmadi'**
  String get chatCompleteFailed;

  /// No description provided for @chatRateWork.
  ///
  /// In uz, this message translates to:
  /// **'Ishni baholang'**
  String get chatRateWork;

  /// No description provided for @chatRateLead.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangandan keyin 15 daqiqa ichida baho qoldirishingiz mumkin.'**
  String get chatRateLead;

  /// No description provided for @chatListEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha suhbat yo\'q'**
  String get chatListEmptyTitle;

  /// No description provided for @chatListEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat buyurtma qilib yoki mutaxassis tanlab boshlang.'**
  String get chatListEmptyText;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatni boshlang'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Bu maxfiy va himoyalangan suhbatingiz boshlanishi.'**
  String get chatEmptyText;

  /// No description provided for @chatFindSpecialist.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis topish'**
  String get chatFindSpecialist;

  /// No description provided for @chatScrollDown.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi xabarlar'**
  String get chatScrollDown;

  /// No description provided for @chatCallEndCurrentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi qo\'ng\'iroq tugaydi'**
  String get chatCallEndCurrentTitle;

  /// No description provided for @chatCallEndCurrentText.
  ///
  /// In uz, this message translates to:
  /// **'Bir vaqtda bitta qo\'ng\'iroq bo\'ladi. Yangisini boshlasangiz, davom etayotgan suhbat tugatiladi.'**
  String get chatCallEndCurrentText;

  /// No description provided for @chatCallEndCurrentConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tugatib, qo\'ng\'iroq qilish'**
  String get chatCallEndCurrentConfirm;

  /// No description provided for @chatMessageTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabar'**
  String get chatMessageTitle;

  /// No description provided for @chatCompleteSummaryHelp.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy. Xulosa mijozga natija bo\'lib qoladi.'**
  String get chatCompleteSummaryHelp;

  /// No description provided for @chatCompleteBusy.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlanmoqda…'**
  String get chatCompleteBusy;

  /// No description provided for @chatMenuPin.
  ///
  /// In uz, this message translates to:
  /// **'Qadash'**
  String get chatMenuPin;

  /// No description provided for @chatMenuUnpin.
  ///
  /// In uz, this message translates to:
  /// **'Qadashni olish'**
  String get chatMenuUnpin;

  /// No description provided for @chatMenuMute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozsiz qilish'**
  String get chatMenuMute;

  /// No description provided for @chatMenuUnmute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozni yoqish'**
  String get chatMenuUnmute;

  /// No description provided for @chatMenuRead.
  ///
  /// In uz, this message translates to:
  /// **'O\'qilgan deb belgilash'**
  String get chatMenuRead;

  /// No description provided for @chatMenuArchive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivga'**
  String get chatMenuArchive;

  /// No description provided for @chatMenuUnarchive.
  ///
  /// In uz, this message translates to:
  /// **'Arxivdan chiqarish'**
  String get chatMenuUnarchive;

  /// No description provided for @chatMenuDelete.
  ///
  /// In uz, this message translates to:
  /// **'Chatni o\'chirish'**
  String get chatMenuDelete;

  /// No description provided for @chatMenuSelect.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get chatMenuSelect;

  /// No description provided for @chatSwipeMute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozsiz'**
  String get chatSwipeMute;

  /// No description provided for @chatSwipeUnmute.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli'**
  String get chatSwipeUnmute;

  /// No description provided for @chatSwipeDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get chatSwipeDelete;

  /// No description provided for @chatSwipeArchive.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv'**
  String get chatSwipeArchive;

  /// No description provided for @chatSwipeUnarchive.
  ///
  /// In uz, this message translates to:
  /// **'Chiqarish'**
  String get chatSwipeUnarchive;

  /// No description provided for @chatSwipeRead.
  ///
  /// In uz, this message translates to:
  /// **'O\'qilgan'**
  String get chatSwipeRead;

  /// No description provided for @chatSwipePin.
  ///
  /// In uz, this message translates to:
  /// **'Qadash'**
  String get chatSwipePin;

  /// No description provided for @chatSwipeUnpin.
  ///
  /// In uz, this message translates to:
  /// **'Olish'**
  String get chatSwipeUnpin;

  /// No description provided for @chatMuteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ovozsiz qilish'**
  String get chatMuteTitle;

  /// No description provided for @chatMuteLead.
  ///
  /// In uz, this message translates to:
  /// **'Bu chatdan xabar kelsa, umumiy son ko\'paymaydi. Chat ro\'yxatda qoladi.'**
  String get chatMuteLead;

  /// No description provided for @chatMuteHour.
  ///
  /// In uz, this message translates to:
  /// **'1 soatga'**
  String get chatMuteHour;

  /// No description provided for @chatMute8h.
  ///
  /// In uz, this message translates to:
  /// **'8 soatga'**
  String get chatMute8h;

  /// No description provided for @chatMuteDay.
  ///
  /// In uz, this message translates to:
  /// **'1 kunga'**
  String get chatMuteDay;

  /// No description provided for @chatMuteForever.
  ///
  /// In uz, this message translates to:
  /// **'Doim'**
  String get chatMuteForever;

  /// No description provided for @chatMuted.
  ///
  /// In uz, this message translates to:
  /// **'Chat ovozsiz qilindi'**
  String get chatMuted;

  /// No description provided for @chatUnmuted.
  ///
  /// In uz, this message translates to:
  /// **'Chat ovozi yoqildi'**
  String get chatUnmuted;

  /// No description provided for @chatPinFull.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pi bilan 5 ta chatni qadash mumkin'**
  String get chatPinFull;

  /// No description provided for @chatArchived.
  ///
  /// In uz, this message translates to:
  /// **'Chat arxivga o\'tdi'**
  String get chatArchived;

  /// No description provided for @chatUnarchived.
  ///
  /// In uz, this message translates to:
  /// **'Chat arxivdan chiqdi'**
  String get chatUnarchived;

  /// No description provided for @chatUndo.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish'**
  String get chatUndo;

  /// No description provided for @chatArchiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv'**
  String get chatArchiveTitle;

  /// No description provided for @chatArchiveEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Arxiv bo\'sh. Chatni chapga surib yoki bosib turib arxivga o\'tkazing.'**
  String get chatArchiveEmpty;

  /// No description provided for @chatArchiveCount.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta chat'**
  String chatArchiveCount(int count);

  /// No description provided for @chatSelectedCount.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta tanlandi'**
  String chatSelectedCount(int count);

  /// No description provided for @chatSelectDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get chatSelectDone;

  /// No description provided for @chatMarkedRead.
  ///
  /// In uz, this message translates to:
  /// **'O\'qilgan deb belgilandi'**
  String get chatMarkedRead;

  /// No description provided for @chatMenuDeleteForMe.
  ///
  /// In uz, this message translates to:
  /// **'Faqat o\'zimda o\'chirish'**
  String get chatMenuDeleteForMe;

  /// No description provided for @chatDeleteMineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabarni o\'chirasizmi?'**
  String get chatDeleteMineTitle;

  /// No description provided for @chatDeleteMineLead.
  ///
  /// In uz, this message translates to:
  /// **'Xabar faqat shu telefonda yashiriladi. Suhbatdosh uni ko\'rishda davom etadi.'**
  String get chatDeleteMineLead;

  /// No description provided for @chatMessageDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Xabar o\'chirildi'**
  String get chatMessageDeleted;

  /// No description provided for @chatVoiceSlideCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish uchun suring'**
  String get chatVoiceSlideCancel;

  /// No description provided for @chatVoiceHoldHint.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar uchun tugmani bosib turing'**
  String get chatVoiceHoldHint;

  /// No description provided for @chatMenuForward.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa chatga yuborish'**
  String get chatMenuForward;

  /// No description provided for @chatMenuPinMessage.
  ///
  /// In uz, this message translates to:
  /// **'Xabarni qadash'**
  String get chatMenuPinMessage;

  /// No description provided for @chatMenuUnpinMessage.
  ///
  /// In uz, this message translates to:
  /// **'Qadashni olish'**
  String get chatMenuUnpinMessage;

  /// No description provided for @chatPinnedMessage.
  ///
  /// In uz, this message translates to:
  /// **'Qadalgan xabar'**
  String get chatPinnedMessage;

  /// No description provided for @chatForwardTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi chatga yuborasiz?'**
  String get chatForwardTitle;

  /// No description provided for @chatForwarded.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yuborildi'**
  String get chatForwarded;

  /// No description provided for @chatForwardOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochish'**
  String get chatForwardOpen;

  /// No description provided for @chatForwardNone.
  ///
  /// In uz, this message translates to:
  /// **'Faqat matnli xabarlarni yuborish mumkin'**
  String get chatForwardNone;

  /// No description provided for @chatForwardNoRooms.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish uchun boshqa ochiq chat yo\'q'**
  String get chatForwardNoRooms;

  /// No description provided for @chatSelectedMessages.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta xabar'**
  String chatSelectedMessages(int count);

  /// No description provided for @chatDeleteMineTitleMany.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta xabarni o\'chirasizmi?'**
  String chatDeleteMineTitleMany(int count);

  /// No description provided for @chatEdited.
  ///
  /// In uz, this message translates to:
  /// **'tahrirlangan'**
  String get chatEdited;

  /// No description provided for @chatMessageDeletedPlaceholder.
  ///
  /// In uz, this message translates to:
  /// **'Xabar o\'chirildi'**
  String get chatMessageDeletedPlaceholder;

  /// No description provided for @chatMenuEdit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get chatMenuEdit;

  /// No description provided for @chatMenuDelete2.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get chatMenuDelete2;

  /// No description provided for @chatDeleteForEveryone.
  ///
  /// In uz, this message translates to:
  /// **'Hamma uchun o\'chirish'**
  String get chatDeleteForEveryone;

  /// No description provided for @chatDeleteForMe.
  ///
  /// In uz, this message translates to:
  /// **'Faqat o\'zimda o\'chirish'**
  String get chatDeleteForMe;

  /// No description provided for @chatDeleteChooseLead.
  ///
  /// In uz, this message translates to:
  /// **'«Hamma uchun» — suhbatdosh ham ko\'rmaydi. «Faqat o\'zimda» — sizning qurilmalaringizda yashiriladi.'**
  String get chatDeleteChooseLead;

  /// No description provided for @chatEditing.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get chatEditing;

  /// No description provided for @chatEditSaved.
  ///
  /// In uz, this message translates to:
  /// **'Xabar tahrirlandi'**
  String get chatEditSaved;

  /// No description provided for @chatEditFailed.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlab bo\'lmadi'**
  String get chatEditFailed;

  /// No description provided for @chatDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirib bo\'lmadi'**
  String get chatDeleteFailed;

  /// No description provided for @chatTyping.
  ///
  /// In uz, this message translates to:
  /// **'yozmoqda…'**
  String get chatTyping;

  /// No description provided for @chatTypingNamed.
  ///
  /// In uz, this message translates to:
  /// **'{name} yozmoqda…'**
  String chatTypingNamed(String name);

  /// No description provided for @chatPresenceOnline.
  ///
  /// In uz, this message translates to:
  /// **'onlayn'**
  String get chatPresenceOnline;

  /// No description provided for @chatPresenceSeenAt.
  ///
  /// In uz, this message translates to:
  /// **'oxirgi marta {time}'**
  String chatPresenceSeenAt(String time);

  /// No description provided for @chatPresenceSeenYesterday.
  ///
  /// In uz, this message translates to:
  /// **'oxirgi marta kecha {time}'**
  String chatPresenceSeenYesterday(String time);

  /// No description provided for @chatPresenceRecently.
  ///
  /// In uz, this message translates to:
  /// **'yaqinda bo\'lgan'**
  String get chatPresenceRecently;

  /// No description provided for @chatPresenceThisWeek.
  ///
  /// In uz, this message translates to:
  /// **'shu hafta bo\'lgan'**
  String get chatPresenceThisWeek;

  /// No description provided for @chatPresenceLongAgo.
  ///
  /// In uz, this message translates to:
  /// **'ancha oldin bo\'lgan'**
  String get chatPresenceLongAgo;

  /// No description provided for @chatAiSuggest.
  ///
  /// In uz, this message translates to:
  /// **'TH AI javob variantlari'**
  String get chatAiSuggest;

  /// No description provided for @chatAiSuggestLoading.
  ///
  /// In uz, this message translates to:
  /// **'TH AI javob variantlarini tayyorlamoqda…'**
  String get chatAiSuggestLoading;

  /// No description provided for @chatAiSuggestHint.
  ///
  /// In uz, this message translates to:
  /// **'Variantni tanlang — u yozish maydoniga tushadi, tahrirlab yuborasiz.'**
  String get chatAiSuggestHint;

  /// No description provided for @chatAiSuggestClose.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get chatAiSuggestClose;

  /// No description provided for @chatAttachRecents.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggilar'**
  String get chatAttachRecents;

  /// No description provided for @chatAttachGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereya'**
  String get chatAttachGallery;

  /// No description provided for @chatAttachFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl'**
  String get chatAttachFile;

  /// No description provided for @chatAttachScanShort.
  ///
  /// In uz, this message translates to:
  /// **'Skaner'**
  String get chatAttachScanShort;

  /// No description provided for @chatAttachAskDoc.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rash'**
  String get chatAttachAskDoc;

  /// No description provided for @chatAttachSendN.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish · {n}'**
  String chatAttachSendN(int n);

  /// No description provided for @chatAttachNoAccessTitle.
  ///
  /// In uz, this message translates to:
  /// **'Galereyaga ruxsat berilmagan'**
  String get chatAttachNoAccessTitle;

  /// No description provided for @chatAttachNoAccessText.
  ///
  /// In uz, this message translates to:
  /// **'Rasm yuborish uchun Sozlamalarda galereyaga ruxsat bering.'**
  String get chatAttachNoAccessText;

  /// No description provided for @chatAttachOpenGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereyani ochish'**
  String get chatAttachOpenGallery;

  /// No description provided for @chatAttachMorePhotos.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa rasmlarni tanlash'**
  String get chatAttachMorePhotos;

  /// No description provided for @chatAttachEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Galereyada rasm yo\'q'**
  String get chatAttachEmpty;

  /// No description provided for @chatAttachLimit.
  ///
  /// In uz, this message translates to:
  /// **'Bir yuborishda ko\'pi bilan {n} ta'**
  String chatAttachLimit(int n);

  /// No description provided for @chatAttachSelected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan'**
  String get chatAttachSelected;

  /// No description provided for @chatProfileOpen.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatdosh haqida'**
  String get chatProfileOpen;

  /// No description provided for @chatProfileCall.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq'**
  String get chatProfileCall;

  /// No description provided for @chatProfileVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get chatProfileVideo;

  /// No description provided for @chatProfileMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana'**
  String get chatProfileMore;

  /// No description provided for @chatProfileRole.
  ///
  /// In uz, this message translates to:
  /// **'Kim'**
  String get chatProfileRole;

  /// No description provided for @chatProfileOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get chatProfileOrder;

  /// No description provided for @chatProfileRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get chatProfileRequest;

  /// No description provided for @chatProfileSecurity.
  ///
  /// In uz, this message translates to:
  /// **'Xavfsizlik'**
  String get chatProfileSecurity;

  /// No description provided for @chatProfileSecuredNote.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqam va havolalar chatda yuborilmaydi'**
  String get chatProfileSecuredNote;

  /// No description provided for @chatProfileFinished.
  ///
  /// In uz, this message translates to:
  /// **'Chat yakunlangan'**
  String get chatProfileFinished;

  /// No description provided for @chatProfileLawyerPage.
  ///
  /// In uz, this message translates to:
  /// **'Profilni ko\'rish'**
  String get chatProfileLawyerPage;

  /// No description provided for @chatProfileClientCard.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz kartasi'**
  String get chatProfileClientCard;

  /// No description provided for @chatProfileMembers.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilar'**
  String get chatProfileMembers;

  /// No description provided for @chatProfileYouTag.
  ///
  /// In uz, this message translates to:
  /// **'siz'**
  String get chatProfileYouTag;

  /// No description provided for @chatSharedMedia.
  ///
  /// In uz, this message translates to:
  /// **'Media'**
  String get chatSharedMedia;

  /// No description provided for @chatSharedFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar'**
  String get chatSharedFiles;

  /// No description provided for @chatSharedVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli'**
  String get chatSharedVoice;

  /// No description provided for @chatSharedEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu chatda hali rasm, fayl yoki ovozli xabar yo\'q'**
  String get chatSharedEmpty;

  /// No description provided for @chatSearchInChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatdan qidirish'**
  String get chatSearchInChat;

  /// No description provided for @chatSearchCount.
  ///
  /// In uz, this message translates to:
  /// **'{index} / {count}'**
  String chatSearchCount(int index, int count);

  /// No description provided for @chatSearchNone.
  ///
  /// In uz, this message translates to:
  /// **'Topilmadi'**
  String get chatSearchNone;

  /// No description provided for @chatSearchOlder.
  ///
  /// In uz, this message translates to:
  /// **'Eskiroq'**
  String get chatSearchOlder;

  /// No description provided for @chatSearchNewer.
  ///
  /// In uz, this message translates to:
  /// **'Yangiroq'**
  String get chatSearchNewer;

  /// No description provided for @chatProfileCase.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get chatProfileCase;

  /// No description provided for @chatToolsCamera.
  ///
  /// In uz, this message translates to:
  /// **'Kamera'**
  String get chatToolsCamera;

  /// No description provided for @chatToolsScan.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni skanerlash'**
  String get chatToolsScan;

  /// No description provided for @chatToolsScanFile.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat skani'**
  String get chatToolsScanFile;

  /// No description provided for @chatToolsCameraDeniedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga ruxsat yo\'q'**
  String get chatToolsCameraDeniedTitle;

  /// No description provided for @chatToolsCameraDeniedText.
  ///
  /// In uz, this message translates to:
  /// **'Suratga olish uchun telefon sozlamalarida Tezkor Himoya ilovasiga kamera ruxsatini bering.'**
  String get chatToolsCameraDeniedText;

  /// No description provided for @chatToolsNoCamera.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda kamera topilmadi'**
  String get chatToolsNoCamera;

  /// No description provided for @chatToolsMenu.
  ///
  /// In uz, this message translates to:
  /// **'Chat amallari'**
  String get chatToolsMenu;

  /// No description provided for @chatToolsAutoDelete.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik o\'chirish'**
  String get chatToolsAutoDelete;

  /// No description provided for @chatToolsTtlOff.
  ///
  /// In uz, this message translates to:
  /// **'O\'chiq'**
  String get chatToolsTtlOff;

  /// No description provided for @chatToolsTtl24h.
  ///
  /// In uz, this message translates to:
  /// **'24 soat'**
  String get chatToolsTtl24h;

  /// No description provided for @chatToolsTtl7d.
  ///
  /// In uz, this message translates to:
  /// **'7 kun'**
  String get chatToolsTtl7d;

  /// No description provided for @chatToolsTtl30d.
  ///
  /// In uz, this message translates to:
  /// **'30 kun'**
  String get chatToolsTtl30d;

  /// No description provided for @chatToolsTtlOffDone.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik o\'chirish o\'chirildi'**
  String get chatToolsTtlOffDone;

  /// No description provided for @chatToolsTtl24hDone.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar 24 soatdan keyin o\'chadi'**
  String get chatToolsTtl24hDone;

  /// No description provided for @chatToolsTtl7dDone.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar 7 kundan keyin o\'chadi'**
  String get chatToolsTtl7dDone;

  /// No description provided for @chatToolsTtl30dDone.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar 30 kundan keyin o\'chadi'**
  String get chatToolsTtl30dDone;

  /// No description provided for @chatToolsSettingsFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sozlama saqlanmadi'**
  String get chatToolsSettingsFailed;

  /// No description provided for @chatToolsDelete.
  ///
  /// In uz, this message translates to:
  /// **'Chatni o\'chirish'**
  String get chatToolsDelete;

  /// No description provided for @chatToolsDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Chatni o\'chirasizmi?'**
  String get chatToolsDeleteTitle;

  /// No description provided for @chatToolsDeleteText.
  ///
  /// In uz, this message translates to:
  /// **'Chat ro\'yxatingizdan olib tashlanadi. Xabarlar 30 kun arxivda saqlanadi.'**
  String get chatToolsDeleteText;

  /// No description provided for @chatToolsDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Chat o\'chirildi'**
  String get chatToolsDeleted;

  /// No description provided for @chatToolsDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Chatni o\'chirib bo\'lmadi'**
  String get chatToolsDeleteFailed;

  /// No description provided for @chatToolsNewMessages.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta yangi'**
  String chatToolsNewMessages(int count);

  /// No description provided for @chatToolsQuoteOpen.
  ///
  /// In uz, this message translates to:
  /// **'Asl xabarga o\'tish'**
  String get chatToolsQuoteOpen;

  /// No description provided for @chatToolsQuoteMissing.
  ///
  /// In uz, this message translates to:
  /// **'Asl xabar topilmadi. U o\'chirilgan bo\'lishi mumkin'**
  String get chatToolsQuoteMissing;

  /// No description provided for @commonAppName.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya'**
  String get commonAppName;

  /// No description provided for @commonRetry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get commonConfirm;

  /// No description provided for @commonSave.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get commonClose;

  /// No description provided for @commonBack.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get commonBack;

  /// No description provided for @commonNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi'**
  String get commonNext;

  /// No description provided for @commonDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get commonDone;

  /// No description provided for @commonContinue.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get commonContinue;

  /// No description provided for @commonSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get commonSend;

  /// No description provided for @commonDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get commonAdd;

  /// No description provided for @commonSearch.
  ///
  /// In uz, this message translates to:
  /// **'Qidirish'**
  String get commonSearch;

  /// No description provided for @commonFilter.
  ///
  /// In uz, this message translates to:
  /// **'Filtr'**
  String get commonFilter;

  /// No description provided for @commonApply.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llash'**
  String get commonApply;

  /// No description provided for @commonReset.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get commonReset;

  /// No description provided for @commonAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get commonAll;

  /// No description provided for @commonYes.
  ///
  /// In uz, this message translates to:
  /// **'Ha'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get commonNo;

  /// No description provided for @commonOk.
  ///
  /// In uz, this message translates to:
  /// **'Yaxshi'**
  String get commonOk;

  /// No description provided for @commonLoading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda…'**
  String get commonLoading;

  /// No description provided for @commonLoadMore.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'proq yuklash'**
  String get commonLoadMore;

  /// No description provided for @commonEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hech narsa topilmadi'**
  String get commonEmpty;

  /// No description provided for @commonNone.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get commonNone;

  /// No description provided for @commonUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Nomsiz'**
  String get commonUntitled;

  /// No description provided for @commonRequired.
  ///
  /// In uz, this message translates to:
  /// **'Bu maydonni to\'ldiring'**
  String get commonRequired;

  /// No description provided for @commonComingSoon.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat tez orada ishga tushadi.'**
  String get commonComingSoon;

  /// No description provided for @commonCopy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olish'**
  String get commonCopy;

  /// No description provided for @commonCopied.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olindi'**
  String get commonCopied;

  /// No description provided for @commonDetails.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil'**
  String get commonDetails;

  /// No description provided for @commonOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochish'**
  String get commonOpen;

  /// No description provided for @commonDownload.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab olish'**
  String get commonDownload;

  /// No description provided for @commonAttachFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl biriktirish'**
  String get commonAttachFile;

  /// No description provided for @commonFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl'**
  String get commonFile;

  /// No description provided for @commonPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqami'**
  String get commonPhone;

  /// No description provided for @commonPassword.
  ///
  /// In uz, this message translates to:
  /// **'Parol'**
  String get commonPassword;

  /// No description provided for @commonPhoneInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqamini to\'liq kiriting (9 ta raqam)'**
  String get commonPhoneInvalid;

  /// No description provided for @commonPasswordTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Parol kamida 8 belgidan iborat bo\'lsin'**
  String get commonPasswordTooShort;

  /// No description provided for @commonOffline.
  ///
  /// In uz, this message translates to:
  /// **'Telefoningiz internetga ulanmagan. Wi-Fi yoki mobil internetni yoqing va qayta urinib ko\'ring.'**
  String get commonOffline;

  /// No description provided for @commonOfflineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Internet aloqasi yo\'q'**
  String get commonOfflineTitle;

  /// No description provided for @commonServerError.
  ///
  /// In uz, this message translates to:
  /// **'Xatolik yuz berdi. Qayta urinib ko\'ring.'**
  String get commonServerError;

  /// No description provided for @commonServiceUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat vaqtincha ishlamayapti. Birozdan keyin qayta urinib ko\'ring.'**
  String get commonServiceUnavailable;

  /// No description provided for @commonRateLimited.
  ///
  /// In uz, this message translates to:
  /// **'Juda ko\'p urinish. Bir ozdan so\'ng qayta urining.'**
  String get commonRateLimited;

  /// No description provided for @commonForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu amal uchun ruxsat yo\'q.'**
  String get commonForbidden;

  /// No description provided for @commonNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot topilmadi.'**
  String get commonNotFound;

  /// No description provided for @commonConflict.
  ///
  /// In uz, this message translates to:
  /// **'Holat o\'zgargan, ma\'lumot yangilandi.'**
  String get commonConflict;

  /// No description provided for @commonLoginRequired.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish uchun tizimga kiring.'**
  String get commonLoginRequired;

  /// No description provided for @commonFileTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl ruxsat etilgan hajmdan katta.'**
  String get commonFileTooBig;

  /// No description provided for @commonUnsupportedFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl turi qo\'llab-quvvatlanmaydi yoki fayl buzilgan.'**
  String get commonUnsupportedFile;

  /// No description provided for @commonContactBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Platformadan tashqarida bog\'lanish ma\'lumotini yozish mumkin emas. Muloqotni tizim ichida davom ettiring.'**
  String get commonContactBlocked;

  /// No description provided for @commonRequestId.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov ID: {id}'**
  String commonRequestId(String id);

  /// No description provided for @commonAccessChanged.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsatlaringiz o\'zgardi. Endi foydalana olmaydigan amallar yashirildi.'**
  String get commonAccessChanged;

  /// No description provided for @commonPageClosed.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'lim hisobingiz uchun yopilgan.'**
  String get commonPageClosed;

  /// No description provided for @commonSessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Uzoq vaqt faollik bo\'lmagani uchun sessiya tugadi. Qaytadan kiring.'**
  String get commonSessionExpired;

  /// No description provided for @commonOtpChannelUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodini yuborib bo\'lmadi: tanlangan usul vaqtincha ishlamayapti. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get commonOtpChannelUnavailable;

  /// No description provided for @commonFeatureUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat hisobingizda hozircha yoqilmagan.'**
  String get commonFeatureUnavailable;

  /// No description provided for @commonWaitSeconds.
  ///
  /// In uz, this message translates to:
  /// **'{seconds} soniyadan keyin qayta urining'**
  String commonWaitSeconds(int seconds);

  /// No description provided for @commonOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib bo\'lmadi.'**
  String get commonOpenFailed;

  /// No description provided for @commonLinkFailed.
  ///
  /// In uz, this message translates to:
  /// **'Havolani ochib bo\'lmadi.'**
  String get commonLinkFailed;

  /// No description provided for @commonDiscardTitle.
  ///
  /// In uz, this message translates to:
  /// **'O\'zgarishlar saqlanmasinmi?'**
  String get commonDiscardTitle;

  /// No description provided for @commonDiscardText.
  ///
  /// In uz, this message translates to:
  /// **'Kiritgan ma\'lumotlaringiz saqlanmaydi.'**
  String get commonDiscardText;

  /// No description provided for @commonDiscardConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Saqlamasdan yopish'**
  String get commonDiscardConfirm;

  /// No description provided for @commonDiscardCancel.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get commonDiscardCancel;

  /// No description provided for @commonVerified.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get commonVerified;

  /// No description provided for @commonStatusActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get commonStatusActive;

  /// No description provided for @commonStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get commonStatusCompleted;

  /// No description provided for @commonStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get commonStatusCancelled;

  /// No description provided for @commonStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get commonStatusPending;

  /// No description provided for @commonErrCategoryNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu kategoriya endi mavjud emas. Boshqasini tanlang.'**
  String get commonErrCategoryNotFound;

  /// No description provided for @commonErrSubcategoryNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu subkategoriya endi mavjud emas. Boshqasini tanlang.'**
  String get commonErrSubcategoryNotFound;

  /// No description provided for @commonErrSubcategoryMismatch.
  ///
  /// In uz, this message translates to:
  /// **'Bu subkategoriya boshqa kategoriyaga tegishli. Subkategoriyani qaytadan tanlang.'**
  String get commonErrSubcategoryMismatch;

  /// No description provided for @commonErrExperienceDatesInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Tugash sanasi boshlanish sanasidan oldin bo\'lishi mumkin emas.'**
  String get commonErrExperienceDatesInvalid;

  /// No description provided for @commonErrExperienceFutureDate.
  ///
  /// In uz, this message translates to:
  /// **'Sana kelajakda bo\'lishi mumkin emas.'**
  String get commonErrExperienceFutureDate;

  /// No description provided for @commonErrEvidenceTooLarge.
  ///
  /// In uz, this message translates to:
  /// **'Fayl 20 MB dan katta. Kichikroq fayl tanlang.'**
  String get commonErrEvidenceTooLarge;

  /// No description provided for @commonErrEvidenceType.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi fayl qabul qilinmaydi. PDF, JPEG, PNG, WebP, DOC yoki DOCX yuklang.'**
  String get commonErrEvidenceType;

  /// No description provided for @commonUseWebTitle.
  ///
  /// In uz, this message translates to:
  /// **'Veb-saytdan foydalaning'**
  String get commonUseWebTitle;

  /// No description provided for @commonLanguageUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get commonLanguageUz;

  /// No description provided for @commonLanguageRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get commonLanguageRu;

  /// No description provided for @commonLanguageEn.
  ///
  /// In uz, this message translates to:
  /// **'English'**
  String get commonLanguageEn;

  /// No description provided for @commonLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Ilova tili'**
  String get commonLanguage;

  /// No description provided for @commonMenu.
  ///
  /// In uz, this message translates to:
  /// **'Menyu'**
  String get commonMenu;

  /// No description provided for @commonSupport.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get commonSupport;

  /// No description provided for @commonUserId.
  ///
  /// In uz, this message translates to:
  /// **'ID {id}'**
  String commonUserId(String id);

  /// No description provided for @commonMenuDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyorlash'**
  String get commonMenuDocuments;

  /// No description provided for @commonMenuServicesGroup.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get commonMenuServicesGroup;

  /// No description provided for @commonMenuAccountGroup.
  ///
  /// In uz, this message translates to:
  /// **'Hisob'**
  String get commonMenuAccountGroup;

  /// No description provided for @commonMenuHelpGroup.
  ///
  /// In uz, this message translates to:
  /// **'Yordam va hujjatlar'**
  String get commonMenuHelpGroup;

  /// No description provided for @commonAppVersion.
  ///
  /// In uz, this message translates to:
  /// **'Versiya {version}'**
  String commonAppVersion(String version);

  /// No description provided for @commonErrPeopleSearchClosed.
  ///
  /// In uz, this message translates to:
  /// **'Odam qidirish hisobingiz uchun yopiq.'**
  String get commonErrPeopleSearchClosed;

  /// No description provided for @commonErrCallNeedsActiveOrder.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq va uchrashuv faqat faol buyurtma chatida ochiladi. Ularda faqat shu buyurtma mijozi qatnashadi.'**
  String get commonErrCallNeedsActiveOrder;

  /// No description provided for @commonErrInviteOrderClientOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu buyurtma mijozini taklif qilish mumkin.'**
  String get commonErrInviteOrderClientOnly;

  /// No description provided for @commonErrRegionInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Viloyatni ro\'yxatdan qayta tanlang.'**
  String get commonErrRegionInvalid;

  /// No description provided for @commonImageEditDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get commonImageEditDone;

  /// No description provided for @commonImageEditUndo.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get commonImageEditUndo;

  /// No description provided for @commonImageEditRedo.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish'**
  String get commonImageEditRedo;

  /// No description provided for @commonImageEditCrop.
  ///
  /// In uz, this message translates to:
  /// **'Kesish'**
  String get commonImageEditCrop;

  /// No description provided for @commonImageEditRotate.
  ///
  /// In uz, this message translates to:
  /// **'Burish'**
  String get commonImageEditRotate;

  /// No description provided for @commonImageEditDraw.
  ///
  /// In uz, this message translates to:
  /// **'Chizish'**
  String get commonImageEditDraw;

  /// No description provided for @commonImageEditRedact.
  ///
  /// In uz, this message translates to:
  /// **'Yashirish'**
  String get commonImageEditRedact;

  /// No description provided for @commonImageEditFailed.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni tahrirlab bo\'lmadi'**
  String get commonImageEditFailed;

  /// No description provided for @commonImageEditAction.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get commonImageEditAction;

  /// No description provided for @commonProAiApproval.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat tasdiqlangan advokat va yuristlar uchun.'**
  String get commonProAiApproval;

  /// No description provided for @commonProAiReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Chat yakunlangan. Yangi variant tayyorlanmaydi.'**
  String get commonProAiReadOnly;

  /// No description provided for @commonProAiMessage.
  ///
  /// In uz, this message translates to:
  /// **'Bu xabar uchun variant tayyorlab bo\'lmaydi.'**
  String get commonProAiMessage;

  /// No description provided for @commonProAiOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma topilmadi.'**
  String get commonProAiOrder;

  /// No description provided for @commonProAiInvalid.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovni bajarib bo\'lmadi. Ilovani yangilab ko\'ring.'**
  String get commonProAiInvalid;

  /// No description provided for @commonProAiFailed.
  ///
  /// In uz, this message translates to:
  /// **'TH AI hozir javob bermadi. Qayta urinib ko\'ring.'**
  String get commonProAiFailed;

  /// No description provided for @commonProcessing.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get commonProcessing;

  /// No description provided for @commonDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muvaffaqiyatli!'**
  String get commonDoneTitle;

  /// No description provided for @commonDoneNice.
  ///
  /// In uz, this message translates to:
  /// **'Ajoyib!'**
  String get commonDoneNice;

  /// No description provided for @coreKitReadMore.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil'**
  String get coreKitReadMore;

  /// No description provided for @coreKitReadLess.
  ///
  /// In uz, this message translates to:
  /// **'Yig\'ish'**
  String get coreKitReadLess;

  /// No description provided for @coreKitNowAt.
  ///
  /// In uz, this message translates to:
  /// **'hozir {time}'**
  String coreKitNowAt(String time);

  /// No description provided for @coreKitStepDone.
  ///
  /// In uz, this message translates to:
  /// **'bajarildi'**
  String get coreKitStepDone;

  /// No description provided for @coreKitStepCurrent.
  ///
  /// In uz, this message translates to:
  /// **'hozirgi qadam'**
  String get coreKitStepCurrent;

  /// No description provided for @coreKitHour.
  ///
  /// In uz, this message translates to:
  /// **'Soat'**
  String get coreKitHour;

  /// No description provided for @coreKitMinute.
  ///
  /// In uz, this message translates to:
  /// **'Daqiqa'**
  String get coreKitMinute;

  /// No description provided for @coreKitDay.
  ///
  /// In uz, this message translates to:
  /// **'Kun'**
  String get coreKitDay;

  /// No description provided for @coreKitMonth.
  ///
  /// In uz, this message translates to:
  /// **'Oy'**
  String get coreKitMonth;

  /// No description provided for @coreKitYear.
  ///
  /// In uz, this message translates to:
  /// **'Yil'**
  String get coreKitYear;

  /// No description provided for @coreKitMonths.
  ///
  /// In uz, this message translates to:
  /// **'Yanvar,Fevral,Mart,Aprel,May,Iyun,Iyul,Avgust,Sentabr,Oktabr,Noyabr,Dekabr'**
  String get coreKitMonths;

  /// No description provided for @docFilesPdf.
  ///
  /// In uz, this message translates to:
  /// **'PDF'**
  String get docFilesPdf;

  /// No description provided for @docFilesWord.
  ///
  /// In uz, this message translates to:
  /// **'Word hujjati'**
  String get docFilesWord;

  /// No description provided for @docFilesUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get docFilesUntitled;

  /// No description provided for @docFilesShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get docFilesShare;

  /// No description provided for @docFilesShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish oynasini ochib bo\'lmadi.'**
  String get docFilesShareFailed;

  /// No description provided for @docFiltersCategory.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish'**
  String get docFiltersCategory;

  /// No description provided for @docFiltersValue.
  ///
  /// In uz, this message translates to:
  /// **'{name}: {value}'**
  String docFiltersValue(String name, String value);

  /// No description provided for @docRequestsAsk.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rash'**
  String get docRequestsAsk;

  /// No description provided for @docRequestsAskTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozdan hujjat so\'rash'**
  String get docRequestsAskTitle;

  /// No description provided for @docRequestsAskLead.
  ///
  /// In uz, this message translates to:
  /// **'{name} ilovada xabar oladi va hujjatni skanerlab yoki fayl qilib yuboradi.'**
  String docRequestsAskLead(String name);

  /// No description provided for @docRequestsClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get docRequestsClient;

  /// No description provided for @docRequestsWhich.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi hujjat kerak?'**
  String get docRequestsWhich;

  /// No description provided for @docRequestsPresetPassport.
  ///
  /// In uz, this message translates to:
  /// **'Pasport nusxasi'**
  String get docRequestsPresetPassport;

  /// No description provided for @docRequestsPresetLease.
  ///
  /// In uz, this message translates to:
  /// **'Ijara shartnomasi'**
  String get docRequestsPresetLease;

  /// No description provided for @docRequestsPresetEmployment.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat shartnomasi'**
  String get docRequestsPresetEmployment;

  /// No description provided for @docRequestsPresetCourt.
  ///
  /// In uz, this message translates to:
  /// **'Sud qarori'**
  String get docRequestsPresetCourt;

  /// No description provided for @docRequestsPresetOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa hujjat'**
  String get docRequestsPresetOther;

  /// No description provided for @docRequestsTitleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat nomi'**
  String get docRequestsTitleLabel;

  /// No description provided for @docRequestsTitleHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: nikoh guvohnomasi'**
  String get docRequestsTitleHint;

  /// No description provided for @docRequestsTitleRequired.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat nomini yozing'**
  String get docRequestsTitleRequired;

  /// No description provided for @docRequestsNoteLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get docRequestsNoteLabel;

  /// No description provided for @docRequestsNoteHelper.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy. Mijoz uni so\'rov bilan birga ko\'radi.'**
  String get docRequestsNoteHelper;

  /// No description provided for @docRequestsNoteHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: ikkala tomoni ham aniq ko\'rinsin'**
  String get docRequestsNoteHint;

  /// No description provided for @docRequestsAlreadyAsked.
  ///
  /// In uz, this message translates to:
  /// **'Bu hujjat so\'ralgan, mijoz hali yubormagan'**
  String get docRequestsAlreadyAsked;

  /// No description provided for @docRequestsAskAgain.
  ///
  /// In uz, this message translates to:
  /// **'Yana so\'rash'**
  String get docRequestsAskAgain;

  /// No description provided for @docRequestsSend.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborish'**
  String get docRequestsSend;

  /// No description provided for @docRequestsSent.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborildi'**
  String get docRequestsSent;

  /// No description provided for @docRequestsSentLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz hujjatni yuborgach, shu yerda «Yuborildi» bo\'ladi.'**
  String get docRequestsSentLead;

  /// No description provided for @docRequestsSectionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozdan hujjatlar'**
  String get docRequestsSectionTitle;

  /// No description provided for @docRequestsSectionEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Pasport, shartnoma kabi hujjatni mijozdan shu yerda so\'rang.'**
  String get docRequestsSectionEmpty;

  /// No description provided for @docRequestsSectionNone.
  ///
  /// In uz, this message translates to:
  /// **'Hali so\'ralmagan'**
  String get docRequestsSectionNone;

  /// No description provided for @docRequestsSummaryWaiting.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta kutilmoqda'**
  String docRequestsSummaryWaiting(int count);

  /// No description provided for @docRequestsSummarySent.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta yuborildi'**
  String docRequestsSummarySent(int count);

  /// No description provided for @docRequestsAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get docRequestsAll;

  /// No description provided for @docRequestsSellerMenu.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlardan hujjatlar'**
  String get docRequestsSellerMenu;

  /// No description provided for @docRequestsFilterPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get docRequestsFilterPending;

  /// No description provided for @docRequestsFilterSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan'**
  String get docRequestsFilterSent;

  /// No description provided for @docRequestsFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get docRequestsFilterAll;

  /// No description provided for @docRequestsNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi so\'rov'**
  String get docRequestsNew;

  /// No description provided for @docRequestsPickClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijozni tanlang'**
  String get docRequestsPickClient;

  /// No description provided for @docRequestsNoClients.
  ///
  /// In uz, this message translates to:
  /// **'Hali mijozlaringiz yo\'q. Hujjatni buyurtma sahifasidan so\'rang'**
  String get docRequestsNoClients;

  /// No description provided for @docRequestsClientUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu mijozga so\'rov yuborib bo\'lmaydi'**
  String get docRequestsClientUnavailable;

  /// No description provided for @docRequestsSellerEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Mijozdan so\'ragan hujjatlaringiz shu yerda ko\'rinadi'**
  String get docRequestsSellerEmpty;

  /// No description provided for @docRequestsSellerEmptyTab.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda hozircha hujjat yo\'q'**
  String get docRequestsSellerEmptyTab;

  /// No description provided for @docRequestsWaitingClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz yuborishi kutilmoqda'**
  String get docRequestsWaitingClient;

  /// No description provided for @docRequestsStepRequested.
  ///
  /// In uz, this message translates to:
  /// **'So\'raldi'**
  String get docRequestsStepRequested;

  /// No description provided for @docRequestsStepSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi'**
  String get docRequestsStepSent;

  /// No description provided for @docRequestsStepWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get docRequestsStepWaiting;

  /// No description provided for @docRequestsAskedAt.
  ///
  /// In uz, this message translates to:
  /// **'So\'raldi: {date}'**
  String docRequestsAskedAt(String date);

  /// No description provided for @docRequestsStatusA11y.
  ///
  /// In uz, this message translates to:
  /// **'Holat: {status}'**
  String docRequestsStatusA11y(String status);

  /// No description provided for @docRequestsFrom.
  ///
  /// In uz, this message translates to:
  /// **'{name} so\'radi'**
  String docRequestsFrom(String name);

  /// No description provided for @docRequestsFromYourLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Advokatingiz so\'radi'**
  String get docRequestsFromYourLawyer;

  /// No description provided for @docRequestsNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get docRequestsNote;

  /// No description provided for @docRequestsClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get docRequestsClosed;

  /// No description provided for @docRequestsMenu.
  ///
  /// In uz, this message translates to:
  /// **'So\'ralgan hujjatlar'**
  String get docRequestsMenu;

  /// No description provided for @docRequestsToSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish kerak'**
  String get docRequestsToSend;

  /// No description provided for @docRequestsSentSection.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilganlar'**
  String get docRequestsSentSection;

  /// No description provided for @docRequestsClosedSection.
  ///
  /// In uz, this message translates to:
  /// **'Yopilganlar'**
  String get docRequestsClosedSection;

  /// No description provided for @docRequestsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'ralgan hujjat yo\'q'**
  String get docRequestsEmptyTitle;

  /// No description provided for @docRequestsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Advokat yoki yurist sizdan hujjat so\'rasa, shu yerda ko\'rinadi.'**
  String get docRequestsEmptyText;

  /// No description provided for @docRequestsUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat hozircha ishlamayapti. Keyinroq urinib ko\'ring.'**
  String get docRequestsUnavailable;

  /// No description provided for @docRequestsUpload.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni yuklash'**
  String get docRequestsUpload;

  /// No description provided for @docRequestsHow.
  ///
  /// In uz, this message translates to:
  /// **'Qanday yuborasiz?'**
  String get docRequestsHow;

  /// No description provided for @docRequestsSourceScan.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlash'**
  String get docRequestsSourceScan;

  /// No description provided for @docRequestsSourceScanHint.
  ///
  /// In uz, this message translates to:
  /// **'Chetlari o\'zi to\'g\'rilanadi, PDF bo\'ladi'**
  String get docRequestsSourceScanHint;

  /// No description provided for @docRequestsSourceGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereyadan rasm'**
  String get docRequestsSourceGallery;

  /// No description provided for @docRequestsSourceGalleryHint.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatning tayyor surati'**
  String get docRequestsSourceGalleryHint;

  /// No description provided for @docRequestsSourceFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayl tanlash'**
  String get docRequestsSourceFiles;

  /// No description provided for @docRequestsSourceFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'PDF, Word yoki rasm, {mb} MB gacha'**
  String docRequestsSourceFilesHint(int mb);

  /// No description provided for @docRequestsPreview.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqish'**
  String get docRequestsPreview;

  /// No description provided for @docRequestsPickAnother.
  ///
  /// In uz, this message translates to:
  /// **'Boshqasini tanlash'**
  String get docRequestsPickAnother;

  /// No description provided for @docRequestsSendFile.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get docRequestsSendFile;

  /// No description provided for @docRequestsSendCheck.
  ///
  /// In uz, this message translates to:
  /// **'Yuborishdan oldin faylni tekshiring. Yuborilgan faylni qaytarib bo\'lmaydi.'**
  String get docRequestsSendCheck;

  /// No description provided for @docRequestsUploading.
  ///
  /// In uz, this message translates to:
  /// **'{percent}% yuklandi'**
  String docRequestsUploading(int percent);

  /// No description provided for @docRequestsUploaded.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yuborildi'**
  String get docRequestsUploaded;

  /// No description provided for @docRequestsUploadedLead.
  ///
  /// In uz, this message translates to:
  /// **'So\'ragan mutaxassis uni ilovada ko\'radi.'**
  String get docRequestsUploadedLead;

  /// No description provided for @docRequestsView.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rish'**
  String get docRequestsView;

  /// No description provided for @docRequestsPhoto.
  ///
  /// In uz, this message translates to:
  /// **'Rasm'**
  String get docRequestsPhoto;

  /// No description provided for @docRequestsAttentionOne.
  ///
  /// In uz, this message translates to:
  /// **'Sizdan hujjat so\'raldi'**
  String get docRequestsAttentionOne;

  /// No description provided for @docRequestsAttentionMany.
  ///
  /// In uz, this message translates to:
  /// **'Sizdan {count} ta hujjat so\'raldi'**
  String docRequestsAttentionMany(int count);

  /// No description provided for @docRequestsAttentionOneFrom.
  ///
  /// In uz, this message translates to:
  /// **'{name} sizdan hujjat so\'radi'**
  String docRequestsAttentionOneFrom(String name);

  /// No description provided for @docRequestsAttentionManyFrom.
  ///
  /// In uz, this message translates to:
  /// **'{name} sizdan {count} ta hujjat so\'radi'**
  String docRequestsAttentionManyFrom(String name, int count);

  /// No description provided for @docRequestsOpenList.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini ko\'rish'**
  String get docRequestsOpenList;

  /// No description provided for @docRequestsScanPending.
  ///
  /// In uz, this message translates to:
  /// **'Fayl xavfsizlik tekshiruvida'**
  String get docRequestsScanPending;

  /// No description provided for @docRequestsFileBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Fayl xavfsizlik tekshiruvidan o\'tmadi'**
  String get docRequestsFileBlocked;

  /// No description provided for @docRequestsOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib bo\'lmadi'**
  String get docRequestsOpenFailed;

  /// No description provided for @docRequestsErrSellerOnly.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rash faqat tasdiqlangan advokat va yuristlarga ochiq'**
  String get docRequestsErrSellerOnly;

  /// No description provided for @docRequestsErrTooMany.
  ///
  /// In uz, this message translates to:
  /// **'Juda ko\'p urinish. {sec} soniyadan keyin qayta urining'**
  String docRequestsErrTooMany(int sec);

  /// No description provided for @docRequestsErrGone.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov topilmadi. U bekor qilingan bo\'lishi mumkin'**
  String get docRequestsErrGone;

  /// No description provided for @docRequestsErrAlreadySent.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rovga hujjat allaqachon yuborilgan'**
  String get docRequestsErrAlreadySent;

  /// No description provided for @docRequestsErrQuota.
  ///
  /// In uz, this message translates to:
  /// **'Advokatning hujjatlar joyi to\'lgan. Keyinroq yuboring'**
  String get docRequestsErrQuota;

  /// No description provided for @docRequestsErrTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl {mb} MB dan katta bo\'lmasin'**
  String docRequestsErrTooBig(int mb);

  /// No description provided for @docRequestsErrType.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi faylni yuborib bo\'lmaydi. PDF, Word yoki rasm tanlang'**
  String get docRequestsErrType;

  /// No description provided for @docRequestsErrBroken.
  ///
  /// In uz, this message translates to:
  /// **'Faylni o\'qib bo\'lmadi. Boshqa fayl tanlang'**
  String get docRequestsErrBroken;

  /// No description provided for @docRequestsErrEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Fayl bo\'sh. Boshqa fayl tanlang'**
  String get docRequestsErrEmpty;

  /// No description provided for @docRequestsErrNoScanner.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda skaner yo\'q. Fayl yoki rasm tanlang'**
  String get docRequestsErrNoScanner;

  /// No description provided for @docRequestsErrScanner.
  ///
  /// In uz, this message translates to:
  /// **'Skanerni ochib bo\'lmadi'**
  String get docRequestsErrScanner;

  /// No description provided for @docRequestsErrPicker.
  ///
  /// In uz, this message translates to:
  /// **'Faylni tanlab bo\'lmadi'**
  String get docRequestsErrPicker;

  /// No description provided for @docViewerModePages.
  ///
  /// In uz, this message translates to:
  /// **'Varaq'**
  String get docViewerModePages;

  /// No description provided for @docViewerModePagesAt.
  ///
  /// In uz, this message translates to:
  /// **'Varaq · {page}/{total}'**
  String docViewerModePagesAt(int page, int total);

  /// No description provided for @docViewerModeReading.
  ///
  /// In uz, this message translates to:
  /// **'O\'qish'**
  String get docViewerModeReading;

  /// No description provided for @docViewerModeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat ko\'rinishi'**
  String get docViewerModeLabel;

  /// No description provided for @docViewerPageCounter.
  ///
  /// In uz, this message translates to:
  /// **'{page} / {total}'**
  String docViewerPageCounter(int page, int total);

  /// No description provided for @docViewerPages.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} bet}}'**
  String docViewerPages(int count);

  /// No description provided for @docViewerPageOf.
  ///
  /// In uz, this message translates to:
  /// **'{page}-bet, jami {total}'**
  String docViewerPageOf(int page, int total);

  /// No description provided for @docViewerEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatda matn yo\'q'**
  String get docViewerEmpty;

  /// No description provided for @docViewerPageError.
  ///
  /// In uz, this message translates to:
  /// **'Bu betni ko\'rsatib bo\'lmadi'**
  String get docViewerPageError;

  /// No description provided for @docViewerFileErrorTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib bo\'lmadi'**
  String get docViewerFileErrorTitle;

  /// No description provided for @docViewerFileUnsupported.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi faylni ilovada ko\'rsatib bo\'lmaydi.'**
  String get docViewerFileUnsupported;

  /// No description provided for @docViewerFileEncrypted.
  ///
  /// In uz, this message translates to:
  /// **'Fayl parol bilan himoyalangan.'**
  String get docViewerFileEncrypted;

  /// No description provided for @docViewerFileDamaged.
  ///
  /// In uz, this message translates to:
  /// **'Fayl buzilgan yoki to\'liq yuklanmagan.'**
  String get docViewerFileDamaged;

  /// No description provided for @docViewerFileTooLarge.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat ilovada ko\'rsatish uchun juda katta.'**
  String get docViewerFileTooLarge;

  /// No description provided for @docViewerFileShareHint.
  ///
  /// In uz, this message translates to:
  /// **'Uni boshqa ilovada ochish uchun «Ulashish»ni bosing.'**
  String get docViewerFileShareHint;

  /// No description provided for @documentsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy hujjatlar'**
  String get documentsTitle;

  /// No description provided for @documentsMyDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Yuridik hujjatlarim'**
  String get documentsMyDocuments;

  /// No description provided for @documentsSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat qidirish: ariza, shartnoma…'**
  String get documentsSearchHint;

  /// No description provided for @documentsAllLanguages.
  ///
  /// In uz, this message translates to:
  /// **'Barcha tillar'**
  String get documentsAllLanguages;

  /// No description provided for @documentsTemplatesCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta shablon'**
  String documentsTemplatesCount(int n);

  /// No description provided for @documentsCatCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik'**
  String get documentsCatCivil;

  /// No description provided for @documentsCatEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy'**
  String get documentsCatEconomic;

  /// No description provided for @documentsCatAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy'**
  String get documentsCatAdministrative;

  /// No description provided for @documentsCatCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat'**
  String get documentsCatCriminal;

  /// No description provided for @documentsLangUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (kirill)'**
  String get documentsLangUzCyrl;

  /// No description provided for @documentsLangUzLatn.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (lotin)'**
  String get documentsLangUzLatn;

  /// No description provided for @documentsLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get documentsLangRu;

  /// No description provided for @documentsLangEn.
  ///
  /// In uz, this message translates to:
  /// **'Inglizcha'**
  String get documentsLangEn;

  /// No description provided for @documentsNoMatch.
  ///
  /// In uz, this message translates to:
  /// **'«{q}» bo\'yicha hech narsa topilmadi'**
  String documentsNoMatch(String q);

  /// No description provided for @documentsNoMatchText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa so\'z bilan qidirib ko\'ring yoki yo\'nalishni o\'zgartiring.'**
  String get documentsNoMatchText;

  /// No description provided for @documentsEmptyCategory.
  ///
  /// In uz, this message translates to:
  /// **'Bu yo\'nalishda hozircha shablon yo\'q'**
  String get documentsEmptyCategory;

  /// No description provided for @documentsEmptyCategoryText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa yo\'nalishni tanlang yoki butun katalogdan qidiring.'**
  String get documentsEmptyCategoryText;

  /// No description provided for @documentsClearSearch.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get documentsClearSearch;

  /// No description provided for @documentsLoadMoreFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab bo\'lmadi. Qayta urinib ko\'ring'**
  String get documentsLoadMoreFailed;

  /// No description provided for @documentsTemplateMissing.
  ///
  /// In uz, this message translates to:
  /// **'Shablon topilmadi'**
  String get documentsTemplateMissing;

  /// No description provided for @documentsTemplateMissingText.
  ///
  /// In uz, this message translates to:
  /// **'Bu hujjat olib tashlangan yoki hozir mavjud emas. Katalogdan boshqasini tanlang.'**
  String get documentsTemplateMissingText;

  /// No description provided for @documentsPreviewError.
  ///
  /// In uz, this message translates to:
  /// **'Namunani ko\'rsatib bo\'lmadi'**
  String get documentsPreviewError;

  /// No description provided for @documentsTabManual.
  ///
  /// In uz, this message translates to:
  /// **'O\'zim to\'ldirganlar'**
  String get documentsTabManual;

  /// No description provided for @documentsTabAi.
  ///
  /// In uz, this message translates to:
  /// **'AI bilan'**
  String get documentsTabAi;

  /// No description provided for @documentsTabLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan'**
  String get documentsTabLawyer;

  /// No description provided for @documentsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha hujjat yo\'q'**
  String get documentsEmpty;

  /// No description provided for @documentsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlaringiz va tayyor hujjatlaringiz shu yerda ko\'rinadi.'**
  String get documentsEmptyText;

  /// No description provided for @documentsBrowse.
  ///
  /// In uz, this message translates to:
  /// **'Shablonlarni ko\'rish'**
  String get documentsBrowse;

  /// No description provided for @documentsChatOpen.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan chat'**
  String get documentsChatOpen;

  /// No description provided for @documentsChatNotYet.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ishni olgach, shu yerda u bilan yozishasiz.'**
  String get documentsChatNotYet;

  /// No description provided for @documentsChatLoadError.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochib bo\'lmadi. Qayta urining.'**
  String get documentsChatLoadError;

  /// No description provided for @documentsMeetingActive.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv faol'**
  String get documentsMeetingActive;

  /// No description provided for @documentsStepReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get documentsStepReady;

  /// No description provided for @documentsReadyToast.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatingiz tayyor. Yuklab olishingiz mumkin.'**
  String get documentsReadyToast;

  /// No description provided for @documentsStatusQuestionnaire.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotlar to\'ldirilmoqda'**
  String get documentsStatusQuestionnaire;

  /// No description provided for @documentsStatusReadyToGenerate.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yaratishga tayyor'**
  String get documentsStatusReadyToGenerate;

  /// No description provided for @documentsStatusLawyerReviewRequested.
  ///
  /// In uz, this message translates to:
  /// **'Advokat tekshiruviga yuborildi'**
  String get documentsStatusLawyerReviewRequested;

  /// No description provided for @documentsStatusOpenPool.
  ///
  /// In uz, this message translates to:
  /// **'Advokat kutilmoqda'**
  String get documentsStatusOpenPool;

  /// No description provided for @documentsStatusClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ish boshladi'**
  String get documentsStatusClaimed;

  /// No description provided for @documentsStatusLawyerReview.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ko\'rib chiqmoqda'**
  String get documentsStatusLawyerReview;

  /// No description provided for @documentsStatusPendingReview.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruv kutilmoqda'**
  String get documentsStatusPendingReview;

  /// No description provided for @documentsStatusInReview.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlanmoqda'**
  String get documentsStatusInReview;

  /// No description provided for @documentsStatusReview.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqilmoqda'**
  String get documentsStatusReview;

  /// No description provided for @documentsStatusFileReady.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyor'**
  String get documentsStatusFileReady;

  /// No description provided for @documentsStatusRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholangan'**
  String get documentsStatusRated;

  /// No description provided for @documentsStatusClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get documentsStatusClosed;

  /// No description provided for @documentsStatusRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get documentsStatusRejected;

  /// No description provided for @documentsStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get documentsStatusCancelled;

  /// No description provided for @documentsNoAccess.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rovga kirish huquqingiz yo\'q.'**
  String get documentsNoAccess;

  /// No description provided for @documentsNotFound.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov topilmadi.'**
  String get documentsNotFound;

  /// No description provided for @documentsCheckStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holatni tekshirish'**
  String get documentsCheckStatus;

  /// No description provided for @documentsGeneratingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyorlanmoqda'**
  String get documentsGeneratingTitle;

  /// No description provided for @documentsGeneratingSub.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyor bo\'lishi bilan shu yerda ochiladi. Bu sahifani yopishingiz mumkin.'**
  String get documentsGeneratingSub;

  /// No description provided for @documentsLawyerReviewSub.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokatlar so\'rovingizni ko\'rib chiqmoqda. Kimdir ishni olishi bilan xabar beramiz.'**
  String get documentsLawyerReviewSub;

  /// No description provided for @documentsLawyerReviewStatus.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat kutilyapti'**
  String get documentsLawyerReviewStatus;

  /// No description provided for @documentsClaimedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ishni oldi'**
  String get documentsClaimedTitle;

  /// No description provided for @documentsClaimedSub.
  ///
  /// In uz, this message translates to:
  /// **'Advokat hujjatingizni tayyorlamoqda. Kerak bo\'lsa, u siz bilan bog\'lanadi. Hujjat tayyor bo\'lishi bilan shu yerda ochiladi.'**
  String get documentsClaimedSub;

  /// No description provided for @documentsStillPending.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat hali tayyor emas. Birozdan so\'ng qayta tekshiring.'**
  String get documentsStillPending;

  /// No description provided for @documentsStatusFailed.
  ///
  /// In uz, this message translates to:
  /// **'Holatni tekshirib bo\'lmadi'**
  String get documentsStatusFailed;

  /// No description provided for @documentsClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yopilgan'**
  String get documentsClosedTitle;

  /// No description provided for @documentsClosedText.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rov yopilgan yoki bekor qilingan.'**
  String get documentsClosedText;

  /// No description provided for @documentsReady.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatingiz tayyor'**
  String get documentsReady;

  /// No description provided for @documentsFileGeneric.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor hujjat'**
  String get documentsFileGeneric;

  /// No description provided for @documentsKeptInCabinet.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat kabinetingizda saqlanadi.'**
  String get documentsKeptInCabinet;

  /// No description provided for @documentsFileError.
  ///
  /// In uz, this message translates to:
  /// **'Faylni olib bo\'lmadi. Qayta urining.'**
  String get documentsFileError;

  /// No description provided for @documentsMeetingStarted.
  ///
  /// In uz, this message translates to:
  /// **'Advokat uchrashuv boshladi. Qo\'ng\'iroqni qabul qiling.'**
  String get documentsMeetingStarted;

  /// No description provided for @documentsMyDocumentsSub.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlaringiz holati va tayyor fayllar'**
  String get documentsMyDocumentsSub;

  /// No description provided for @documentsCatalogLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tili'**
  String get documentsCatalogLanguage;

  /// No description provided for @documentsCatalogSearchShort.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat qidirish'**
  String get documentsCatalogSearchShort;

  /// No description provided for @documentsFlowCase.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get documentsFlowCase;

  /// No description provided for @documentsFlowLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get documentsFlowLawyer;

  /// No description provided for @documentsFlowAssigning.
  ///
  /// In uz, this message translates to:
  /// **'Tayinlanmoqda'**
  String get documentsFlowAssigning;

  /// No description provided for @documentsFlowStepAnswers.
  ///
  /// In uz, this message translates to:
  /// **'Javoblar'**
  String get documentsFlowStepAnswers;

  /// No description provided for @documentsFlowStepRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get documentsFlowStepRequest;

  /// No description provided for @documentsFlowStepWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get documentsFlowStepWork;

  /// No description provided for @documentsFlowStepN.
  ///
  /// In uz, this message translates to:
  /// **'{n}/4-bosqich'**
  String documentsFlowStepN(int n);

  /// No description provided for @documentsFlowGeneratingShort.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor bo\'lishi bilan shu yerda ochiladi'**
  String get documentsFlowGeneratingShort;

  /// No description provided for @documentsFlowLawyerWaitShort.
  ///
  /// In uz, this message translates to:
  /// **'Ishni birinchi bo\'sh advokat oladi'**
  String get documentsFlowLawyerWaitShort;

  /// No description provided for @documentsFlowClaimedShort.
  ///
  /// In uz, this message translates to:
  /// **'Advokat hujjatingizni tayyorlamoqda'**
  String get documentsFlowClaimedShort;

  /// No description provided for @documentsFlowEmptyMode.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi hujjat hozircha yo\'q'**
  String get documentsFlowEmptyMode;

  /// No description provided for @documentsFlowEmptyModeText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa turni tanlang.'**
  String get documentsFlowEmptyModeText;

  /// No description provided for @documentsFlowFilterLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tayyorlash usuli'**
  String get documentsFlowFilterLabel;

  /// No description provided for @documentsFlowReadyAt.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor · {date}'**
  String documentsFlowReadyAt(String date);

  /// No description provided for @documentsRequestTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get documentsRequestTitle;

  /// No description provided for @documentsRequestCreatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yaratildi: {date}'**
  String documentsRequestCreatedAt(String date);

  /// No description provided for @documentsDoneView.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni ko\'rish'**
  String get documentsDoneView;

  /// No description provided for @documentsCategoriesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalishlar'**
  String get documentsCategoriesTitle;

  /// No description provided for @documentsShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get documentsShare;

  /// No description provided for @documentsShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish oynasini ochib bo\'lmadi.'**
  String get documentsShareFailed;

  /// No description provided for @documentsViewerOpen.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni ko\'rish'**
  String get documentsViewerOpen;

  /// No description provided for @documentsViewerCaption.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq namuna · {pages}'**
  String documentsViewerCaption(String pages);

  /// No description provided for @documentsViewerCaptionShort.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq namuna'**
  String get documentsViewerCaptionShort;

  /// No description provided for @documentsViewerSample.
  ///
  /// In uz, this message translates to:
  /// **'Namuna'**
  String get documentsViewerSample;

  /// No description provided for @documentsFlowStepAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul'**
  String get documentsFlowStepAccept;

  /// No description provided for @documentsFeatureOff.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat hisobingizda hozircha yoqilmagan.'**
  String get documentsFeatureOff;

  /// No description provided for @homeAiSend.
  ///
  /// In uz, this message translates to:
  /// **'Javob olish'**
  String get homeAiSend;

  /// No description provided for @homeAiOpen.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq AI chat'**
  String get homeAiOpen;

  /// No description provided for @homeServicesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get homeServicesTitle;

  /// No description provided for @homeSvcAiTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sun\'iy intellekt'**
  String get homeSvcAiTitle;

  /// No description provided for @homeAreasTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muammo va masalalaringiz sohasini tanlang'**
  String get homeAreasTitle;

  /// No description provided for @homeWorksTitle.
  ///
  /// In uz, this message translates to:
  /// **'Jarayondagi ishlar'**
  String get homeWorksTitle;

  /// No description provided for @homeWorksStep.
  ///
  /// In uz, this message translates to:
  /// **'{n}/4'**
  String homeWorksStep(int n);

  /// No description provided for @homeWorksChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get homeWorksChat;

  /// No description provided for @homeWorksEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha jarayondagi ish yo\'q'**
  String get homeWorksEmpty;

  /// No description provided for @homeWorksEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalaringiz shu yerda ko\'rinadi.'**
  String get homeWorksEmptyText;

  /// No description provided for @homeWorksEmptyCta.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis topish'**
  String get homeWorksEmptyCta;

  /// No description provided for @homeWorksCase.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get homeWorksCase;

  /// No description provided for @homeWorksSpecialist.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis'**
  String get homeWorksSpecialist;

  /// No description provided for @homeWorksAssigning.
  ///
  /// In uz, this message translates to:
  /// **'Tayinlanmoqda'**
  String get homeWorksAssigning;

  /// No description provided for @homeTrackRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get homeTrackRequest;

  /// No description provided for @homeTrackAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul'**
  String get homeTrackAccept;

  /// No description provided for @homeTrackWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get homeTrackWork;

  /// No description provided for @homeTrackDone.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get homeTrackDone;

  /// No description provided for @homeStageRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov qabul qilindi'**
  String get homeStageRequest;

  /// No description provided for @homeStageMatching.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis tanlanmoqda'**
  String get homeStageMatching;

  /// No description provided for @homeStageAccept.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis qabul qilishi kutilmoqda'**
  String get homeStageAccept;

  /// No description provided for @homeStageWork.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis ishlamoqda'**
  String get homeStageWork;

  /// No description provided for @homeStageDone.
  ///
  /// In uz, this message translates to:
  /// **'Natija tayyor'**
  String get homeStageDone;

  /// No description provided for @homeAreaLaborSub.
  ///
  /// In uz, this message translates to:
  /// **'Ishdan bo\'shatish, maosh'**
  String get homeAreaLaborSub;

  /// No description provided for @homeAreaFamilySub.
  ///
  /// In uz, this message translates to:
  /// **'Nikoh, aliment, vasiylik'**
  String get homeAreaFamilySub;

  /// No description provided for @homeAreaPropertySub.
  ///
  /// In uz, this message translates to:
  /// **'Ijara, oldi-sotdi'**
  String get homeAreaPropertySub;

  /// No description provided for @homeAreaTrafficSub.
  ///
  /// In uz, this message translates to:
  /// **'Sug\'urta, zarar undirish'**
  String get homeAreaTrafficSub;

  /// No description provided for @homeAreaBusinessSub.
  ///
  /// In uz, this message translates to:
  /// **'Korxona, shartnoma, soliq'**
  String get homeAreaBusinessSub;

  /// No description provided for @homeAreaInheritanceSub.
  ///
  /// In uz, this message translates to:
  /// **'Vasiyat, merosni rasmiylashtirish'**
  String get homeAreaInheritanceSub;

  /// No description provided for @homeAreaCriminalSub.
  ///
  /// In uz, this message translates to:
  /// **'Himoya, tergov'**
  String get homeAreaCriminalSub;

  /// No description provided for @homeAreaConsumerSub.
  ///
  /// In uz, this message translates to:
  /// **'Tovar qaytarish, xizmat'**
  String get homeAreaConsumerSub;

  /// No description provided for @homeCatBiznesOchishVaKompaniya.
  ///
  /// In uz, this message translates to:
  /// **'Biznes ochish va kompaniya'**
  String get homeCatBiznesOchishVaKompaniya;

  /// No description provided for @homeCatBrendIntellektualMulkVaInternet.
  ///
  /// In uz, this message translates to:
  /// **'Brend, intellektual mulk va internet'**
  String get homeCatBrendIntellektualMulkVaInternet;

  /// No description provided for @homeCatDavlatOrganlariBilanNizolar.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organlari bilan nizolar'**
  String get homeCatDavlatOrganlariBilanNizolar;

  /// No description provided for @homeCatHujjatVaArizalar.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat va arizalar'**
  String get homeCatHujjatVaArizalar;

  /// No description provided for @homeCatIqtisodBiznesVaQardorilikaOidIshlar.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisod, biznes va qarzdorlikka oid ishlar'**
  String get homeCatIqtisodBiznesVaQardorilikaOidIshlar;

  /// No description provided for @homeCatJinoyatIshlari.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get homeCatJinoyatIshlari;

  /// No description provided for @homeCatLegalDocAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma’muriy'**
  String get homeCatLegalDocAdministrative;

  /// No description provided for @homeCatLegalDocCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy'**
  String get homeCatLegalDocCriminal;

  /// No description provided for @homeCatMamuriyIshlar.
  ///
  /// In uz, this message translates to:
  /// **'Ma’muriy ishlar'**
  String get homeCatMamuriyIshlar;

  /// No description provided for @homeCatMehnatQonunchiligi.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat qonunchiligi'**
  String get homeCatMehnatQonunchiligi;

  /// No description provided for @homeCatMeros.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get homeCatMeros;

  /// No description provided for @homeCatOilaVaNikoh.
  ///
  /// In uz, this message translates to:
  /// **'Oila va nikoh'**
  String get homeCatOilaVaNikoh;

  /// No description provided for @homeCatQarzPulVaUndirish.
  ///
  /// In uz, this message translates to:
  /// **'Qarz, pul va undirish'**
  String get homeCatQarzPulVaUndirish;

  /// No description provided for @homeCatShartnomalar.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomalar'**
  String get homeCatShartnomalar;

  /// No description provided for @homeCatSoliqVaBojxona.
  ///
  /// In uz, this message translates to:
  /// **'Soliq va bojxona'**
  String get homeCatSoliqVaBojxona;

  /// No description provided for @homeCatSudVaNizolar.
  ///
  /// In uz, this message translates to:
  /// **'Sud va nizolar'**
  String get homeCatSudVaNizolar;

  /// No description provided for @homeCatTadbirkorlikVaBiznesHimoyasi.
  ///
  /// In uz, this message translates to:
  /// **'Tadbirkorlik va biznes himoyasi'**
  String get homeCatTadbirkorlikVaBiznesHimoyasi;

  /// No description provided for @homeCatUyJoyVaKochmasMulk.
  ///
  /// In uz, this message translates to:
  /// **'Uy-joy va ko‘chmas mulk'**
  String get homeCatUyJoyVaKochmasMulk;

  /// No description provided for @homeCatXorijVizaVaMigratsiya.
  ///
  /// In uz, this message translates to:
  /// **'Xorij, viza va migratsiya'**
  String get homeCatXorijVizaVaMigratsiya;

  /// No description provided for @homeCatZararVaIstemolchiHuquqlari.
  ///
  /// In uz, this message translates to:
  /// **'Zarar va iste’molchi huquqlari'**
  String get homeCatZararVaIstemolchiHuquqlari;

  /// No description provided for @homeLegalBusiness.
  ///
  /// In uz, this message translates to:
  /// **'Biznes va soliq'**
  String get homeLegalBusiness;

  /// No description provided for @homeLegalConsumer.
  ///
  /// In uz, this message translates to:
  /// **'Iste\'molchi huquqlari'**
  String get homeLegalConsumer;

  /// No description provided for @homeLegalCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get homeLegalCriminal;

  /// No description provided for @homeLegalFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila huquqi'**
  String get homeLegalFamily;

  /// No description provided for @homeLegalInheritance.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get homeLegalInheritance;

  /// No description provided for @homeLegalLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat huquqi'**
  String get homeLegalLabor;

  /// No description provided for @homeLegalProperty.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulk'**
  String get homeLegalProperty;

  /// No description provided for @homeLegalTraffic.
  ///
  /// In uz, this message translates to:
  /// **'Avtoavariya (YTH)'**
  String get homeLegalTraffic;

  /// No description provided for @homeRegionAndijan.
  ///
  /// In uz, this message translates to:
  /// **'Andijon'**
  String get homeRegionAndijan;

  /// No description provided for @homeRegionBukhara.
  ///
  /// In uz, this message translates to:
  /// **'Buxoro'**
  String get homeRegionBukhara;

  /// No description provided for @homeRegionFergana.
  ///
  /// In uz, this message translates to:
  /// **'Farg\'ona'**
  String get homeRegionFergana;

  /// No description provided for @homeRegionJizzakh.
  ///
  /// In uz, this message translates to:
  /// **'Jizzax'**
  String get homeRegionJizzakh;

  /// No description provided for @homeRegionKashkadarya.
  ///
  /// In uz, this message translates to:
  /// **'Qashqadaryo'**
  String get homeRegionKashkadarya;

  /// No description provided for @homeRegionKhorezm.
  ///
  /// In uz, this message translates to:
  /// **'Xorazm'**
  String get homeRegionKhorezm;

  /// No description provided for @homeRegionNamangan.
  ///
  /// In uz, this message translates to:
  /// **'Namangan'**
  String get homeRegionNamangan;

  /// No description provided for @homeRegionNavoi.
  ///
  /// In uz, this message translates to:
  /// **'Navoiy'**
  String get homeRegionNavoi;

  /// No description provided for @homeRegionSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand'**
  String get homeRegionSamarkand;

  /// No description provided for @homeRegionTashkent.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent shahri'**
  String get homeRegionTashkent;

  /// No description provided for @homeRegionKarakalpakstan.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpog\'iston Respublikasi'**
  String get homeRegionKarakalpakstan;

  /// No description provided for @homeRegionSyrdarya.
  ///
  /// In uz, this message translates to:
  /// **'Sirdaryo'**
  String get homeRegionSyrdarya;

  /// No description provided for @homeRegionSurkhandarya.
  ///
  /// In uz, this message translates to:
  /// **'Surxondaryo'**
  String get homeRegionSurkhandarya;

  /// No description provided for @homeRegionTashkentRegion.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent viloyati'**
  String get homeRegionTashkentRegion;

  /// No description provided for @homeRoleAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get homeRoleAdvokat;

  /// No description provided for @homeRoleOrganization.
  ///
  /// In uz, this message translates to:
  /// **'Advokat tashkiloti'**
  String get homeRoleOrganization;

  /// No description provided for @homeRoleYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get homeRoleYurist;

  /// No description provided for @homeSpecAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get homeSpecAdministrative;

  /// No description provided for @homeSpecCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik ishlari'**
  String get homeSpecCivil;

  /// No description provided for @homeSpecCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy ishlar'**
  String get homeSpecCriminal;

  /// No description provided for @homeSpecEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy ishlar'**
  String get homeSpecEconomic;

  /// No description provided for @homeSpecFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila ishlari'**
  String get homeSpecFamily;

  /// No description provided for @homeSpecIp.
  ///
  /// In uz, this message translates to:
  /// **'Intellektual mulk'**
  String get homeSpecIp;

  /// No description provided for @homeSpecLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat nizolari'**
  String get homeSpecLabor;

  /// No description provided for @homeSpecMigration.
  ///
  /// In uz, this message translates to:
  /// **'Migratsiya va fuqarolik'**
  String get homeSpecMigration;

  /// No description provided for @homeSpecRealEstate.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulk'**
  String get homeSpecRealEstate;

  /// No description provided for @homeSpecTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq nizolari'**
  String get homeSpecTax;

  /// No description provided for @homeQuickLawyers.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassislar'**
  String get homeQuickLawyers;

  /// Bir qatorli yo'riqnoma variantlari — uzunidan qisqasiga, har biri alohida qatorda. Maydonga bir qatorda to'liq sig'adigan eng uzuni ko'rsatiladi (web: lxClient.aiHero.ph).
  ///
  /// In uz, this message translates to:
  /// **'Vaziyatingizni oddiy so\'zlar bilan yozing — Tezkor Himoya tushunadi va yechimga yo\'naltiradi\nVaziyatingizni oddiy so\'zlar bilan yozing — Tezkor Himoya tushunadi\nVaziyatingizni oddiy so\'zlar bilan yozing\nVaziyatni oddiy so\'zlar bilan yozing\nVaziyatingizni yozing…\nVaziyatni yozing…'**
  String get homeAiHints;

  /// No description provided for @homeSeeAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get homeSeeAll;

  /// No description provided for @homeBannersLabel.
  ///
  /// In uz, this message translates to:
  /// **'Bannerlar'**
  String get homeBannersLabel;

  /// No description provided for @homeBannerLawyers.
  ///
  /// In uz, this message translates to:
  /// **'Ishonchli advokat va yuristlarni toping'**
  String get homeBannerLawyers;

  /// No description provided for @homeBannerAi.
  ///
  /// In uz, this message translates to:
  /// **'Qonunlarga asoslangan AI yordamchi'**
  String get homeBannerAi;

  /// No description provided for @homeServiceUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor navbatchi advokat'**
  String get homeServiceUrgent;

  /// No description provided for @homeServiceDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyorlash'**
  String get homeServiceDocs;

  /// No description provided for @homeServiceAll.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get homeServiceAll;

  /// No description provided for @homeServiceSos.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam'**
  String get homeServiceSos;

  /// No description provided for @homeBadgeNew.
  ///
  /// In uz, this message translates to:
  /// **'yangi'**
  String get homeBadgeNew;

  /// No description provided for @homeBadge247.
  ///
  /// In uz, this message translates to:
  /// **'24/7'**
  String get homeBadge247;

  /// No description provided for @homeTourTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mazkur ilova haqida sizga qisqacha ma\'lumot beraman'**
  String get homeTourTitle;

  /// No description provided for @homeTourText.
  ///
  /// In uz, this message translates to:
  /// **'Savol berish va kerakli xizmatni topish bir necha bosishda bo\'ladi.'**
  String get homeTourText;

  /// No description provided for @homeTourStart.
  ///
  /// In uz, this message translates to:
  /// **'Qani, ko\'rsating'**
  String get homeTourStart;

  /// No description provided for @homeTourAiText.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya AI sun\'iy intellektiga o\'z muammoingizni yoki savollaringizni yozing, u sizga O\'zbekiston qonunchiligi asosida professional javob beradi, zarurat bo\'lsa sizga eng to\'g\'ri huquqiy xizmat turini va mutaxassis (advokat va yurist)ni topib yo\'naltiradi.'**
  String get homeTourAiText;

  /// No description provided for @homeTourServicesText.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar bo\'limi – bu yerda o\'z muammoingizga mos 200 ga yaqin yuridik va advokatlik xizmatlarini oson topasiz. Har bir xizmat standartlashtirilgan, sifatini «Tezkor Himoya» kompaniyasi nazorat qiladi.'**
  String get homeTourServicesText;

  /// No description provided for @homeTourTrafficText.
  ///
  /// In uz, this message translates to:
  /// **'YTH bo\'limi – yo\'l-transport hodisasiga tushsangiz, navbatchi advokat qanday yordam berishini shu yerda bilib olasiz. U joyida nima qilish va qanday hujjatlarni rasmiylashtirish kerakligini tushuntiradi, huquqlaringizni himoya qiladi.'**
  String get homeTourTrafficText;

  /// No description provided for @homeTourUrgentText.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor navbatchi advokat bo\'limi – bu bo\'lim 24/7 rejimida ishlaydi: istalgan vaqtda masofadan huquqiy yordam olasiz, advokat bilan video yoki audio suhbatlashishingiz, chatda yozishingiz yoki ikkinchi fikr olishingiz mumkin.'**
  String get homeTourUrgentText;

  /// No description provided for @homeTourSosText.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam (SOS) bo\'limi – hibsga olinganda, politsiya chaqirganda, tintuv yoki sud jarayonida shu yerdan ishonch telefonimizga qo\'ng\'iroq qilasiz.'**
  String get homeTourSosText;

  /// No description provided for @homeTourNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingisi'**
  String get homeTourNext;

  /// No description provided for @homeTourDone.
  ///
  /// In uz, this message translates to:
  /// **'Tushunarli'**
  String get homeTourDone;

  /// No description provided for @homeTourLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyin ko\'raman'**
  String get homeTourLater;

  /// No description provided for @homeServiceMyDocs.
  ///
  /// In uz, this message translates to:
  /// **'Yuridik hujjatlarim'**
  String get homeServiceMyDocs;

  /// No description provided for @langNameUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get langNameUz;

  /// No description provided for @langNameUzLatn.
  ///
  /// In uz, this message translates to:
  /// **'Özbekça'**
  String get langNameUzLatn;

  /// No description provided for @langNameUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'Ўзбекча'**
  String get langNameUzCyrl;

  /// No description provided for @langNameRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get langNameRu;

  /// No description provided for @langNameEn.
  ///
  /// In uz, this message translates to:
  /// **'English'**
  String get langNameEn;

  /// No description provided for @langBadgeOld.
  ///
  /// In uz, this message translates to:
  /// **'eski'**
  String get langBadgeOld;

  /// No description provided for @langBadgeNew.
  ///
  /// In uz, this message translates to:
  /// **'yangi'**
  String get langBadgeNew;

  /// No description provided for @langHintUz.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi lotin yozuvi'**
  String get langHintUz;

  /// No description provided for @langHintUzLatn.
  ///
  /// In uz, this message translates to:
  /// **'Yangi lotin alifbosi: {letters}'**
  String langHintUzLatn(String letters);

  /// No description provided for @langHintUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'Kirill yozuvi'**
  String get langHintUzCyrl;

  /// No description provided for @launchQuickAi.
  ///
  /// In uz, this message translates to:
  /// **'AI\'ga savol'**
  String get launchQuickAi;

  /// No description provided for @launchQuickAiSub.
  ///
  /// In uz, this message translates to:
  /// **'Vaziyatingizni yozing'**
  String get launchQuickAiSub;

  /// No description provided for @launchQuickSos.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam'**
  String get launchQuickSos;

  /// No description provided for @launchQuickSosSub.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat 24/7'**
  String get launchQuickSosSub;

  /// No description provided for @launchQuickOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalarim'**
  String get launchQuickOrders;

  /// No description provided for @launchQuickChats.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get launchQuickChats;

  /// No description provided for @launchQuickRequests.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get launchQuickRequests;

  /// No description provided for @launchQuickCases.
  ///
  /// In uz, this message translates to:
  /// **'Mening ishlarim'**
  String get launchQuickCases;

  /// No description provided for @launchQuickProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get launchQuickProfile;

  /// No description provided for @launchQuickOnboarding.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get launchQuickOnboarding;

  /// Advokat va yurist bosh sahifasidagi AI maydoni va TH AI sahifasidagi yozish maydoni yo'riqnomasi — uzunidan qisqasiga, har biri alohida qatorda. Maydonga bir qatorda to'liq sig'adigan eng uzuni ko'rsatiladi (HintFit). Advokat va yurist uchun bitta matn.
  ///
  /// In uz, this message translates to:
  /// **'Ish yoki qonun bo\'yicha savolingizni yozing, TH AI yordam beradi\nIsh yoki qonun bo\'yicha savolingizni yozing\nIsh yoki qonun bo\'yicha savol yozing\nTH AI\'ga savolingizni yozing\nSavolingizni yozing…'**
  String get lawyerAiHints;

  /// No description provided for @lawyerAiOpen.
  ///
  /// In uz, this message translates to:
  /// **'TH AI\'ni ochish'**
  String get lawyerAiOpen;

  /// No description provided for @lawyerAiStop.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatish'**
  String get lawyerAiStop;

  /// No description provided for @lawyerAiTitle.
  ///
  /// In uz, this message translates to:
  /// **'TH AI'**
  String get lawyerAiTitle;

  /// No description provided for @lawyerAiTagline.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar va mijozlar bo\'yicha yordamchi'**
  String get lawyerAiTagline;

  /// No description provided for @lawyerAiThinking.
  ///
  /// In uz, this message translates to:
  /// **'Javob tayyorlanmoqda…'**
  String get lawyerAiThinking;

  /// No description provided for @lawyerAiElapsed.
  ///
  /// In uz, this message translates to:
  /// **'O\'tgan vaqt'**
  String get lawyerAiElapsed;

  /// No description provided for @lawyerAiNewChat.
  ///
  /// In uz, this message translates to:
  /// **'Yangi suhbat'**
  String get lawyerAiNewChat;

  /// No description provided for @lawyerAiIntroTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bugun nimadan boshlaymiz?'**
  String get lawyerAiIntroTitle;

  /// No description provided for @lawyerAiIntroText.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar, muddatlar va mijoz so\'rovlari bo\'yicha tahlil va qoralamalar tayyorlayman.'**
  String get lawyerAiIntroText;

  /// No description provided for @lawyerAiSuggest.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor savollar'**
  String get lawyerAiSuggest;

  /// No description provided for @lawyerAiPromptPrioritize.
  ///
  /// In uz, this message translates to:
  /// **'Ishlarimni ustuvorlik bo\'yicha tartiblang'**
  String get lawyerAiPromptPrioritize;

  /// No description provided for @lawyerAiPromptDeadlines.
  ///
  /// In uz, this message translates to:
  /// **'Yaqin muddatlarni ko\'rsating'**
  String get lawyerAiPromptDeadlines;

  /// No description provided for @lawyerAiDisclaimer.
  ///
  /// In uz, this message translates to:
  /// **'TH AI javobi yakuniy yuridik qaror emas'**
  String get lawyerAiDisclaimer;

  /// No description provided for @lawyerAiLimited.
  ///
  /// In uz, this message translates to:
  /// **'Cheklangan rejim: javob soddalashtirilgan bo\'lishi mumkin.'**
  String get lawyerAiLimited;

  /// No description provided for @lawyerAiPartial.
  ///
  /// In uz, this message translates to:
  /// **'Ba\'zi ma\'lumotlar yuklanmadi.'**
  String get lawyerAiPartial;

  /// No description provided for @lawyerAiEmptyAnswer.
  ///
  /// In uz, this message translates to:
  /// **'TH AI matnli javob qaytarmadi.'**
  String get lawyerAiEmptyAnswer;

  /// No description provided for @lawyerAiOpenTo.
  ///
  /// In uz, this message translates to:
  /// **'Ochish: {title}'**
  String lawyerAiOpenTo(String title);

  /// No description provided for @lawyerAiBasedOn.
  ///
  /// In uz, this message translates to:
  /// **'Asoslangan:'**
  String get lawyerAiBasedOn;

  /// No description provided for @lawyerAiDraft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama'**
  String get lawyerAiDraft;

  /// No description provided for @lawyerAiShowAll.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq ko\'rish'**
  String get lawyerAiShowAll;

  /// No description provided for @lawyerAiShowLess.
  ///
  /// In uz, this message translates to:
  /// **'Qisqartirish'**
  String get lawyerAiShowLess;

  /// No description provided for @lawyerAiNotSent.
  ///
  /// In uz, this message translates to:
  /// **'Javob olinmadi'**
  String get lawyerAiNotSent;

  /// No description provided for @lawyerAiStopped.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov to\'xtatildi. Savolingiz saqlandi, uni qayta yuborishingiz mumkin.'**
  String get lawyerAiStopped;

  /// No description provided for @lawyerAiErrTimeout.
  ///
  /// In uz, this message translates to:
  /// **'Javob juda uzoq kutildi. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get lawyerAiErrTimeout;

  /// No description provided for @lawyerAiErrRate.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlar juda ko\'p. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get lawyerAiErrRate;

  /// No description provided for @lawyerAiErrFailed.
  ///
  /// In uz, this message translates to:
  /// **'TH AI hozir javob bera olmadi. Birozdan so\'ng qayta urinib ko\'ring.'**
  String get lawyerAiErrFailed;

  /// No description provided for @lawyerAiErrMode.
  ///
  /// In uz, this message translates to:
  /// **'TH AI hozircha sozlanmagan. Yordam xizmatiga yozing.'**
  String get lawyerAiErrMode;

  /// No description provided for @lawyerAiErrOther.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov bajarilmadi. Qayta urinib ko\'ring.'**
  String get lawyerAiErrOther;

  /// No description provided for @lawyerAiWriteSupport.
  ///
  /// In uz, this message translates to:
  /// **'Yordamga yozish'**
  String get lawyerAiWriteSupport;

  /// No description provided for @lawyerAiUnavailableTitle.
  ///
  /// In uz, this message translates to:
  /// **'TH AI hozircha ochiq emas'**
  String get lawyerAiUnavailableTitle;

  /// No description provided for @lawyerAiUnavailableText.
  ///
  /// In uz, this message translates to:
  /// **'Bu yordamchi hisobingiz uchun yoqilmagan. Savolingiz bo\'lsa, yordam xizmatiga yozing.'**
  String get lawyerAiUnavailableText;

  /// No description provided for @lawyerAiCtxOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get lawyerAiCtxOrder;

  /// No description provided for @lawyerAiCtxCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get lawyerAiCtxCase;

  /// No description provided for @lawyerAiCtxDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi'**
  String get lawyerAiCtxDocument;

  /// No description provided for @lawyerAiCtxChat.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bilan chat'**
  String get lawyerAiCtxChat;

  /// No description provided for @lawyerAiCtxMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv'**
  String get lawyerAiCtxMeeting;

  /// No description provided for @lawyerAiCtxChecklist.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati'**
  String get lawyerAiCtxChecklist;

  /// No description provided for @lawyerAiCtxEditor.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat muharriri'**
  String get lawyerAiCtxEditor;

  /// No description provided for @lawyerAiCtxQueue.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar navbati'**
  String get lawyerAiCtxQueue;

  /// No description provided for @lawyerAiCtxLabel.
  ///
  /// In uz, this message translates to:
  /// **'{type} · {title}'**
  String lawyerAiCtxLabel(String type, String title);

  /// No description provided for @lawyerAiCtxDetached.
  ///
  /// In uz, this message translates to:
  /// **'Kontekst uzildi, savollar umumiy'**
  String get lawyerAiCtxDetached;

  /// No description provided for @lawyerAiDetach.
  ///
  /// In uz, this message translates to:
  /// **'Kontekstni uzish'**
  String get lawyerAiDetach;

  /// No description provided for @lawyerAiAttach.
  ///
  /// In uz, this message translates to:
  /// **'Kontekstni qaytarish'**
  String get lawyerAiAttach;

  /// No description provided for @lawyerAiMenu.
  ///
  /// In uz, this message translates to:
  /// **'Yana'**
  String get lawyerAiMenu;

  /// No description provided for @lawyerAiPromptSummarizeRequest.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz so\'rovini qisqacha bayon qiling'**
  String get lawyerAiPromptSummarizeRequest;

  /// No description provided for @lawyerAiPromptMissingFacts.
  ///
  /// In uz, this message translates to:
  /// **'Yetishmayotgan faktlar va dalillarni toping'**
  String get lawyerAiPromptMissingFacts;

  /// No description provided for @lawyerAiPromptWorkPlan.
  ///
  /// In uz, this message translates to:
  /// **'Ish rejasini tuzing'**
  String get lawyerAiPromptWorkPlan;

  /// No description provided for @lawyerAiPromptFactTimeline.
  ///
  /// In uz, this message translates to:
  /// **'Faktlar xronologiyasini tuzing'**
  String get lawyerAiPromptFactTimeline;

  /// No description provided for @lawyerAiPromptEvidenceMap.
  ///
  /// In uz, this message translates to:
  /// **'Faktlarni dalillarga bog\'lang'**
  String get lawyerAiPromptEvidenceMap;

  /// No description provided for @lawyerAiPromptContradictions.
  ///
  /// In uz, this message translates to:
  /// **'Qarama-qarshiliklar va xavflarni toping'**
  String get lawyerAiPromptContradictions;

  /// No description provided for @lawyerAiPromptReviewDraft.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat qoralamasini tekshiring'**
  String get lawyerAiPromptReviewDraft;

  /// No description provided for @lawyerAiPromptClientReply.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga javob qoralamasini tuzing'**
  String get lawyerAiPromptClientReply;

  /// No description provided for @lawyerAiPromptMeetingAgenda.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv kun tartibini tayyorlang'**
  String get lawyerAiPromptMeetingAgenda;

  /// No description provided for @lawyerAiPromptMeetingSummary.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv xulosasini yozing'**
  String get lawyerAiPromptMeetingSummary;

  /// No description provided for @lawyerAiPromptScopeReview.
  ///
  /// In uz, this message translates to:
  /// **'Ish hajmi va qo\'shimcha ishlarni ko\'rib chiqing'**
  String get lawyerAiPromptScopeReview;

  /// No description provided for @lawyerAiPromptCompletionCheck.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlashga tayyorlikni tekshiring'**
  String get lawyerAiPromptCompletionCheck;

  /// No description provided for @lawyerAiPromptHandoffPack.
  ///
  /// In uz, this message translates to:
  /// **'Ishni topshirish paketini tayyorlang'**
  String get lawyerAiPromptHandoffPack;

  /// No description provided for @lawyerAiActionUntitled.
  ///
  /// In uz, this message translates to:
  /// **'AI qoralamasi'**
  String get lawyerAiActionUntitled;

  /// No description provided for @lawyerAiActionPreview.
  ///
  /// In uz, this message translates to:
  /// **'AI taklifi'**
  String get lawyerAiActionPreview;

  /// No description provided for @lawyerAiActionTypeSaveDraft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama'**
  String get lawyerAiActionTypeSaveDraft;

  /// No description provided for @lawyerAiActionTypeSaveNote.
  ///
  /// In uz, this message translates to:
  /// **'Eslatma'**
  String get lawyerAiActionTypeSaveNote;

  /// No description provided for @lawyerAiActionTypeSaveWorkPlan.
  ///
  /// In uz, this message translates to:
  /// **'Ish rejasi'**
  String get lawyerAiActionTypeSaveWorkPlan;

  /// No description provided for @lawyerAiActionTypeSaveTimeline.
  ///
  /// In uz, this message translates to:
  /// **'Xronologiya'**
  String get lawyerAiActionTypeSaveTimeline;

  /// No description provided for @lawyerAiActionTypeSaveEvidenceMap.
  ///
  /// In uz, this message translates to:
  /// **'Dalillar xaritasi'**
  String get lawyerAiActionTypeSaveEvidenceMap;

  /// No description provided for @lawyerAiActionTypeSaveMeetingSummary.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv xulosasi'**
  String get lawyerAiActionTypeSaveMeetingSummary;

  /// No description provided for @lawyerAiActionTypeDraftClientReply.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga javob qoralamasi'**
  String get lawyerAiActionTypeDraftClientReply;

  /// No description provided for @lawyerAiActionTypeDraftComplaint.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat qoralamasi'**
  String get lawyerAiActionTypeDraftComplaint;

  /// No description provided for @lawyerAiActionTypeDraftDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat qoralamasi'**
  String get lawyerAiActionTypeDraftDocument;

  /// No description provided for @lawyerAiActionTypeCreateHandoff.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish paketi'**
  String get lawyerAiActionTypeCreateHandoff;

  /// No description provided for @lawyerAiActionRelated.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'liq: {title}'**
  String lawyerAiActionRelated(String title);

  /// No description provided for @lawyerAiActionManual.
  ///
  /// In uz, this message translates to:
  /// **'Bu amalni AI bajarmaydi. Uni tegishli bo\'limning o\'zida bajaring.'**
  String get lawyerAiActionManual;

  /// No description provided for @lawyerAiActionSave.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama sifatida saqlash'**
  String get lawyerAiActionSave;

  /// No description provided for @lawyerAiActionSaving.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanmoqda…'**
  String get lawyerAiActionSaving;

  /// No description provided for @lawyerAiActionSaved.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama saqlandi'**
  String get lawyerAiActionSaved;

  /// No description provided for @lawyerAiActionViewDrafts.
  ///
  /// In uz, this message translates to:
  /// **'Qoralamalarni ko\'rish'**
  String get lawyerAiActionViewDrafts;

  /// No description provided for @lawyerAiActionNotExecuted.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilmadi. AI bu amalni bajara olmaydi. Uni tegishli bo\'limda o\'zingiz bajaring.'**
  String get lawyerAiActionNotExecuted;

  /// No description provided for @lawyerAiActionConfirmRequired.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash uchun tasdiqlash talab qilinadi.'**
  String get lawyerAiActionConfirmRequired;

  /// No description provided for @lawyerAiActionConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get lawyerAiActionConfirm;

  /// No description provided for @lawyerAiActionConfirmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qoralamani saqlashni tasdiqlang'**
  String get lawyerAiActionConfirmTitle;

  /// No description provided for @lawyerAiActionConfirmText.
  ///
  /// In uz, this message translates to:
  /// **'Bu matn faqat qoralama sifatida saqlanadi. Hech narsa yuborilmaydi yoki bajarilmaydi.'**
  String get lawyerAiActionConfirmText;

  /// No description provided for @lawyerAiActionError.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama saqlanmadi. Qayta urinib ko\'ring.'**
  String get lawyerAiActionError;

  /// No description provided for @lawyerAiErrNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan ish topilmadi yoki unga ruxsat yo\'q. Kontekstni uzib, qayta urinib ko\'ring.'**
  String get lawyerAiErrNotFound;

  /// No description provided for @lawyerAiErrContent.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash uchun matn yo\'q.'**
  String get lawyerAiErrContent;

  /// No description provided for @lawyerAiAiMade.
  ///
  /// In uz, this message translates to:
  /// **'AI tayyorlagan'**
  String get lawyerAiAiMade;

  /// No description provided for @lawyerAiRate.
  ///
  /// In uz, this message translates to:
  /// **'Baholash'**
  String get lawyerAiRate;

  /// No description provided for @lawyerAiRated.
  ///
  /// In uz, this message translates to:
  /// **'Bahoyingiz: {rating}/5'**
  String lawyerAiRated(int rating);

  /// No description provided for @lawyerAiFeedbackTitle.
  ///
  /// In uz, this message translates to:
  /// **'Javob qanday?'**
  String get lawyerAiFeedbackTitle;

  /// No description provided for @lawyerAiFeedbackLead.
  ///
  /// In uz, this message translates to:
  /// **'Bahoyingiz TH AI javoblarini yaxshilashga yordam beradi.'**
  String get lawyerAiFeedbackLead;

  /// No description provided for @lawyerAiFeedbackStar.
  ///
  /// In uz, this message translates to:
  /// **'{n} / 5'**
  String lawyerAiFeedbackStar(int n);

  /// No description provided for @lawyerAiFeedbackUseful.
  ///
  /// In uz, this message translates to:
  /// **'Foydali'**
  String get lawyerAiFeedbackUseful;

  /// No description provided for @lawyerAiFeedbackComment.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy, shaxsiy ma\'lumotsiz)'**
  String get lawyerAiFeedbackComment;

  /// No description provided for @lawyerAiFeedbackSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get lawyerAiFeedbackSend;

  /// No description provided for @lawyerAiFeedbackSent.
  ///
  /// In uz, this message translates to:
  /// **'Rahmat! Fikringiz yuborildi.'**
  String get lawyerAiFeedbackSent;

  /// No description provided for @lawyerAiFeedbackError.
  ///
  /// In uz, this message translates to:
  /// **'Baho yuborilmadi. Qayta urinib ko\'ring.'**
  String get lawyerAiFeedbackError;

  /// No description provided for @lawyerAiFeedbackPick.
  ///
  /// In uz, this message translates to:
  /// **'Yulduzlardan birini tanlang'**
  String get lawyerAiFeedbackPick;

  /// No description provided for @lawyerAiDrafts.
  ///
  /// In uz, this message translates to:
  /// **'Qoralamalar'**
  String get lawyerAiDrafts;

  /// No description provided for @lawyerAiDraftsFor.
  ///
  /// In uz, this message translates to:
  /// **'{title} uchun qoralamalar'**
  String lawyerAiDraftsFor(String title);

  /// No description provided for @lawyerAiDraftsAll.
  ///
  /// In uz, this message translates to:
  /// **'Barcha AI qoralamalaringiz'**
  String get lawyerAiDraftsAll;

  /// No description provided for @lawyerAiDraftsEmptyCtx.
  ///
  /// In uz, this message translates to:
  /// **'Bu ish uchun qoralama yo\'q'**
  String get lawyerAiDraftsEmptyCtx;

  /// No description provided for @lawyerAiDraftsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali qoralama yo\'q'**
  String get lawyerAiDraftsEmpty;

  /// No description provided for @lawyerAiDraftsEmptyHint.
  ///
  /// In uz, this message translates to:
  /// **'AI taklif qilgan qoralamalarni suhbatda tasdiqlab saqlashingiz mumkin.'**
  String get lawyerAiDraftsEmptyHint;

  /// No description provided for @lawyerAiDraftsUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Nomsiz qoralama'**
  String get lawyerAiDraftsUntitled;

  /// No description provided for @lawyerAiDraftStatusDraft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama'**
  String get lawyerAiDraftStatusDraft;

  /// No description provided for @lawyerAiDraftStatusSaved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan'**
  String get lawyerAiDraftStatusSaved;

  /// No description provided for @lawyerAiDraftStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get lawyerAiDraftStatusCompleted;

  /// No description provided for @lawyerAiDraftStatusArchived.
  ///
  /// In uz, this message translates to:
  /// **'Arxivda'**
  String get lawyerAiDraftStatusArchived;

  /// No description provided for @lawyerAiDraftStatusDeleted.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirilgan'**
  String get lawyerAiDraftStatusDeleted;

  /// No description provided for @lawyerAiShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get lawyerAiShare;

  /// No description provided for @lawyerAiTextTitle.
  ///
  /// In uz, this message translates to:
  /// **'Matn bo\'yicha tahlil'**
  String get lawyerAiTextTitle;

  /// No description provided for @lawyerAiTextCard.
  ///
  /// In uz, this message translates to:
  /// **'Ish materiali yoki hujjat matnini joylang. TH AI uni tahlil qiladi'**
  String get lawyerAiTextCard;

  /// No description provided for @lawyerAiTextLead.
  ///
  /// In uz, this message translates to:
  /// **'Ish holatini, faktlarni yoki hujjat matnini joylang va vositani tanlang.'**
  String get lawyerAiTextLead;

  /// No description provided for @lawyerAiTextLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ish materiallari yoki savol'**
  String get lawyerAiTextLabel;

  /// No description provided for @lawyerAiTextMin.
  ///
  /// In uz, this message translates to:
  /// **'Kamida {n} ta belgi yozing'**
  String lawyerAiTextMin(int n);

  /// No description provided for @lawyerAiTextTools.
  ///
  /// In uz, this message translates to:
  /// **'Vositalar'**
  String get lawyerAiTextTools;

  /// No description provided for @lawyerAiTextAsk.
  ///
  /// In uz, this message translates to:
  /// **'Savol sifatida yuborish'**
  String get lawyerAiTextAsk;

  /// No description provided for @lawyerAiTextAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javob'**
  String get lawyerAiTextAnswer;

  /// No description provided for @lawyerAiTextPrivacy.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiylik: telefon raqamlari, e-pochta manzillari, JShShIR va pasport raqamlari AI\'ga yuborilishidan oldin yashiriladi.'**
  String get lawyerAiTextPrivacy;

  /// No description provided for @lawyerAiToolSummarize.
  ///
  /// In uz, this message translates to:
  /// **'Qisqacha bayon'**
  String get lawyerAiToolSummarize;

  /// No description provided for @lawyerAiToolChronology.
  ///
  /// In uz, this message translates to:
  /// **'Xronologiya'**
  String get lawyerAiToolChronology;

  /// No description provided for @lawyerAiToolCompare.
  ///
  /// In uz, this message translates to:
  /// **'Solishtirish'**
  String get lawyerAiToolCompare;

  /// No description provided for @lawyerAiToolContradictions.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyatlar'**
  String get lawyerAiToolContradictions;

  /// No description provided for @lawyerAiToolMissing.
  ///
  /// In uz, this message translates to:
  /// **'Yetishmayotgan hujjatlar'**
  String get lawyerAiToolMissing;

  /// No description provided for @lawyerAiToolDeadlines.
  ///
  /// In uz, this message translates to:
  /// **'Muddatlar'**
  String get lawyerAiToolDeadlines;

  /// No description provided for @lawyerAiToolQuestions.
  ///
  /// In uz, this message translates to:
  /// **'Savollar ro\'yxati'**
  String get lawyerAiToolQuestions;

  /// No description provided for @lawyerAiToolDraft.
  ///
  /// In uz, this message translates to:
  /// **'Javob loyihasi'**
  String get lawyerAiToolDraft;

  /// No description provided for @lawyerAiPageTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sun\'iy intellekt'**
  String get lawyerAiPageTitle;

  /// No description provided for @lawyerAiRecentDrafts.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi qoralamalar'**
  String get lawyerAiRecentDrafts;

  /// No description provided for @lawyerAiSeeAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get lawyerAiSeeAll;

  /// No description provided for @lawyerTemplatesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat shablonlari'**
  String get lawyerTemplatesTitle;

  /// No description provided for @lawyerTemplatesLead.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor shablonlar: qidiring, yo\'nalishni tanlang va kerakli faylni oching.'**
  String get lawyerTemplatesLead;

  /// No description provided for @lawyerTemplatesSearchHints.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat nomi, masalan, ariza yoki shartnoma\nHujjat nomini yozing\nQidirish'**
  String get lawyerTemplatesSearchHints;

  /// No description provided for @lawyerTemplatesSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get lawyerTemplatesSearchClear;

  /// No description provided for @lawyerTemplatesAreas.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish'**
  String get lawyerTemplatesAreas;

  /// No description provided for @lawyerTemplatesCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta shablon}}'**
  String lawyerTemplatesCount(int count);

  /// No description provided for @lawyerTemplatesCatCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik'**
  String get lawyerTemplatesCatCivil;

  /// No description provided for @lawyerTemplatesCatEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy'**
  String get lawyerTemplatesCatEconomic;

  /// No description provided for @lawyerTemplatesCatAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy'**
  String get lawyerTemplatesCatAdministrative;

  /// No description provided for @lawyerTemplatesCatCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat'**
  String get lawyerTemplatesCatCriminal;

  /// No description provided for @lawyerTemplatesLangUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (kirill)'**
  String get lawyerTemplatesLangUzCyrl;

  /// No description provided for @lawyerTemplatesLangUzLatn.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (lotin)'**
  String get lawyerTemplatesLangUzLatn;

  /// No description provided for @lawyerTemplatesLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get lawyerTemplatesLangRu;

  /// No description provided for @lawyerTemplatesLangEn.
  ///
  /// In uz, this message translates to:
  /// **'Inglizcha'**
  String get lawyerTemplatesLangEn;

  /// No description provided for @lawyerTemplatesDocx.
  ///
  /// In uz, this message translates to:
  /// **'DOCX'**
  String get lawyerTemplatesDocx;

  /// No description provided for @lawyerTemplatesMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana {count} ta · qolgan {left}'**
  String lawyerTemplatesMore(int count, int left);

  /// No description provided for @lawyerTemplatesMoreFailed.
  ///
  /// In uz, this message translates to:
  /// **'Davomini yuklab bo\'lmadi'**
  String get lawyerTemplatesMoreFailed;

  /// No description provided for @lawyerTemplatesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha shablon yo\'q'**
  String get lawyerTemplatesEmpty;

  /// No description provided for @lawyerTemplatesEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Mavjud hujjat shablonlari shu yerda ko\'rinadi.'**
  String get lawyerTemplatesEmptyText;

  /// No description provided for @lawyerTemplatesNoMatch.
  ///
  /// In uz, this message translates to:
  /// **'«{query}» bo\'yicha hech narsa topilmadi'**
  String lawyerTemplatesNoMatch(String query);

  /// No description provided for @lawyerTemplatesNoMatchText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa so\'z bilan qidirib ko\'ring yoki yo\'nalishni o\'zgartiring.'**
  String get lawyerTemplatesNoMatchText;

  /// No description provided for @lawyerTemplatesOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Shablon faylini ochib bo\'lmadi'**
  String get lawyerTemplatesOpenFailed;

  /// No description provided for @lawyerTemplatesNoFile.
  ///
  /// In uz, this message translates to:
  /// **'Bu shablonning fayli hali yo\'q'**
  String get lawyerTemplatesNoFile;

  /// No description provided for @lawyerTemplatesOpening.
  ///
  /// In uz, this message translates to:
  /// **'Ochilmoqda'**
  String get lawyerTemplatesOpening;

  /// No description provided for @lawyerTemplatesSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Shablon'**
  String get lawyerTemplatesSubtitle;

  /// No description provided for @lawyerTemplatesShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get lawyerTemplatesShare;

  /// No description provided for @lawyerTemplatesShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ulashib bo\'lmadi'**
  String get lawyerTemplatesShareFailed;

  /// No description provided for @lawyersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat va yuristlar'**
  String get lawyersTitle;

  /// No description provided for @lawyersSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get lawyersSearchClear;

  /// No description provided for @lawyersAiThinking.
  ///
  /// In uz, this message translates to:
  /// **'AI mos mutaxassislarni qidirmoqda'**
  String get lawyersAiThinking;

  /// No description provided for @lawyersAiFound.
  ///
  /// In uz, this message translates to:
  /// **'AI {n} ta mos mutaxassis topdi'**
  String lawyersAiFound(int n);

  /// No description provided for @lawyersAiNone.
  ///
  /// In uz, this message translates to:
  /// **'AI bu so\'rov bo\'yicha mos mutaxassis topmadi'**
  String get lawyersAiNone;

  /// No description provided for @lawyersAiDisclaimer.
  ///
  /// In uz, this message translates to:
  /// **'Bu qidiruv faqat mos advokat/yuristlarni topishga yordam beradi, yuridik maslahat emas.'**
  String get lawyersAiDisclaimer;

  /// No description provided for @lawyersAiSuggested.
  ///
  /// In uz, this message translates to:
  /// **'Mos xizmatlar:'**
  String get lawyersAiSuggested;

  /// No description provided for @lawyersAiMatch.
  ///
  /// In uz, this message translates to:
  /// **'{pct}% mos'**
  String lawyersAiMatch(int pct);

  /// No description provided for @lawyersAiPick.
  ///
  /// In uz, this message translates to:
  /// **'AI tanlovi'**
  String get lawyersAiPick;

  /// No description provided for @lawyersCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta mutaxassis'**
  String lawyersCount(int n);

  /// No description provided for @lawyersServiceAutoSeller.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya eng mos mutaxassisni tanlaydi'**
  String get lawyersServiceAutoSeller;

  /// No description provided for @lawyersAreaNoServices.
  ///
  /// In uz, this message translates to:
  /// **'Bu yo\'nalishda hozircha xizmat yo\'q'**
  String get lawyersAreaNoServices;

  /// No description provided for @lawyersAreaNoServicesText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa yo\'nalishni tanlang yoki barcha mutaxassislarni ko\'ring.'**
  String get lawyersAreaNoServicesText;

  /// No description provided for @lawyersEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Mos mutaxassis topilmadi'**
  String get lawyersEmpty;

  /// No description provided for @lawyersEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlarni o\'zgartirib ko\'ring yoki tozalang.'**
  String get lawyersEmptyText;

  /// No description provided for @lawyersEmptyTextAi.
  ///
  /// In uz, this message translates to:
  /// **'Oddiy filtrlar bilan qidirib ko\'ring yoki operatordan yordam so\'rang.'**
  String get lawyersEmptyTextAi;

  /// No description provided for @lawyersLoadMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana ko\'rsatish'**
  String get lawyersLoadMore;

  /// No description provided for @lawyersFilters.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlar'**
  String get lawyersFilters;

  /// No description provided for @lawyersFiltersReset.
  ///
  /// In uz, this message translates to:
  /// **'Filtrlarni tozalash'**
  String get lawyersFiltersReset;

  /// No description provided for @lawyersFiltersShow.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta natijani ko\'rsatish'**
  String lawyersFiltersShow(int n);

  /// No description provided for @lawyersFilterRegion.
  ///
  /// In uz, this message translates to:
  /// **'Hudud'**
  String get lawyersFilterRegion;

  /// No description provided for @lawyersFilterAllRegions.
  ///
  /// In uz, this message translates to:
  /// **'Barcha hududlar'**
  String get lawyersFilterAllRegions;

  /// No description provided for @lawyersFilterSellerType.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis turi'**
  String get lawyersFilterSellerType;

  /// No description provided for @lawyersFilterArea.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish'**
  String get lawyersFilterArea;

  /// No description provided for @lawyersFilterAllAreas.
  ///
  /// In uz, this message translates to:
  /// **'Barcha yo\'nalishlar'**
  String get lawyersFilterAllAreas;

  /// No description provided for @lawyersFilterExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba'**
  String get lawyersFilterExperience;

  /// No description provided for @lawyersFilterExpN.
  ///
  /// In uz, this message translates to:
  /// **'{n}+ yil'**
  String lawyersFilterExpN(int n);

  /// No description provided for @lawyersFilterRating.
  ///
  /// In uz, this message translates to:
  /// **'Reyting'**
  String get lawyersFilterRating;

  /// No description provided for @lawyersFilterAny.
  ///
  /// In uz, this message translates to:
  /// **'Farqi yo\'q'**
  String get lawyersFilterAny;

  /// No description provided for @lawyersFilterLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Tillar'**
  String get lawyersFilterLanguage;

  /// No description provided for @lawyersKindAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get lawyersKindAll;

  /// No description provided for @lawyersRoleAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get lawyersRoleAdvokat;

  /// No description provided for @lawyersRoleYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get lawyersRoleYurist;

  /// No description provided for @lawyersRoleOrganization.
  ///
  /// In uz, this message translates to:
  /// **'Advokat tashkiloti'**
  String get lawyersRoleOrganization;

  /// No description provided for @lawyersCardNewSeller.
  ///
  /// In uz, this message translates to:
  /// **'Hali baholanmagan'**
  String get lawyersCardNewSeller;

  /// No description provided for @lawyersCardReviews.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta baho'**
  String lawyersCardReviews(int count);

  /// No description provided for @lawyersCardExperience.
  ///
  /// In uz, this message translates to:
  /// **'{n} yillik tajriba'**
  String lawyersCardExperience(int n);

  /// No description provided for @lawyersCardServicesMore.
  ///
  /// In uz, this message translates to:
  /// **'+{n} ta'**
  String lawyersCardServicesMore(int n);

  /// No description provided for @lawyersCardBusy.
  ///
  /// In uz, this message translates to:
  /// **'Hozir band'**
  String get lawyersCardBusy;

  /// No description provided for @lawyersCardDetails.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil'**
  String get lawyersCardDetails;

  /// No description provided for @lawyersOnlineNow.
  ///
  /// In uz, this message translates to:
  /// **'Onlayn, hozir faol'**
  String get lawyersOnlineNow;

  /// No description provided for @lawyersVerifiedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tomonidan tasdiqlangan mutaxassis'**
  String get lawyersVerifiedTitle;

  /// No description provided for @lawyersVerifiedDescription.
  ///
  /// In uz, this message translates to:
  /// **'Bu belgi mutaxassis Tezkor Himoya tomonidan 4 bosqichli tekshiruvdan o\'tganini anglatadi.'**
  String get lawyersVerifiedDescription;

  /// No description provided for @lawyersDetailNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis topilmadi'**
  String get lawyersDetailNotFound;

  /// No description provided for @lawyersDetailNotFoundText.
  ///
  /// In uz, this message translates to:
  /// **'Profil olib tashlangan yoki manzil noto\'g\'ri.'**
  String get lawyersDetailNotFoundText;

  /// No description provided for @lawyersDetailBack.
  ///
  /// In uz, this message translates to:
  /// **'Barcha mutaxassislar'**
  String get lawyersDetailBack;

  /// No description provided for @lawyersDetailNoBio.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis o\'zi haqida hali yozmagan.'**
  String get lawyersDetailNoBio;

  /// No description provided for @lawyersServicesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get lawyersServicesTitle;

  /// No description provided for @lawyersServicesLead.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat haqida batafsil bilish uchun uni tanlang.'**
  String get lawyersServicesLead;

  /// No description provided for @lawyersServicesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha xizmat qo\'shilmagan.'**
  String get lawyersServicesEmpty;

  /// No description provided for @lawyersDeliveryDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun ichida'**
  String lawyersDeliveryDays(int n);

  /// No description provided for @lawyersDeliveryHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat ichida'**
  String lawyersDeliveryHours(int n);

  /// No description provided for @lawyersReviewsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar fikri'**
  String get lawyersReviewsTitle;

  /// No description provided for @lawyersReviewsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali sharh yo\'q'**
  String get lawyersReviewsEmpty;

  /// No description provided for @lawyersReviewsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi buyurtmadan keyin sharhlar shu yerda chiqadi.'**
  String get lawyersReviewsEmptyText;

  /// No description provided for @lawyersReviewAnonymous.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get lawyersReviewAnonymous;

  /// No description provided for @lawyersReviewSellerReply.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis javobi'**
  String get lawyersReviewSellerReply;

  /// No description provided for @lawyersStatAdvocacy.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik tajribasi'**
  String get lawyersStatAdvocacy;

  /// No description provided for @lawyersStatPrior.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlikdan oldingi tajriba'**
  String get lawyersStatPrior;

  /// No description provided for @lawyersStatYears.
  ///
  /// In uz, this message translates to:
  /// **'{n} yil'**
  String lawyersStatYears(int n);

  /// No description provided for @lawyersStatRating.
  ///
  /// In uz, this message translates to:
  /// **'Reyting'**
  String get lawyersStatRating;

  /// No description provided for @lawyersStatExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba'**
  String get lawyersStatExperience;

  /// No description provided for @lawyersStatCases.
  ///
  /// In uz, this message translates to:
  /// **'Yuritgan ishlari'**
  String get lawyersStatCases;

  /// No description provided for @lawyersStatSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Muvaffaqiyatli ishlari'**
  String get lawyersStatSuccess;

  /// No description provided for @lawyersStatCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Bajargan buyurtmalari'**
  String get lawyersStatCompleted;

  /// No description provided for @lawyersPrivateChatOpen.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get lawyersPrivateChatOpen;

  /// No description provided for @lawyersAchievementsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kasbiy yutuqlar'**
  String get lawyersAchievementsTitle;

  /// No description provided for @lawyersAchievementsVerified.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tasdiqlagan'**
  String get lawyersAchievementsVerified;

  /// No description provided for @lawyersAchievementsVerifiedOn.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tasdiqlagan · {date}'**
  String lawyersAchievementsVerifiedOn(String date);

  /// No description provided for @lawyersShowMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana ko\'rsatish'**
  String get lawyersShowMore;

  /// No description provided for @lawyersRatingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Reyting qanday hisoblangan'**
  String get lawyersRatingTitle;

  /// No description provided for @lawyersRatingLead.
  ///
  /// In uz, this message translates to:
  /// **'Faqat yakunlangan xizmatlar hisobga olinadi. Har bir omil 100 balldan baholanadi.'**
  String get lawyersRatingLead;

  /// No description provided for @lawyersRatingReviews.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta baho'**
  String lawyersRatingReviews(int n);

  /// No description provided for @lawyersRatingUnratedWhy.
  ///
  /// In uz, this message translates to:
  /// **'Real baholar yetarli emas'**
  String get lawyersRatingUnratedWhy;

  /// No description provided for @lawyersRatingRanking.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdagi o\'rin bali'**
  String get lawyersRatingRanking;

  /// No description provided for @lawyersRatingFactorClientReviews.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz baholari'**
  String get lawyersRatingFactorClientReviews;

  /// No description provided for @lawyersRatingFactorCompletion.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get lawyersRatingFactorCompletion;

  /// No description provided for @lawyersRatingFactorAcceptance.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish darajasi'**
  String get lawyersRatingFactorAcceptance;

  /// No description provided for @lawyersRatingFactorResponse.
  ///
  /// In uz, this message translates to:
  /// **'Javob tezligi'**
  String get lawyersRatingFactorResponse;

  /// No description provided for @lawyersRatingFactorExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba'**
  String get lawyersRatingFactorExperience;

  /// No description provided for @lawyersRatingFactorAchievements.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan yutuqlar'**
  String get lawyersRatingFactorAchievements;

  /// No description provided for @lawyersRatingFactorOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa omil'**
  String get lawyersRatingFactorOther;

  /// No description provided for @lawyersRatingCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get lawyersRatingCompleted;

  /// No description provided for @lawyersRatingResponse.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha javob vaqti'**
  String get lawyersRatingResponse;

  /// No description provided for @lawyersRatingMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String lawyersRatingMinutes(int n);

  /// No description provided for @lawyersRatingHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat'**
  String lawyersRatingHours(String n);

  /// No description provided for @lawyersRatingExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba'**
  String get lawyersRatingExperience;

  /// No description provided for @lawyersRatingYears.
  ///
  /// In uz, this message translates to:
  /// **'{n} yil'**
  String lawyersRatingYears(int n);

  /// No description provided for @lawyersRatingNoExperience.
  ///
  /// In uz, this message translates to:
  /// **'Hali tasdiqlanmagan'**
  String get lawyersRatingNoExperience;

  /// No description provided for @lawyersRatingCalculatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Hisoblangan: {date}'**
  String lawyersRatingCalculatedAt(String date);

  /// No description provided for @lawyersServiceSeller.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis'**
  String get lawyersServiceSeller;

  /// No description provided for @lawyersServiceStale.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis bu xizmatni endi ko\'rsatmaydi.'**
  String get lawyersServiceStale;

  /// No description provided for @lawyersLangUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get lawyersLangUz;

  /// No description provided for @lawyersLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get lawyersLangRu;

  /// No description provided for @lawyersLangEn.
  ///
  /// In uz, this message translates to:
  /// **'Inglizcha'**
  String get lawyersLangEn;

  /// No description provided for @lawyersRegionSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand'**
  String get lawyersRegionSamarkand;

  /// No description provided for @lawyersLegalLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat huquqi'**
  String get lawyersLegalLabor;

  /// No description provided for @lawyersLegalFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila huquqi'**
  String get lawyersLegalFamily;

  /// No description provided for @lawyersLegalProperty.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulk'**
  String get lawyersLegalProperty;

  /// No description provided for @lawyersLegalTraffic.
  ///
  /// In uz, this message translates to:
  /// **'Avtoavariya (YTH)'**
  String get lawyersLegalTraffic;

  /// No description provided for @lawyersLegalBusiness.
  ///
  /// In uz, this message translates to:
  /// **'Biznes va soliq'**
  String get lawyersLegalBusiness;

  /// No description provided for @lawyersLegalInheritance.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get lawyersLegalInheritance;

  /// No description provided for @lawyersLegalCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get lawyersLegalCriminal;

  /// No description provided for @lawyersLegalConsumer.
  ///
  /// In uz, this message translates to:
  /// **'Iste\'molchi huquqlari'**
  String get lawyersLegalConsumer;

  /// No description provided for @lawyersSpecCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy ishlar'**
  String get lawyersSpecCriminal;

  /// No description provided for @lawyersSpecEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy ishlar'**
  String get lawyersSpecEconomic;

  /// No description provided for @lawyersSpecCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik ishlari'**
  String get lawyersSpecCivil;

  /// No description provided for @lawyersSpecFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila ishlari'**
  String get lawyersSpecFamily;

  /// No description provided for @lawyersSpecLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat nizolari'**
  String get lawyersSpecLabor;

  /// No description provided for @lawyersSpecAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get lawyersSpecAdministrative;

  /// No description provided for @lawyersSpecTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq nizolari'**
  String get lawyersSpecTax;

  /// No description provided for @lawyersSpecIp.
  ///
  /// In uz, this message translates to:
  /// **'Intellektual mulk'**
  String get lawyersSpecIp;

  /// No description provided for @lawyersSpecMigration.
  ///
  /// In uz, this message translates to:
  /// **'Migratsiya va fuqarolik'**
  String get lawyersSpecMigration;

  /// No description provided for @lawyersSpecRealEstate.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulk'**
  String get lawyersSpecRealEstate;

  /// No description provided for @lawyersCatOilaVaNikoh.
  ///
  /// In uz, this message translates to:
  /// **'Oila va nikoh'**
  String get lawyersCatOilaVaNikoh;

  /// No description provided for @lawyersCatUyJoyVaKochmasMulk.
  ///
  /// In uz, this message translates to:
  /// **'Uy-joy va ko‘chmas mulk'**
  String get lawyersCatUyJoyVaKochmasMulk;

  /// No description provided for @lawyersCatQarzPulVaUndirish.
  ///
  /// In uz, this message translates to:
  /// **'Qarz, pul va undirish'**
  String get lawyersCatQarzPulVaUndirish;

  /// No description provided for @lawyersCatSudVaNizolar.
  ///
  /// In uz, this message translates to:
  /// **'Sud va nizolar'**
  String get lawyersCatSudVaNizolar;

  /// No description provided for @lawyersCatJinoyatIshlari.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get lawyersCatJinoyatIshlari;

  /// No description provided for @lawyersCatMamuriyIshlar.
  ///
  /// In uz, this message translates to:
  /// **'Ma’muriy ishlar'**
  String get lawyersCatMamuriyIshlar;

  /// No description provided for @lawyersCatMehnatQonunchiligi.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat qonunchiligi'**
  String get lawyersCatMehnatQonunchiligi;

  /// No description provided for @lawyersCatBiznesOchishVaKompaniya.
  ///
  /// In uz, this message translates to:
  /// **'Biznes ochish va kompaniya'**
  String get lawyersCatBiznesOchishVaKompaniya;

  /// No description provided for @lawyersCatShartnomalar.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomalar'**
  String get lawyersCatShartnomalar;

  /// No description provided for @lawyersCatSoliqVaBojxona.
  ///
  /// In uz, this message translates to:
  /// **'Soliq va bojxona'**
  String get lawyersCatSoliqVaBojxona;

  /// No description provided for @lawyersCatHujjatVaArizalar.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat va arizalar'**
  String get lawyersCatHujjatVaArizalar;

  /// No description provided for @lawyersCatDavlatOrganlariBilanNizolar.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organlari bilan nizolar'**
  String get lawyersCatDavlatOrganlariBilanNizolar;

  /// No description provided for @lawyersCatMeros.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get lawyersCatMeros;

  /// No description provided for @lawyersCatZararVaIstemolchiHuquqlari.
  ///
  /// In uz, this message translates to:
  /// **'Zarar va iste’molchi huquqlari'**
  String get lawyersCatZararVaIstemolchiHuquqlari;

  /// No description provided for @lawyersCatTadbirkorlikVaBiznesHimoyasi.
  ///
  /// In uz, this message translates to:
  /// **'Tadbirkorlik va biznes himoyasi'**
  String get lawyersCatTadbirkorlikVaBiznesHimoyasi;

  /// No description provided for @lawyersCatBrendIntellektualMulkVaInternet.
  ///
  /// In uz, this message translates to:
  /// **'Brend, intellektual mulk va internet'**
  String get lawyersCatBrendIntellektualMulkVaInternet;

  /// No description provided for @lawyersCatXorijVizaVaMigratsiya.
  ///
  /// In uz, this message translates to:
  /// **'Xorij, viza va migratsiya'**
  String get lawyersCatXorijVizaVaMigratsiya;

  /// No description provided for @lawyersCatIqtisodBiznesVaQardorilikaOidIshlar.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisod, biznes va qarzdorlikka oid ishlar'**
  String get lawyersCatIqtisodBiznesVaQardorilikaOidIshlar;

  /// No description provided for @lawyersCatLegalDocCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy'**
  String get lawyersCatLegalDocCriminal;

  /// No description provided for @lawyersCatLegalDocAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma’muriy'**
  String get lawyersCatLegalDocAdministrative;

  /// Qidiruv maydoni yo'riqnomasi variantlari — uzunidan qisqasiga, har biri alohida qatorda; maydonga bir qatorda to'liq sig'adigan eng uzuni ko'rsatiladi (HintFit).
  ///
  /// In uz, this message translates to:
  /// **'Muammo, xizmat yoki ism\nXizmat yoki ism\nQidirish'**
  String get lawyersSearchShort;

  /// No description provided for @lawyersAboutTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis haqida'**
  String get lawyersAboutTitle;

  /// No description provided for @lawyersReadMore.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil o\'qish'**
  String get lawyersReadMore;

  /// No description provided for @lawyersReadLess.
  ///
  /// In uz, this message translates to:
  /// **'Yig\'ish'**
  String get lawyersReadLess;

  /// No description provided for @lawyersCardServicesCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta xizmat'**
  String lawyersCardServicesCount(int n);

  /// No description provided for @lawyersAllSpecialists.
  ///
  /// In uz, this message translates to:
  /// **'Barcha mutaxassislar'**
  String get lawyersAllSpecialists;

  /// No description provided for @lawyersLangKaa.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpoqcha'**
  String get lawyersLangKaa;

  /// No description provided for @lawyersLangTr.
  ///
  /// In uz, this message translates to:
  /// **'Turkcha'**
  String get lawyersLangTr;

  /// No description provided for @lawyersLangAr.
  ///
  /// In uz, this message translates to:
  /// **'Arabcha'**
  String get lawyersLangAr;

  /// No description provided for @lawyersSpecialistsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassislar'**
  String get lawyersSpecialistsTitle;

  /// No description provided for @lawyersDutyLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor navbatchi advokat'**
  String get lawyersDutyLawyer;

  /// No description provided for @lawyersDutyBadge.
  ///
  /// In uz, this message translates to:
  /// **'24/7'**
  String get lawyersDutyBadge;

  /// No description provided for @lawyersCategoriesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalishlar hozircha yo\'q'**
  String get lawyersCategoriesEmpty;

  /// No description provided for @lawyersCategorySpecialists.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassislar'**
  String get lawyersCategorySpecialists;

  /// No description provided for @lawyersServiceTermTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat ko\'rsatish muddati'**
  String get lawyersServiceTermTitle;

  /// No description provided for @lawyersServiceDocsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatni olish uchun kerakli hujjatlar'**
  String get lawyersServiceDocsTitle;

  /// No description provided for @lawyersServiceDocsCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta hujjat'**
  String lawyersServiceDocsCount(int n);

  /// No description provided for @lawyersServiceDocsNone.
  ///
  /// In uz, this message translates to:
  /// **'Talab qilinmaydi'**
  String get lawyersServiceDocsNone;

  /// No description provided for @lawyersServiceAbout.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat haqida batafsil'**
  String get lawyersServiceAbout;

  /// No description provided for @lawyersServiceAboutTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat haqida'**
  String get lawyersServiceAboutTitle;

  /// No description provided for @lawyersServiceFormat.
  ///
  /// In uz, this message translates to:
  /// **'Format'**
  String get lawyersServiceFormat;

  /// No description provided for @lawyersServiceFormatOnline.
  ///
  /// In uz, this message translates to:
  /// **'Onlayn'**
  String get lawyersServiceFormatOnline;

  /// No description provided for @lawyersServiceFormatOffline.
  ///
  /// In uz, this message translates to:
  /// **'Oflayn (yuzma-yuz)'**
  String get lawyersServiceFormatOffline;

  /// No description provided for @lawyersServiceFormatHybrid.
  ///
  /// In uz, this message translates to:
  /// **'Onlayn yoki oflayn'**
  String get lawyersServiceFormatHybrid;

  /// No description provided for @lawyersServiceExecutor.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi'**
  String get lawyersServiceExecutor;

  /// No description provided for @lawyersServiceExecLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get lawyersServiceExecLawyer;

  /// No description provided for @lawyersServiceExecAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get lawyersServiceExecAdvocate;

  /// No description provided for @lawyersServiceExecAny.
  ///
  /// In uz, this message translates to:
  /// **'Yurist yoki advokat'**
  String get lawyersServiceExecAny;

  /// No description provided for @lawyersServiceExecCallCenter.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi yurist'**
  String get lawyersServiceExecCallCenter;

  /// No description provided for @lawyersServiceExecAi.
  ///
  /// In uz, this message translates to:
  /// **'TH AI'**
  String get lawyersServiceExecAi;

  /// No description provided for @lawyersServiceExecConstructor.
  ///
  /// In uz, this message translates to:
  /// **'O\'zingiz, tayyor shablon bilan'**
  String get lawyersServiceExecConstructor;

  /// No description provided for @lawyersServiceExecClient.
  ///
  /// In uz, this message translates to:
  /// **'O\'zingiz, yo\'riqnoma bilan'**
  String get lawyersServiceExecClient;

  /// No description provided for @lawyersServiceExecMulti.
  ///
  /// In uz, this message translates to:
  /// **'Bir nechta mutaxassis'**
  String get lawyersServiceExecMulti;

  /// No description provided for @lawyersServiceSellerNote.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis izohi'**
  String get lawyersServiceSellerNote;

  /// No description provided for @lawyersServiceAdvokatOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat advokat'**
  String get lawyersServiceAdvokatOnly;

  /// No description provided for @lawyersServiceDays.
  ///
  /// In uz, this message translates to:
  /// **'{value} kun ichida'**
  String lawyersServiceDays(String value);

  /// No description provided for @lawyersServiceGone.
  ///
  /// In uz, this message translates to:
  /// **'Bu xizmat hozircha mavjud emas.'**
  String get lawyersServiceGone;

  /// No description provided for @lawyersServiceReviewsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis bahosi va sharhlar'**
  String get lawyersServiceReviewsTitle;

  /// No description provided for @lawyersServiceOffersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bu xizmatni ko\'rsatadigan mutaxassislar'**
  String get lawyersServiceOffersTitle;

  /// No description provided for @lawyersServiceShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get lawyersServiceShare;

  /// No description provided for @lawyersServiceShareText.
  ///
  /// In uz, this message translates to:
  /// **'{service} — {name} (Tezkor Himoya)'**
  String lawyersServiceShareText(String service, String name);

  /// No description provided for @lawyersCatalogAutoPick.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassisni Tezkor Himoya tanlaydi'**
  String get lawyersCatalogAutoPick;

  /// No description provided for @legalTitle.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy hujjatlar'**
  String get legalTitle;

  /// No description provided for @legalIndexSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya platformasidan foydalanishni tartibga soluvchi amaldagi hujjatlar.'**
  String get legalIndexSubtitle;

  /// No description provided for @legalVersion.
  ///
  /// In uz, this message translates to:
  /// **'Versiya {version}'**
  String legalVersion(String version);

  /// No description provided for @legalEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha e\'lon qilingan hujjatlar yo\'q.'**
  String get legalEmpty;

  /// No description provided for @legalNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu hujjat hozir amalda emas yoki boshqa manzilga ko\'chirilgan.'**
  String get legalNotFound;

  /// No description provided for @legalLoadError.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar ro\'yxatini yuklab bo\'lmadi.'**
  String get legalLoadError;

  /// No description provided for @legalFallbackNote.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat o\'zbek tilida ko\'rsatilmoqda: {language} tarjimasi hali e\'lon qilinmagan.'**
  String legalFallbackNote(String language);

  /// No description provided for @legalFallbackShort.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbek tilida'**
  String get legalFallbackShort;

  /// No description provided for @legalLangRu.
  ///
  /// In uz, this message translates to:
  /// **'ruscha'**
  String get legalLangRu;

  /// No description provided for @legalLangEn.
  ///
  /// In uz, this message translates to:
  /// **'inglizcha'**
  String get legalLangEn;

  /// No description provided for @legalDocTerms.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanish shartlari'**
  String get legalDocTerms;

  /// No description provided for @legalDocPrivacy.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiylik siyosati'**
  String get legalDocPrivacy;

  /// No description provided for @legalDocOffer.
  ///
  /// In uz, this message translates to:
  /// **'Foydalanuvchi ofertasi'**
  String get legalDocOffer;

  /// No description provided for @legalDocCookie.
  ///
  /// In uz, this message translates to:
  /// **'Cookie siyosati'**
  String get legalDocCookie;

  /// No description provided for @legalDocRemoteAssistance.
  ///
  /// In uz, this message translates to:
  /// **'Masofaviy yordamga rozilik'**
  String get legalDocRemoteAssistance;

  /// No description provided for @legalDocRules.
  ///
  /// In uz, this message translates to:
  /// **'Platforma qoidalari'**
  String get legalDocRules;

  /// No description provided for @legalDocPersonalData.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy ma\'lumotlarni qayta ishlashga rozilik'**
  String get legalDocPersonalData;

  /// No description provided for @legalTermsHint.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoyadan foydalanish bo\'yicha asosiy hujjatlar shu yerda jamlangan. O\'qish uchun hujjatni bosing.'**
  String get legalTermsHint;

  /// No description provided for @legalTermsCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta hujjat}}'**
  String legalTermsCount(int count);

  /// No description provided for @legalGateTitle.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy hujjatlarni qabul qiling'**
  String get legalGateTitle;

  /// No description provided for @legalGateTitleUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy hujjatlar yangilandi'**
  String get legalGateTitleUpdated;

  /// No description provided for @legalGateText.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoyadan foydalanishni davom ettirish uchun quyidagi hujjatlarning amaldagi versiyalari bilan tanishing va ularni qabul qiling.'**
  String get legalGateText;

  /// No description provided for @legalGateAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish va davom etish'**
  String get legalGateAccept;

  /// No description provided for @legalGateLogout.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get legalGateLogout;

  /// No description provided for @legalGateSos.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam kerakmi? SOS'**
  String get legalGateSos;

  /// No description provided for @legalGateEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilinadigan hujjatlar ro\'yxati hali yuklanmadi.'**
  String get legalGateEmpty;

  /// No description provided for @legalGateAgree.
  ///
  /// In uz, this message translates to:
  /// **'Yuqoridagi hujjatlar bilan tanishdim va ularga roziman'**
  String get legalGateAgree;

  /// No description provided for @meetingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvlar'**
  String get meetingsTitle;

  /// No description provided for @meetingsNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi uchrashuv'**
  String get meetingsNew;

  /// No description provided for @meetingsFilterActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get meetingsFilterActive;

  /// No description provided for @meetingsFilterScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan'**
  String get meetingsFilterScheduled;

  /// No description provided for @meetingsFilterPast.
  ///
  /// In uz, this message translates to:
  /// **'O\'tgan'**
  String get meetingsFilterPast;

  /// No description provided for @meetingsHistory.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqlar tarixi'**
  String get meetingsHistory;

  /// No description provided for @meetingsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali uchrashuv yo\'q'**
  String get meetingsEmptyTitle;

  /// No description provided for @meetingsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Boshlagan yoki taklif qilingan uchrashuvlaringiz shu yerda ko\'rinadi.'**
  String get meetingsEmptyText;

  /// No description provided for @meetingsEmptyActive.
  ///
  /// In uz, this message translates to:
  /// **'Hozir faol uchrashuv yo\'q.'**
  String get meetingsEmptyActive;

  /// No description provided for @meetingsEmptyScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan uchrashuv yo\'q.'**
  String get meetingsEmptyScheduled;

  /// No description provided for @meetingsEmptyPast.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan uchrashuvlar shu yerda ko\'rinadi.'**
  String get meetingsEmptyPast;

  /// No description provided for @meetingsUnavailableTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvlar hozircha mavjud emas'**
  String get meetingsUnavailableTitle;

  /// No description provided for @meetingsUnavailableText.
  ///
  /// In uz, this message translates to:
  /// **'Birozdan keyin qayta urinib ko\'ring.'**
  String get meetingsUnavailableText;

  /// No description provided for @meetingsClosed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvlar hisobingiz tasdiqlangandan keyin ochiladi.'**
  String get meetingsClosed;

  /// No description provided for @meetingsUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Nomsiz uchrashuv'**
  String get meetingsUntitled;

  /// No description provided for @meetingsHostedByYou.
  ///
  /// In uz, this message translates to:
  /// **'Siz tashkilotchisiz'**
  String get meetingsHostedByYou;

  /// No description provided for @meetingsHostedBy.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilotchi: {name}'**
  String meetingsHostedBy(String name);

  /// No description provided for @meetingsParticipants.
  ///
  /// In uz, this message translates to:
  /// **'{n} ishtirokchi'**
  String meetingsParticipants(int n);

  /// No description provided for @meetingsJoin.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shilish'**
  String get meetingsJoin;

  /// No description provided for @meetingsRejoin.
  ///
  /// In uz, this message translates to:
  /// **'Qayta kirish'**
  String get meetingsRejoin;

  /// No description provided for @meetingsStateLive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get meetingsStateLive;

  /// No description provided for @meetingsSince.
  ///
  /// In uz, this message translates to:
  /// **'{time} dan beri'**
  String meetingsSince(String time);

  /// No description provided for @meetingsOpensAt.
  ///
  /// In uz, this message translates to:
  /// **'{time} da ochiladi'**
  String meetingsOpensAt(String time);

  /// No description provided for @meetingsOpensOn.
  ///
  /// In uz, this message translates to:
  /// **'{date} da ochiladi'**
  String meetingsOpensOn(String date);

  /// No description provided for @meetingsStartsInMin.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqadan keyin'**
  String meetingsStartsInMin(int n);

  /// No description provided for @meetingsStartsInHour.
  ///
  /// In uz, this message translates to:
  /// **'{n} soatdan keyin'**
  String meetingsStartsInHour(int n);

  /// No description provided for @meetingsStartsInDay.
  ///
  /// In uz, this message translates to:
  /// **'{n} kundan keyin'**
  String meetingsStartsInDay(int n);

  /// No description provided for @meetingsJoinClosed.
  ///
  /// In uz, this message translates to:
  /// **'Hozir qo\'shilib bo\'lmaydi'**
  String get meetingsJoinClosed;

  /// No description provided for @meetingsReady.
  ///
  /// In uz, this message translates to:
  /// **'Boshlanish vaqti keldi'**
  String get meetingsReady;

  /// No description provided for @meetingsEnded.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan'**
  String get meetingsEnded;

  /// No description provided for @meetingsEndedFor.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan · {duration}'**
  String meetingsEndedFor(String duration);

  /// No description provided for @meetingsCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get meetingsCancelled;

  /// No description provided for @meetingsExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan'**
  String get meetingsExpired;

  /// No description provided for @meetingsMissed.
  ///
  /// In uz, this message translates to:
  /// **'Javobsiz'**
  String get meetingsMissed;

  /// No description provided for @meetingsResumeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davom etmoqda. Qaytasizmi?'**
  String get meetingsResumeTitle;

  /// No description provided for @meetingsResumeAction.
  ///
  /// In uz, this message translates to:
  /// **'Qaytish'**
  String get meetingsResumeAction;

  /// No description provided for @meetingsJoinFailed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga ulanib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get meetingsJoinFailed;

  /// No description provided for @meetingsVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get meetingsVideo;

  /// No description provided for @meetingsAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio'**
  String get meetingsAudio;

  /// No description provided for @meetingsNewLead.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'p ishtirokchili video uchrashuv oching va odamlarni taklif qiling.'**
  String get meetingsNewLead;

  /// No description provided for @meetingsNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv nomi'**
  String get meetingsNameLabel;

  /// No description provided for @meetingsNameHint.
  ///
  /// In uz, this message translates to:
  /// **'masalan, Ish bo\'yicha maslahat'**
  String get meetingsNameHint;

  /// No description provided for @meetingsNameAuto.
  ///
  /// In uz, this message translates to:
  /// **'Yozilmasa: {title}'**
  String meetingsNameAuto(String title);

  /// No description provided for @meetingsPeopleLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilar'**
  String get meetingsPeopleLabel;

  /// No description provided for @meetingsPeopleAdd.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchi qo\'shish'**
  String get meetingsPeopleAdd;

  /// No description provided for @meetingsPeopleMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana qo\'shish'**
  String get meetingsPeopleMore;

  /// No description provided for @meetingsPeopleNeed.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 1 ta ishtirokchi tanlang.'**
  String get meetingsPeopleNeed;

  /// No description provided for @meetingsPeopleRemove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash: {name}'**
  String meetingsPeopleRemove(String name);

  /// No description provided for @meetingsSellerHint.
  ///
  /// In uz, this message translates to:
  /// **'Siz tashkilotchi bo\'lasiz. Mijozlaringiz va advokatlar, yuristlar orasidan ism yoki telefon bo\'yicha qidiring.'**
  String get meetingsSellerHint;

  /// No description provided for @meetingsOrderCallsHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bilan qo\'ng\'iroqni buyurtma chatidan boshlang.'**
  String get meetingsOrderCallsHint;

  /// No description provided for @meetingsLimit.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv {n} daqiqagacha davom etadi'**
  String meetingsLimit(int n);

  /// No description provided for @meetingsStart.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvni boshlash'**
  String get meetingsStart;

  /// No description provided for @meetingsDefaultTitle.
  ///
  /// In uz, this message translates to:
  /// **'{name} bilan video uchrashuv'**
  String meetingsDefaultTitle(String name);

  /// No description provided for @meetingsDefaultTitleMore.
  ///
  /// In uz, this message translates to:
  /// **'{name} va yana {n} kishi bilan video uchrashuv'**
  String meetingsDefaultTitleMore(String name, int n);

  /// No description provided for @meetingsDefaultTitleNoName.
  ///
  /// In uz, this message translates to:
  /// **'Video uchrashuv'**
  String get meetingsDefaultTitleNoName;

  /// No description provided for @meetingsNoPermission.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv ochish uchun ruxsat yo\'q.'**
  String get meetingsNoPermission;

  /// No description provided for @meetingsBackendMissing.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat hali yoqilmagan.'**
  String get meetingsBackendMissing;

  /// No description provided for @meetingsStartFailed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv boshlanmadi'**
  String get meetingsStartFailed;

  /// No description provided for @meetingsPickTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishtirokchilarni tanlang'**
  String get meetingsPickTitle;

  /// No description provided for @meetingsPickSearch.
  ///
  /// In uz, this message translates to:
  /// **'Ism, telefon yoki ID'**
  String get meetingsPickSearch;

  /// No description provided for @meetingsPickHint.
  ///
  /// In uz, this message translates to:
  /// **'Ism, telefon yoki Tezkor Himoya ID yozing.'**
  String get meetingsPickHint;

  /// No description provided for @meetingsPickEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hech kim topilmadi'**
  String get meetingsPickEmpty;

  /// No description provided for @meetingsPeopleSearchClosed.
  ///
  /// In uz, this message translates to:
  /// **'Odam qidirish hisobingiz uchun yopiq.'**
  String get meetingsPeopleSearchClosed;

  /// No description provided for @meetingsPickDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get meetingsPickDone;

  /// No description provided for @meetingsPickDoneCount.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor · {n}'**
  String meetingsPickDoneCount(int n);

  /// No description provided for @meetingsPickSelected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan'**
  String get meetingsPickSelected;

  /// No description provided for @meetingsRoleClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get meetingsRoleClient;

  /// No description provided for @meetingsRoleAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get meetingsRoleAdvokat;

  /// No description provided for @meetingsRoleYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get meetingsRoleYurist;

  /// No description provided for @meetingsRoleOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator'**
  String get meetingsRoleOperator;

  /// No description provided for @meetingsLogOutgoing.
  ///
  /// In uz, this message translates to:
  /// **'Chiquvchi'**
  String get meetingsLogOutgoing;

  /// No description provided for @meetingsLogAnswered.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilingan'**
  String get meetingsLogAnswered;

  /// No description provided for @meetingsLogDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get meetingsLogDeclined;

  /// No description provided for @meetingsLogMissed.
  ///
  /// In uz, this message translates to:
  /// **'Javobsiz'**
  String get meetingsLogMissed;

  /// No description provided for @meetingsLogRinging.
  ///
  /// In uz, this message translates to:
  /// **'Davom etmoqda'**
  String get meetingsLogRinging;

  /// No description provided for @meetingsLogToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get meetingsLogToday;

  /// No description provided for @meetingsLogYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get meetingsLogYesterday;

  /// No description provided for @meetingsLogEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqlar hali yo\'q'**
  String get meetingsLogEmptyTitle;

  /// No description provided for @meetingsLogEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq va uchrashuvlaringiz shu yerda ko\'rinadi.'**
  String get meetingsLogEmptyText;

  /// No description provided for @meetingsLogOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get meetingsLogOpenChat;

  /// No description provided for @meetingsJoining.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga ulanmoqda…'**
  String get meetingsJoining;

  /// No description provided for @meetingsJoinEndedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv tugagan'**
  String get meetingsJoinEndedTitle;

  /// No description provided for @meetingsJoinEndedText.
  ///
  /// In uz, this message translates to:
  /// **'Bu uchrashuv allaqachon tugagan yoki bekor qilingan.'**
  String get meetingsJoinEndedText;

  /// No description provided for @meetingsJoinNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv topilmadi yoki sizga ochiq emas.'**
  String get meetingsJoinNotFound;

  /// No description provided for @meetingsDurSec.
  ///
  /// In uz, this message translates to:
  /// **'{n} soniya'**
  String meetingsDurSec(int n);

  /// No description provided for @meetingsDurMin.
  ///
  /// In uz, this message translates to:
  /// **'{n} daq'**
  String meetingsDurMin(int n);

  /// No description provided for @meetingsDurHour.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat'**
  String meetingsDurHour(int n);

  /// No description provided for @navWorkspaceScanner.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat skaneri'**
  String get navWorkspaceScanner;

  /// No description provided for @newOrderArrivedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizga yangi buyurtma keldi'**
  String get newOrderArrivedTitle;

  /// No description provided for @newOrderOfferTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizga mos yangi buyurtma'**
  String get newOrderOfferTitle;

  /// No description provided for @newOrderSoonTitle.
  ///
  /// In uz, this message translates to:
  /// **'Javob uchun {minutes} daqiqa qoldi'**
  String newOrderSoonTitle(int minutes);

  /// No description provided for @newOrderLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get newOrderLater;

  /// No description provided for @newOrderOthers.
  ///
  /// In uz, this message translates to:
  /// **'Yana {count} ta yangi buyurtma'**
  String newOrderOthers(int count);

  /// No description provided for @newOrderGoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Endi javob kerak emas'**
  String get newOrderGoneTitle;

  /// No description provided for @newOrderGoneText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa joyda hal bo\'ldi'**
  String get newOrderGoneText;

  /// No description provided for @newOrderBannerTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma'**
  String get newOrderBannerTitle;

  /// No description provided for @newOrderBannerOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rish'**
  String get newOrderBannerOpen;

  /// No description provided for @newOrderUrgentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sizga Tezkor so\'rov biriktirildi'**
  String get newOrderUrgentTitle;

  /// No description provided for @newOrderUrgentText.
  ///
  /// In uz, this message translates to:
  /// **'Ochib, mijoz bilan bog\'laning'**
  String get newOrderUrgentText;

  /// No description provided for @newOrderDocTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi hujjat so\'rovi'**
  String get newOrderDocTitle;

  /// No description provided for @newOrderDocText.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi olgan advokat bajaradi'**
  String get newOrderDocText;

  /// No description provided for @newOrderLiveAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilindi'**
  String get newOrderLiveAccepted;

  /// No description provided for @newOrderLiveDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma rad etildi'**
  String get newOrderLiveDeclined;

  /// No description provided for @newOrderLiveTaken.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani boshqa mutaxassis oldi'**
  String get newOrderLiveTaken;

  /// No description provided for @newOrderLiveReassigned.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa mutaxassisga o\'tdi'**
  String get newOrderLiveReassigned;

  /// No description provided for @newOrderRevokedText.
  ///
  /// In uz, this message translates to:
  /// **'Endi bu buyurtmaga javob berish shart emas.'**
  String get newOrderRevokedText;

  /// No description provided for @newOrderLiveCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi'**
  String get newOrderLiveCancelled;

  /// No description provided for @newOrderLiveClosed.
  ///
  /// In uz, this message translates to:
  /// **'Endi javob kerak emas'**
  String get newOrderLiveClosed;

  /// No description provided for @newOrderLiveMore.
  ///
  /// In uz, this message translates to:
  /// **'+{count} buyurtma'**
  String newOrderLiveMore(int count);

  /// No description provided for @newOrderLiveAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javob berish'**
  String get newOrderLiveAnswer;

  /// No description provided for @notificationsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalar'**
  String get notificationsTitle;

  /// No description provided for @notificationsSettings.
  ///
  /// In uz, this message translates to:
  /// **'Xabarnoma sozlamalari'**
  String get notificationsSettings;

  /// No description provided for @notificationsMarkAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasini o‘qilgan'**
  String get notificationsMarkAll;

  /// No description provided for @notificationsMarkShown.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rsatilganlarni o\'qilgan'**
  String get notificationsMarkShown;

  /// No description provided for @notificationsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalar yo‘q.\nIshlaringiz haqidagi yangiliklar shu yerda ko‘rinadi.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsNoMatch.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda bildirishnoma yo\'q.\nBoshqa bo\'limni tanlang.'**
  String get notificationsNoMatch;

  /// No description provided for @notificationsUnreadCount.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta o\'qilmagan'**
  String notificationsUnreadCount(int count);

  /// No description provided for @notificationsCatAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get notificationsCatAll;

  /// No description provided for @notificationsCatOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get notificationsCatOrders;

  /// No description provided for @notificationsCatChat.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get notificationsCatChat;

  /// No description provided for @notificationsCatDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get notificationsCatDocuments;

  /// No description provided for @notificationsCatSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya'**
  String get notificationsCatSystem;

  /// No description provided for @notificationsVia.
  ///
  /// In uz, this message translates to:
  /// **'{list} orqali'**
  String notificationsVia(String list);

  /// No description provided for @notificationsChannelInApp.
  ///
  /// In uz, this message translates to:
  /// **'Ilova ichida'**
  String get notificationsChannelInApp;

  /// No description provided for @notificationsChannelPush.
  ///
  /// In uz, this message translates to:
  /// **'Push'**
  String get notificationsChannelPush;

  /// No description provided for @notificationsChannelTelegram.
  ///
  /// In uz, this message translates to:
  /// **'Telegram'**
  String get notificationsChannelTelegram;

  /// No description provided for @notificationsChannelEmail.
  ///
  /// In uz, this message translates to:
  /// **'Email'**
  String get notificationsChannelEmail;

  /// No description provided for @notificationsChannelSms.
  ///
  /// In uz, this message translates to:
  /// **'SMS'**
  String get notificationsChannelSms;

  /// No description provided for @notificationsChannelSecureChat.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chat'**
  String get notificationsChannelSecureChat;

  /// No description provided for @notificationsChannelMeetingInvite.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv taklifi'**
  String get notificationsChannelMeetingInvite;

  /// No description provided for @notificationsDeliveryDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazildi'**
  String get notificationsDeliveryDelivered;

  /// No description provided for @notificationsDeliveryPending.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazilishi kutilmoqda'**
  String get notificationsDeliveryPending;

  /// No description provided for @notificationsDeliveryFailed.
  ///
  /// In uz, this message translates to:
  /// **'Yetkazilmadi'**
  String get notificationsDeliveryFailed;

  /// No description provided for @notificationsDeliveryUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Holati noma\'lum'**
  String get notificationsDeliveryUnknown;

  /// No description provided for @notificationsChatBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Xabar moderatsiya tekshiruviga yuborildi.'**
  String get notificationsChatBlocked;

  /// No description provided for @notificationsPrefsChannels.
  ///
  /// In uz, this message translates to:
  /// **'Kanallar'**
  String get notificationsPrefsChannels;

  /// No description provided for @notificationsPrefsChannelsLead.
  ///
  /// In uz, this message translates to:
  /// **'Xabarnomalar qayerga kelsin'**
  String get notificationsPrefsChannelsLead;

  /// No description provided for @notificationsPrefsTopics.
  ///
  /// In uz, this message translates to:
  /// **'Mavzular'**
  String get notificationsPrefsTopics;

  /// No description provided for @notificationsPrefsTopicsLead.
  ///
  /// In uz, this message translates to:
  /// **'Nimalar haqida xabar beraylik'**
  String get notificationsPrefsTopicsLead;

  /// No description provided for @notificationsPrefPush.
  ///
  /// In uz, this message translates to:
  /// **'Push'**
  String get notificationsPrefPush;

  /// No description provided for @notificationsPrefSms.
  ///
  /// In uz, this message translates to:
  /// **'SMS'**
  String get notificationsPrefSms;

  /// No description provided for @notificationsPrefTelegram.
  ///
  /// In uz, this message translates to:
  /// **'Telegram'**
  String get notificationsPrefTelegram;

  /// No description provided for @notificationsPrefEmail.
  ///
  /// In uz, this message translates to:
  /// **'Email'**
  String get notificationsPrefEmail;

  /// No description provided for @notificationsPrefOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get notificationsPrefOrders;

  /// No description provided for @notificationsPrefMessages.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get notificationsPrefMessages;

  /// No description provided for @notificationsPrefTelegramHint.
  ///
  /// In uz, this message translates to:
  /// **'Telegram ulanmagan'**
  String get notificationsPrefTelegramHint;

  /// No description provided for @notificationsPrefSmsHint.
  ///
  /// In uz, this message translates to:
  /// **'SMS faqat muhim hodisalar uchun zaxira kanal sifatida ishlatiladi.'**
  String get notificationsPrefSmsHint;

  /// No description provided for @notificationsPrefSaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab bo\'lmadi'**
  String get notificationsPrefSaveFailed;

  /// No description provided for @notificationsEvServiceRequestRejectedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat so\'rovi bekor qilindi'**
  String get notificationsEvServiceRequestRejectedTitle;

  /// No description provided for @notificationsEvServiceRequestRejectedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{service}»: so\'rov bekor qilindi.'**
  String notificationsEvServiceRequestRejectedBody(String service);

  /// No description provided for @notificationsEvMarketplaceNewOrderTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma'**
  String get notificationsEvMarketplaceNewOrderTitle;

  /// No description provided for @notificationsEvMarketplaceNewOrderBody.
  ///
  /// In uz, this message translates to:
  /// **'Yangi ish: {body}'**
  String notificationsEvMarketplaceNewOrderBody(String body);

  /// No description provided for @notificationsEvServiceRequestApprovedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat faollashtirildi'**
  String get notificationsEvServiceRequestApprovedTitle;

  /// No description provided for @notificationsEvServiceRequestApprovedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{service}»: buyurtma tasdiqlandi, chat ochildi.'**
  String notificationsEvServiceRequestApprovedBody(String service);

  /// No description provided for @notificationsEvServiceRequestSentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat so\'rovi yuborildi'**
  String get notificationsEvServiceRequestSentTitle;

  /// No description provided for @notificationsEvServiceRequestSentBody.
  ///
  /// In uz, this message translates to:
  /// **'«{service}»: so\'rov qabul qilindi.'**
  String notificationsEvServiceRequestSentBody(String service);

  /// No description provided for @notificationsEvOrderCreatedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yaratildi'**
  String get notificationsEvOrderCreatedTitle;

  /// No description provided for @notificationsEvOrderCreatedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{service}» bo\'yicha {order} buyurtma yaratildi. Holati: {status}.'**
  String notificationsEvOrderCreatedBody(
    String service,
    String order,
    String status,
  );

  /// No description provided for @notificationsEvOrderAssignedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma'**
  String get notificationsEvOrderAssignedTitle;

  /// No description provided for @notificationsEvOrderAssignedBody.
  ///
  /// In uz, this message translates to:
  /// **'Sizga yangi buyurtma keldi: «{service}» ({order}).'**
  String notificationsEvOrderAssignedBody(String service, String order);

  /// No description provided for @notificationsEvOrderAcceptedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilindi'**
  String get notificationsEvOrderAcceptedTitle;

  /// No description provided for @notificationsEvOrderAcceptedBody.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi {order} buyurtmangizni qabul qildi.'**
  String notificationsEvOrderAcceptedBody(String order);

  /// No description provided for @notificationsEvOrderDeclinedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma rad etildi'**
  String get notificationsEvOrderDeclinedTitle;

  /// No description provided for @notificationsEvOrderDeclinedBody.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi {order} buyurtmangizni rad etdi. Boshqa mutaxassis tanlashingiz mumkin.'**
  String notificationsEvOrderDeclinedBody(String order);

  /// No description provided for @notificationsEvOrderStatusChangedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma holati yangilandi'**
  String get notificationsEvOrderStatusChangedTitle;

  /// No description provided for @notificationsEvOrderStatusChangedBody.
  ///
  /// In uz, this message translates to:
  /// **'{order} buyurtma holati: {status}.'**
  String notificationsEvOrderStatusChangedBody(String order, String status);

  /// No description provided for @notificationsEvDocumentRequestCreatedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi yaratildi'**
  String get notificationsEvDocumentRequestCreatedTitle;

  /// No description provided for @notificationsEvDocumentRequestCreatedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{doc}» so\'rovi qabul qilindi. Holati: {status}.'**
  String notificationsEvDocumentRequestCreatedBody(String doc, String status);

  /// No description provided for @notificationsEvDocumentRequestFileReadyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyor'**
  String get notificationsEvDocumentRequestFileReadyTitle;

  /// No description provided for @notificationsEvDocumentRequestFileReadyBody.
  ///
  /// In uz, this message translates to:
  /// **'«{doc}» hujjati tayyor. Uni yuklab olishingiz mumkin.'**
  String notificationsEvDocumentRequestFileReadyBody(String doc);

  /// No description provided for @notificationsEvContractSignatureOtpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Imzolash kodi'**
  String get notificationsEvContractSignatureOtpTitle;

  /// No description provided for @notificationsEvContractSignatureOtpBody.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomani imzolash uchun tasdiqlash kodi yuborildi.'**
  String get notificationsEvContractSignatureOtpBody;

  /// No description provided for @notificationsEvSecureChatMessageTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi xabar'**
  String get notificationsEvSecureChatMessageTitle;

  /// No description provided for @notificationsEvMeetingInviteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Video uchrashuvga taklif'**
  String get notificationsEvMeetingInviteTitle;

  /// No description provided for @notificationsEvMeetingInviteBody.
  ///
  /// In uz, this message translates to:
  /// **'{caller} sizni uchrashuvga taklif qildi.'**
  String notificationsEvMeetingInviteBody(String caller);

  /// No description provided for @notificationsEvCallMissedTitle.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazib yuborilgan qo\'ng\'iroq'**
  String get notificationsEvCallMissedTitle;

  /// No description provided for @notificationsEvCallMissedBodyAudio.
  ///
  /// In uz, this message translates to:
  /// **'{caller} sizga audio qo\'ng\'iroq qildi.'**
  String notificationsEvCallMissedBodyAudio(String caller);

  /// No description provided for @notificationsEvCallMissedBodyVideo.
  ///
  /// In uz, this message translates to:
  /// **'{caller} sizga video qo\'ng\'iroq qildi.'**
  String notificationsEvCallMissedBodyVideo(String caller);

  /// No description provided for @notificationsEvMeetingInProgressTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davom etmoqda'**
  String get notificationsEvMeetingInProgressTitle;

  /// No description provided for @notificationsEvMeetingInProgressBody.
  ///
  /// In uz, this message translates to:
  /// **'Siz hali qo\'shilmagansiz.'**
  String get notificationsEvMeetingInProgressBody;

  /// No description provided for @notificationsEvCalendarEventCreatedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kalendar voqeasi qo\'shildi'**
  String get notificationsEvCalendarEventCreatedTitle;

  /// No description provided for @notificationsEvCalendarEventCreatedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{eventTitle}» kalendaringizga qo\'shildi.'**
  String notificationsEvCalendarEventCreatedBody(String eventTitle);

  /// No description provided for @notificationsEvCalendarEventUpdatedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kalendar voqeasi yangilandi'**
  String get notificationsEvCalendarEventUpdatedTitle;

  /// No description provided for @notificationsEvCalendarEventUpdatedBody.
  ///
  /// In uz, this message translates to:
  /// **'«{eventTitle}» yangilandi. Holati: {status}.'**
  String notificationsEvCalendarEventUpdatedBody(
    String eventTitle,
    String status,
  );

  /// No description provided for @notificationsEvUrgentAdvokatGroupAssignedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Guruh uchrashuviga tanlandingiz'**
  String get notificationsEvUrgentAdvokatGroupAssignedTitle;

  /// No description provided for @notificationsEvSosRequestTitle.
  ///
  /// In uz, this message translates to:
  /// **'SOS so\'rovi'**
  String get notificationsEvSosRequestTitle;

  /// No description provided for @notificationsEvSosRequestBody.
  ///
  /// In uz, this message translates to:
  /// **'Yangi SOS so\'rovi: {sos}.'**
  String notificationsEvSosRequestBody(String sos);

  /// No description provided for @notificationsEvSellerRegisterApprovedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ariza tasdiqlandi'**
  String get notificationsEvSellerRegisterApprovedTitle;

  /// No description provided for @notificationsEvSellerRegisterApprovedBody.
  ///
  /// In uz, this message translates to:
  /// **'Profilingiz admin tomonidan tasdiqlandi. Endi kabinetning barcha imkoniyatlari ochiq.'**
  String get notificationsEvSellerRegisterApprovedBody;

  /// No description provided for @notificationsEvSellerRegisterRejectedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ariza rad etildi'**
  String get notificationsEvSellerRegisterRejectedTitle;

  /// No description provided for @notificationsEvSellerRegisterRejectedBody.
  ///
  /// In uz, this message translates to:
  /// **'Arizangiz rad etildi. Sabab: {reason}'**
  String notificationsEvSellerRegisterRejectedBody(String reason);

  /// No description provided for @notificationsOrderStatusNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get notificationsOrderStatusNew;

  /// No description provided for @notificationsOrderStatusWaitingInfo.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot kutilmoqda'**
  String get notificationsOrderStatusWaitingInfo;

  /// No description provided for @notificationsOrderStatusWaitingDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar kutilmoqda'**
  String get notificationsOrderStatusWaitingDocs;

  /// No description provided for @notificationsOrderStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi javobi kutilmoqda'**
  String get notificationsOrderStatusPending;

  /// No description provided for @notificationsOrderStatusCancellationReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get notificationsOrderStatusCancellationReview;

  /// No description provided for @notificationsOrderStatusSellerSelection.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi tanlanmoqda'**
  String get notificationsOrderStatusSellerSelection;

  /// No description provided for @notificationsOrderStatusSentToSeller.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochiga yuborildi'**
  String get notificationsOrderStatusSentToSeller;

  /// No description provided for @notificationsOrderStatusAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get notificationsOrderStatusAccepted;

  /// No description provided for @notificationsOrderStatusStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get notificationsOrderStatusStarted;

  /// No description provided for @notificationsOrderStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get notificationsOrderStatusInProgress;

  /// No description provided for @notificationsOrderStatusResultReady.
  ///
  /// In uz, this message translates to:
  /// **'Natija tayyor'**
  String get notificationsOrderStatusResultReady;

  /// No description provided for @notificationsOrderStatusQualityCheck.
  ///
  /// In uz, this message translates to:
  /// **'Sifat tekshiruvida'**
  String get notificationsOrderStatusQualityCheck;

  /// No description provided for @notificationsOrderStatusDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Topshirildi'**
  String get notificationsOrderStatusDelivered;

  /// No description provided for @notificationsOrderStatusClientConfirmation.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlashingiz kutilmoqda'**
  String get notificationsOrderStatusClientConfirmation;

  /// No description provided for @notificationsOrderStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get notificationsOrderStatusCompleted;

  /// No description provided for @notificationsOrderStatusRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get notificationsOrderStatusRated;

  /// No description provided for @notificationsOrderStatusLost.
  ///
  /// In uz, this message translates to:
  /// **'Bekor bo\'ldi'**
  String get notificationsOrderStatusLost;

  /// No description provided for @notificationsOrderStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get notificationsOrderStatusCancelled;

  /// No description provided for @notificationsOrderStatusDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get notificationsOrderStatusDeclined;

  /// No description provided for @notificationsOrderStatusResolutionRequired.
  ///
  /// In uz, this message translates to:
  /// **'Qaror kutilmoqda'**
  String get notificationsOrderStatusResolutionRequired;

  /// No description provided for @notificationsOrderStatusReassigned.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassisga o\'tkazildi'**
  String get notificationsOrderStatusReassigned;

  /// No description provided for @notificationsOrderStatusClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan'**
  String get notificationsOrderStatusClosed;

  /// No description provided for @notificationsToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get notificationsToday;

  /// No description provided for @notificationsYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get notificationsYesterday;

  /// No description provided for @notificationsEarlier.
  ///
  /// In uz, this message translates to:
  /// **'Avvalroq'**
  String get notificationsEarlier;

  /// No description provided for @notificationsTgConnect.
  ///
  /// In uz, this message translates to:
  /// **'Ulash'**
  String get notificationsTgConnect;

  /// No description provided for @notificationsTgHintClient.
  ///
  /// In uz, this message translates to:
  /// **'Ulanmagan. Ilova yopiq bo\'lsa ham muhim xabarlar Telegram\'ga keladi.'**
  String get notificationsTgHintClient;

  /// No description provided for @notificationsTgHintSeller.
  ///
  /// In uz, this message translates to:
  /// **'Ulanmagan. Ilova yopiq bo\'lsa ham yangi buyurtma va javob muddati haqida Telegram\'da xabar olasiz.'**
  String get notificationsTgHintSeller;

  /// No description provided for @notificationsTgLinkedBadge.
  ///
  /// In uz, this message translates to:
  /// **'Ulangan'**
  String get notificationsTgLinkedBadge;

  /// No description provided for @notificationsTgRelink.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa Telegram hisobini ulash'**
  String get notificationsTgRelink;

  /// No description provided for @notificationsTgLinkTitle.
  ///
  /// In uz, this message translates to:
  /// **'Botda «Start»ni bosing'**
  String get notificationsTgLinkTitle;

  /// No description provided for @notificationsTgLinkText.
  ///
  /// In uz, this message translates to:
  /// **'Havolani oching va Tezkor Himoya botida «Start» tugmasini bosing. Hisobingiz o\'zi ulanadi.'**
  String get notificationsTgLinkText;

  /// No description provided for @notificationsTgRelinkHint.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa Telegram hisobidan botda «Start»ni bosing, so\'ng «Tayyor»ni bosing.'**
  String get notificationsTgRelinkHint;

  /// No description provided for @notificationsTgOpen.
  ///
  /// In uz, this message translates to:
  /// **'Telegram\'da ochish'**
  String get notificationsTgOpen;

  /// No description provided for @notificationsTgCopy.
  ///
  /// In uz, this message translates to:
  /// **'Havoladan nusxa olish'**
  String get notificationsTgCopy;

  /// No description provided for @notificationsTgCopied.
  ///
  /// In uz, this message translates to:
  /// **'Havoladan nusxa olindi'**
  String get notificationsTgCopied;

  /// No description provided for @notificationsTgOtherDevice.
  ///
  /// In uz, this message translates to:
  /// **'Telegram boshqa qurilmada bo\'lsa, havoladan nusxa olib, o\'sha yerda oching.'**
  String get notificationsTgOtherDevice;

  /// No description provided for @notificationsTgTimeLeft.
  ///
  /// In uz, this message translates to:
  /// **'Havola yana {time} amal qiladi'**
  String notificationsTgTimeLeft(String time);

  /// No description provided for @notificationsTgWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Telegram\'dan tasdiq kutilmoqda'**
  String get notificationsTgWaiting;

  /// No description provided for @notificationsTgExpiredTitle.
  ///
  /// In uz, this message translates to:
  /// **'Havolaning muddati tugadi'**
  String get notificationsTgExpiredTitle;

  /// No description provided for @notificationsTgExpiredText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi havola oling. U 10 daqiqa amal qiladi.'**
  String get notificationsTgExpiredText;

  /// No description provided for @notificationsTgRegenerate.
  ///
  /// In uz, this message translates to:
  /// **'Yangi havola olish'**
  String get notificationsTgRegenerate;

  /// No description provided for @notificationsTgCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get notificationsTgCancel;

  /// No description provided for @notificationsTgDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get notificationsTgDone;

  /// No description provided for @notificationsTgLinkedMsg.
  ///
  /// In uz, this message translates to:
  /// **'Telegram hisobingiz ulandi'**
  String get notificationsTgLinkedMsg;

  /// No description provided for @notificationsTgErrStart.
  ///
  /// In uz, this message translates to:
  /// **'Havolani olib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get notificationsTgErrStart;

  /// No description provided for @notificationsTgErrUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Telegram bot hozircha ishlamayapti. Keyinroq urinib ko\'ring.'**
  String get notificationsTgErrUnavailable;

  /// No description provided for @notificationsTgRetryIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish mumkin: {time}'**
  String notificationsTgRetryIn(String time);

  /// No description provided for @notificationsSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalardan qidirish'**
  String get notificationsSearchHint;

  /// No description provided for @notificationsSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get notificationsSearchClear;

  /// No description provided for @notificationsSearchEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mos bildirishnoma topilmadi'**
  String get notificationsSearchEmptyTitle;

  /// No description provided for @notificationsSearchEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa so\'z bilan qidiring yoki qidiruvni tozalang.'**
  String get notificationsSearchEmptyText;

  /// No description provided for @notificationsSearchLoadedOnly.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruv yuklangan bildirishnomalar ichida. Eskilari uchun pastdagi «Ko\'proq yuklash»ni bosing.'**
  String get notificationsSearchLoadedOnly;

  /// No description provided for @notificationsTgOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Telegram\'ni ochib bo\'lmadi. Havoladan nusxa olib, Telegram\'da oching.'**
  String get notificationsTgOpenFailed;

  /// No description provided for @notificationsTgConnectFull.
  ///
  /// In uz, this message translates to:
  /// **'Telegram\'ni ulash'**
  String get notificationsTgConnectFull;

  /// No description provided for @notificationsEvTranscriptionCallReadyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq matni tayyor'**
  String get notificationsEvTranscriptionCallReadyTitle;

  /// No description provided for @notificationsEvTranscriptionCallReadyBody.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq yozuvi matnga o\'girildi.'**
  String get notificationsEvTranscriptionCallReadyBody;

  /// No description provided for @notificationsEvTranscriptionFileReadyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fayl matni tayyor'**
  String get notificationsEvTranscriptionFileReadyTitle;

  /// No description provided for @notificationsEvTranscriptionFileReadyBody.
  ///
  /// In uz, this message translates to:
  /// **'Fayl matnga o\'girildi.'**
  String get notificationsEvTranscriptionFileReadyBody;

  /// No description provided for @notificationsEvTranscriptionCallFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni matnga o\'girib bo\'lmadi'**
  String get notificationsEvTranscriptionCallFailedTitle;

  /// No description provided for @notificationsEvTranscriptionFileFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faylni matnga o\'girib bo\'lmadi'**
  String get notificationsEvTranscriptionFileFailedTitle;

  /// No description provided for @notificationsEvTranscriptionFailedBody.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinib ko\'ring.'**
  String get notificationsEvTranscriptionFailedBody;

  /// No description provided for @orderLiveHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get orderLiveHeadline;

  /// No description provided for @orderLiveStepRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get orderLiveStepRequest;

  /// No description provided for @orderLiveStepAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul'**
  String get orderLiveStepAccepted;

  /// No description provided for @orderLiveStepWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get orderLiveStepWork;

  /// No description provided for @orderLiveStepResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get orderLiveStepResult;

  /// No description provided for @orderLiveLeft.
  ///
  /// In uz, this message translates to:
  /// **'qoldi'**
  String get orderLiveLeft;

  /// No description provided for @orderLiveAwaiting.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis javobi kutilmoqda'**
  String get orderLiveAwaiting;

  /// No description provided for @orderLiveReassigning.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis tanlanmoqda'**
  String get orderLiveReassigning;

  /// No description provided for @orderLiveResolving.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya operatori shug\'ullanmoqda'**
  String get orderLiveResolving;

  /// No description provided for @orderLiveAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis qabul qildi'**
  String get orderLiveAccepted;

  /// No description provided for @orderLiveStarting.
  ///
  /// In uz, this message translates to:
  /// **'Ish tez orada boshlanadi'**
  String get orderLiveStarting;

  /// No description provided for @orderLiveStartingWith.
  ///
  /// In uz, this message translates to:
  /// **'{name} · ish boshlanmoqda'**
  String orderLiveStartingWith(String name);

  /// No description provided for @orderLiveOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get orderLiveOpenChat;

  /// No description provided for @orderLiveWorking.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis ish ustida'**
  String get orderLiveWorking;

  /// No description provided for @orderLiveDueLeft.
  ///
  /// In uz, this message translates to:
  /// **'topshirishgacha'**
  String get orderLiveDueLeft;

  /// No description provided for @orderLivePaused.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqtincha to\'xtatildi'**
  String get orderLivePaused;

  /// No description provided for @orderLiveChoose.
  ///
  /// In uz, this message translates to:
  /// **'Davomini tanlang'**
  String get orderLiveChoose;

  /// No description provided for @orderLiveChooseHint.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis qabul qila olmadi'**
  String get orderLiveChooseHint;

  /// No description provided for @orderLiveChooseOver.
  ///
  /// In uz, this message translates to:
  /// **'Tanlov muddati tugadi'**
  String get orderLiveChooseOver;

  /// No description provided for @orderLiveChooseOverHint.
  ///
  /// In uz, this message translates to:
  /// **'Operator siz bilan bog\'lanadi'**
  String get orderLiveChooseOverHint;

  /// No description provided for @orderLiveReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilmoqda'**
  String get orderLiveReview;

  /// No description provided for @orderLiveRate.
  ///
  /// In uz, this message translates to:
  /// **'Ishni baholang'**
  String get orderLiveRate;

  /// No description provided for @orderLiveRateAction.
  ///
  /// In uz, this message translates to:
  /// **'Baholash'**
  String get orderLiveRateAction;

  /// No description provided for @orderLiveDone.
  ///
  /// In uz, this message translates to:
  /// **'Ish yakunlandi'**
  String get orderLiveDone;

  /// No description provided for @orderLiveCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi'**
  String get orderLiveCancelled;

  /// No description provided for @orderLiveMore.
  ///
  /// In uz, this message translates to:
  /// **'+{count} buyurtma'**
  String orderLiveMore(int count);

  /// No description provided for @ordersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get ordersTitle;

  /// No description provided for @ordersTabAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get ordersTabAll;

  /// No description provided for @ordersTabActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get ordersTabActive;

  /// No description provided for @ordersTabCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get ordersTabCompleted;

  /// No description provided for @ordersPhaseInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Ish jarayonida'**
  String get ordersPhaseInProgress;

  /// No description provided for @ordersPhaseReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get ordersPhaseReview;

  /// No description provided for @ordersPhaseCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get ordersPhaseCompleted;

  /// No description provided for @ordersPhaseRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get ordersPhaseRated;

  /// No description provided for @ordersPhaseCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get ordersPhaseCancelled;

  /// No description provided for @ordersPhaseAccepting.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis qabul qilishi kutilmoqda'**
  String get ordersPhaseAccepting;

  /// No description provided for @ordersPhaseClosed.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yopildi'**
  String get ordersPhaseClosed;

  /// No description provided for @ordersLeadClosed.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani Tezkor Himoya operatori yopdi. Savolingiz bo\'lsa, yordamga yozing.'**
  String get ordersLeadClosed;

  /// No description provided for @ordersStepRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get ordersStepRequest;

  /// No description provided for @ordersStepAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul'**
  String get ordersStepAccept;

  /// No description provided for @ordersStepWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get ordersStepWork;

  /// No description provided for @ordersStepDone.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get ordersStepDone;

  /// No description provided for @ordersStepCount.
  ///
  /// In uz, this message translates to:
  /// **'{n}/4'**
  String ordersStepCount(int n);

  /// No description provided for @ordersStageTextMatching.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis tanlanmoqda'**
  String get ordersStageTextMatching;

  /// No description provided for @ordersStageTextWork.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis ishlamoqda'**
  String get ordersStageTextWork;

  /// No description provided for @ordersEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalaringiz shu yerda ko\'rinadi. Har bir bosqichni shu yerda kuzatasiz.'**
  String get ordersEmptyText;

  /// No description provided for @ordersEmptyTab.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda buyurtma yo\'q'**
  String get ordersEmptyTab;

  /// No description provided for @ordersOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get ordersOpenChat;

  /// No description provided for @ordersViewChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ko\'rish'**
  String get ordersViewChat;

  /// No description provided for @ordersChatReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yakunlangan. Chatni faqat o\'qish mumkin.'**
  String get ordersChatReadOnly;

  /// No description provided for @ordersCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get ordersCancel;

  /// No description provided for @ordersCancelTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani bekor qilish'**
  String get ordersCancelTitle;

  /// No description provided for @ordersCancelLead.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilinadi. Bu amalni qaytarib bo\'lmaydi.'**
  String get ordersCancelLead;

  /// No description provided for @ordersReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get ordersReason;

  /// No description provided for @ordersReasonHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: fikrimdan qaytdim'**
  String get ordersReasonHint;

  /// No description provided for @ordersCancelConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Ha, bekor qilish'**
  String get ordersCancelConfirm;

  /// No description provided for @ordersCancelling.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilinmoqda…'**
  String get ordersCancelling;

  /// No description provided for @ordersKeep.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get ordersKeep;

  /// No description provided for @ordersMissingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma topilmadi'**
  String get ordersMissingTitle;

  /// No description provided for @ordersMissingText.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma sizning ro\'yxatingizda yo\'q. Ro\'yxatga qaytib, buyurtmani qayta tanlang.'**
  String get ordersMissingText;

  /// No description provided for @ordersBackToList.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat buyurtmalarim'**
  String get ordersBackToList;

  /// No description provided for @ordersFactsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma haqida'**
  String get ordersFactsTitle;

  /// No description provided for @ordersFactSellerPhone.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis telefoni'**
  String get ordersFactSellerPhone;

  /// No description provided for @ordersPhoneHidden.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq ochiladi'**
  String get ordersPhoneHidden;

  /// No description provided for @ordersPhoneServiceClosed.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat yakunlangan. Raqam yashirildi.'**
  String get ordersPhoneServiceClosed;

  /// No description provided for @ordersFactChannel.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish'**
  String get ordersFactChannel;

  /// No description provided for @ordersFactTime.
  ///
  /// In uz, this message translates to:
  /// **'Qulay vaqt'**
  String get ordersFactTime;

  /// No description provided for @ordersFactNote.
  ///
  /// In uz, this message translates to:
  /// **'Izohingiz'**
  String get ordersFactNote;

  /// No description provided for @ordersFactContactSpeed.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish tezligi'**
  String get ordersFactContactSpeed;

  /// No description provided for @ordersChannelChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get ordersChannelChat;

  /// No description provided for @ordersChannelAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get ordersChannelAudio;

  /// No description provided for @ordersChannelVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video qo\'ng\'iroq'**
  String get ordersChannelVideo;

  /// No description provided for @ordersChannelMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv'**
  String get ordersChannelMeeting;

  /// No description provided for @ordersAwaitingOver.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis vaqtida javob bermadi. Buyurtmangizni Tezkor Himoya operatori davom ettiradi.'**
  String get ordersAwaitingOver;

  /// No description provided for @ordersReplacementTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmangiz boshqa mutaxassisga topshirildi'**
  String get ordersReplacementTitle;

  /// No description provided for @ordersReplacementPrivacy.
  ///
  /// In uz, this message translates to:
  /// **'Yangi mutaxassis avvalgi chatingizni ko\'rmaydi.'**
  String get ordersReplacementPrivacy;

  /// No description provided for @ordersReplacementChatLater.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis qabul qilgach, u bilan yangi chat va qo\'ng\'iroqlar ochiladi.'**
  String get ordersReplacementChatLater;

  /// No description provided for @ordersStartWaitClient.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis ishni boshlashi kutilmoqda'**
  String get ordersStartWaitClient;

  /// No description provided for @ordersDeadlinePaused.
  ///
  /// In uz, this message translates to:
  /// **'Muddat to\'xtatilgan'**
  String get ordersDeadlinePaused;

  /// No description provided for @ordersDeadlinePausedText.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilguncha vaqt hisoblanmaydi.'**
  String get ordersDeadlinePausedText;

  /// No description provided for @ordersDueOn.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish: {date}'**
  String ordersDueOn(String date);

  /// No description provided for @ordersOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat o\'tib ketdi'**
  String get ordersOverdue;

  /// No description provided for @ordersResultTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish natijasi'**
  String get ordersResultTitle;

  /// No description provided for @ordersResultFile.
  ///
  /// In uz, this message translates to:
  /// **'Natija fayli'**
  String get ordersResultFile;

  /// No description provided for @ordersResultDownload.
  ///
  /// In uz, this message translates to:
  /// **'Yuklab olish'**
  String get ordersResultDownload;

  /// No description provided for @ordersResultFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni yuklab bo\'lmadi. Qayta urining.'**
  String get ordersResultFailed;

  /// No description provided for @ordersRatingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni baholang'**
  String get ordersRatingTitle;

  /// No description provided for @ordersRatingLead.
  ///
  /// In uz, this message translates to:
  /// **'Baholash yakunlangandan keyin 15 daqiqa davomida ochiq. 1–2 baho sifat bo\'limiga shikoyat sifatida yuboriladi.'**
  String get ordersRatingLead;

  /// No description provided for @ordersRatingGiven.
  ///
  /// In uz, this message translates to:
  /// **'Sizning bahoyingiz: {n} / 5'**
  String ordersRatingGiven(int n);

  /// No description provided for @ordersRatingThanks.
  ///
  /// In uz, this message translates to:
  /// **'Rahmat! Bahoyingiz qabul qilindi.'**
  String get ordersRatingThanks;

  /// No description provided for @ordersRatingComplaintMade.
  ///
  /// In uz, this message translates to:
  /// **'Past bahoingiz sifat bo\'limiga yuborildi. Operator siz bilan bog\'lanadi.'**
  String get ordersRatingComplaintMade;

  /// No description provided for @ordersRatingClosed.
  ///
  /// In uz, this message translates to:
  /// **'Baholash muddati (15 daqiqa) tugagan.'**
  String get ordersRatingClosed;

  /// No description provided for @ordersRatingError.
  ///
  /// In uz, this message translates to:
  /// **'Bahoni yuborib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get ordersRatingError;

  /// No description provided for @ordersRatingStar.
  ///
  /// In uz, this message translates to:
  /// **'{n} yulduz'**
  String ordersRatingStar(int n);

  /// No description provided for @ordersRatingLabel1.
  ///
  /// In uz, this message translates to:
  /// **'Juda yomon'**
  String get ordersRatingLabel1;

  /// No description provided for @ordersRatingLabel2.
  ///
  /// In uz, this message translates to:
  /// **'Yomon'**
  String get ordersRatingLabel2;

  /// No description provided for @ordersRatingLabel3.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get ordersRatingLabel3;

  /// No description provided for @ordersRatingLabel4.
  ///
  /// In uz, this message translates to:
  /// **'Yaxshi'**
  String get ordersRatingLabel4;

  /// No description provided for @ordersRatingLabel5.
  ///
  /// In uz, this message translates to:
  /// **'A\'lo'**
  String get ordersRatingLabel5;

  /// No description provided for @ordersRatingCommentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get ordersRatingCommentLabel;

  /// No description provided for @ordersRatingLowHint.
  ///
  /// In uz, this message translates to:
  /// **'Izohingiz sifat bo\'limiga shikoyat bilan birga yuboriladi.'**
  String get ordersRatingLowHint;

  /// No description provided for @ordersRatingLowPh.
  ///
  /// In uz, this message translates to:
  /// **'Nima noto\'g\'ri bo\'ldi?'**
  String get ordersRatingLowPh;

  /// No description provided for @ordersRatingCommentPh.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis haqida fikringiz'**
  String get ordersRatingCommentPh;

  /// No description provided for @ordersRatingSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Bahoni yuborish'**
  String get ordersRatingSubmit;

  /// No description provided for @ordersRatingSending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get ordersRatingSending;

  /// No description provided for @ordersRatingLeft.
  ///
  /// In uz, this message translates to:
  /// **'Baholash uchun {time} qoldi'**
  String ordersRatingLeft(String time);

  /// No description provided for @ordersComplaintLead.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat sifati bo\'yicha muammo bormi?'**
  String get ordersComplaintLead;

  /// No description provided for @ordersComplaintOpen.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat qilish'**
  String get ordersComplaintOpen;

  /// No description provided for @ordersComplaintTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat sababi'**
  String get ordersComplaintTitle;

  /// No description provided for @ordersComplaintAsk.
  ///
  /// In uz, this message translates to:
  /// **'Nima noto\'g\'ri bo\'ldi?'**
  String get ordersComplaintAsk;

  /// No description provided for @ordersComplaintExample.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: natija kelishilganidek emas yoki muddat buzildi.'**
  String get ordersComplaintExample;

  /// No description provided for @ordersComplaintHint.
  ///
  /// In uz, this message translates to:
  /// **'Kamida {n} ta belgi. Shikoyatni Tezkor Himoya operatori ko\'rib chiqadi.'**
  String ordersComplaintHint(int n);

  /// No description provided for @ordersComplaintSend.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyatni yuborish'**
  String get ordersComplaintSend;

  /// No description provided for @ordersComplaintSending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get ordersComplaintSending;

  /// No description provided for @ordersComplaintCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get ordersComplaintCancel;

  /// No description provided for @ordersComplaintPending.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyatingizni operator ko\'rib chiqmoqda. Qarorni shu yerda ko\'rasiz.'**
  String get ordersComplaintPending;

  /// No description provided for @ordersComplaintClosed.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat muddati tugadi.'**
  String get ordersComplaintClosed;

  /// No description provided for @ordersComplaintError.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyatni yuborib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get ordersComplaintError;

  /// No description provided for @ordersReviewProblemTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muammo bormi?'**
  String get ordersReviewProblemTitle;

  /// No description provided for @ordersReviewProblemLead.
  ///
  /// In uz, this message translates to:
  /// **'Ishni davom ettirib bo\'lmasa, bekor qilishni so\'rang. So\'rovni operator ko\'rib chiqadi.'**
  String get ordersReviewProblemLead;

  /// No description provided for @ordersReviewRequest.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilishni so\'rash'**
  String get ordersReviewRequest;

  /// No description provided for @ordersReviewDialogTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani bekor qilishni so\'rash'**
  String get ordersReviewDialogTitle;

  /// No description provided for @ordersReviewDialogLead.
  ///
  /// In uz, this message translates to:
  /// **'Boshlangan ishni o\'zingiz bekor qila olmaysiz. Sababini batafsil yozing. Operator ko\'rib chiqadi, qaror chiqquncha muddat to\'xtab turadi.'**
  String get ordersReviewDialogLead;

  /// No description provided for @ordersReviewReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get ordersReviewReason;

  /// No description provided for @ordersReviewReasonShort.
  ///
  /// In uz, this message translates to:
  /// **'Sababni batafsilroq yozing: kamida {n} ta belgi.'**
  String ordersReviewReasonShort(int n);

  /// No description provided for @ordersReviewSubmit.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborish'**
  String get ordersReviewSubmit;

  /// No description provided for @ordersReviewSending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get ordersReviewSending;

  /// No description provided for @ordersReviewError.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovni yuborib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get ordersReviewError;

  /// No description provided for @ordersReviewAlreadyOpen.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma bo\'yicha bekor qilish so\'rovi allaqachon ochiq.'**
  String get ordersReviewAlreadyOpen;

  /// No description provided for @ordersReviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilmoqda'**
  String get ordersReviewTitle;

  /// No description provided for @ordersReviewBySeller.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis buyurtmani bekor qilishni so\'radi. Operator ikkala tomon bilan bog\'lanadi. Muddat to\'xtatildi.'**
  String get ordersReviewBySeller;

  /// No description provided for @ordersReviewByMe.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovingiz operatorga yuborildi. Qaror chiqquncha muddat to\'xtatildi.'**
  String get ordersReviewByMe;

  /// No description provided for @ordersReviewReasonLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get ordersReviewReasonLabel;

  /// No description provided for @ordersReviewSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan: {date}'**
  String ordersReviewSent(String date);

  /// No description provided for @ordersReviewResolvedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi bo\'yicha qaror'**
  String get ordersReviewResolvedTitle;

  /// No description provided for @ordersReviewResolvedNote.
  ///
  /// In uz, this message translates to:
  /// **'Operator izohi'**
  String get ordersReviewResolvedNote;

  /// No description provided for @ordersReviewDiscussionText.
  ///
  /// In uz, this message translates to:
  /// **'Qaror alohida chatda muhokama qilinadi. Asosiy chat o\'zgarmaydi.'**
  String get ordersReviewDiscussionText;

  /// No description provided for @ordersReviewDiscussionOpen.
  ///
  /// In uz, this message translates to:
  /// **'Operator bilan chatni ochish'**
  String get ordersReviewDiscussionOpen;

  /// No description provided for @ordersReviewDiscussionClosed.
  ///
  /// In uz, this message translates to:
  /// **'Operator muhokamani yopdi. Tarixni o\'qish mumkin, yangi xabar yozib bo\'lmaydi.'**
  String get ordersReviewDiscussionClosed;

  /// No description provided for @ordersReviewDiscussionHistory.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama tarixi'**
  String get ordersReviewDiscussionHistory;

  /// No description provided for @ordersOutcomeContinue.
  ///
  /// In uz, this message translates to:
  /// **'Ish davom etadi.'**
  String get ordersOutcomeContinue;

  /// No description provided for @ordersOutcomeCancel.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi.'**
  String get ordersOutcomeCancel;

  /// No description provided for @ordersOutcomeReassign.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa mutaxassisga o\'tkazildi.'**
  String get ordersOutcomeReassign;

  /// No description provided for @ordersOutcomeOther.
  ///
  /// In uz, this message translates to:
  /// **'Qaror tafsilotlarini buyurtmada ko\'ring.'**
  String get ordersOutcomeOther;

  /// No description provided for @ordersCancelledTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma yopilgan'**
  String get ordersCancelledTitle;

  /// No description provided for @ordersCancelledText.
  ///
  /// In uz, this message translates to:
  /// **'Xuddi shu masala bo\'yicha katalogdan boshqa mutaxassisni tanlashingiz mumkin.'**
  String get ordersCancelledText;

  /// No description provided for @ordersCancelledFind.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis topish'**
  String get ordersCancelledFind;

  /// No description provided for @ordersHoursLeft.
  ///
  /// In uz, this message translates to:
  /// **'{h} soat {m} daqiqa qoldi'**
  String ordersHoursLeft(int h, int m);

  /// No description provided for @ordersMinutesLeft.
  ///
  /// In uz, this message translates to:
  /// **'{m} daqiqa qoldi'**
  String ordersMinutesLeft(int m);

  /// No description provided for @ordersTimeUp.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt tugadi'**
  String get ordersTimeUp;

  /// No description provided for @ordersPaused.
  ///
  /// In uz, this message translates to:
  /// **'Ish to\'xtatilgan'**
  String get ordersPaused;

  /// No description provided for @ordersRework.
  ///
  /// In uz, this message translates to:
  /// **'Qayta bajarishda'**
  String get ordersRework;

  /// No description provided for @ordersFileOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib bo\'lmadi.'**
  String get ordersFileOpenFailed;

  /// No description provided for @ordersStatusNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get ordersStatusNew;

  /// No description provided for @ordersStatusWaitingInfo.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot kutilmoqda'**
  String get ordersStatusWaitingInfo;

  /// No description provided for @ordersStatusWaitingDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar kutilmoqda'**
  String get ordersStatusWaitingDocs;

  /// No description provided for @ordersStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis javobi kutilmoqda'**
  String get ordersStatusPending;

  /// No description provided for @ordersStatusCancellationReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get ordersStatusCancellationReview;

  /// No description provided for @ordersStatusSellerSelection.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis tanlanmoqda'**
  String get ordersStatusSellerSelection;

  /// No description provided for @ordersStatusSentToSeller.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassisga yuborildi'**
  String get ordersStatusSentToSeller;

  /// No description provided for @ordersStatusAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get ordersStatusAccepted;

  /// No description provided for @ordersStatusStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get ordersStatusStarted;

  /// No description provided for @ordersStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get ordersStatusInProgress;

  /// No description provided for @ordersStatusResultReady.
  ///
  /// In uz, this message translates to:
  /// **'Natija tayyor'**
  String get ordersStatusResultReady;

  /// No description provided for @ordersStatusQualityCheck.
  ///
  /// In uz, this message translates to:
  /// **'Sifat tekshiruvida'**
  String get ordersStatusQualityCheck;

  /// No description provided for @ordersStatusDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Topshirildi'**
  String get ordersStatusDelivered;

  /// No description provided for @ordersStatusClientConfirmation.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlashingiz kutilmoqda'**
  String get ordersStatusClientConfirmation;

  /// No description provided for @ordersStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get ordersStatusCompleted;

  /// No description provided for @ordersStatusRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get ordersStatusRated;

  /// No description provided for @ordersStatusLost.
  ///
  /// In uz, this message translates to:
  /// **'Bekor bo\'ldi'**
  String get ordersStatusLost;

  /// No description provided for @ordersStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get ordersStatusCancelled;

  /// No description provided for @ordersStatusDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get ordersStatusDeclined;

  /// No description provided for @ordersStatusResolutionRequired.
  ///
  /// In uz, this message translates to:
  /// **'Qaror kutilmoqda'**
  String get ordersStatusResolutionRequired;

  /// No description provided for @ordersStatusReassigned.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassisga o\'tkazildi'**
  String get ordersStatusReassigned;

  /// No description provided for @ordersResolutionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma holati'**
  String get ordersResolutionTitle;

  /// No description provided for @ordersResolutionTitleChoose.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmangizni davom ettiramiz'**
  String get ordersResolutionTitleChoose;

  /// No description provided for @ordersResolutionTitleClosed.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yopildi'**
  String get ordersResolutionTitleClosed;

  /// No description provided for @ordersResolutionTitleReassign.
  ///
  /// In uz, this message translates to:
  /// **'Yangi mutaxassis'**
  String get ordersResolutionTitleReassign;

  /// No description provided for @ordersResolutionTitleExpired.
  ///
  /// In uz, this message translates to:
  /// **'Tanlov muddati tugadi'**
  String get ordersResolutionTitleExpired;

  /// No description provided for @ordersResolutionLeadChoose.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan mutaxassis bu buyurtmani hozir qabul qila olmadi. Qanday davom etishni tanlang.'**
  String get ordersResolutionLeadChoose;

  /// No description provided for @ordersResolutionLeadClosed.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmani Tezkor Himoya operatori yopdi.'**
  String get ordersResolutionLeadClosed;

  /// No description provided for @ordersResolutionLeadReassign.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma o\'zgarmaydi, faqat mutaxassis almashadi.'**
  String get ordersResolutionLeadReassign;

  /// No description provided for @ordersResolutionLeadWorking.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya operatori buyurtmangiz bilan shug\'ullanmoqda. Yangilik bo\'lishi bilan shu yerda ko\'rasiz.'**
  String get ordersResolutionLeadWorking;

  /// No description provided for @ordersResolutionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Tanlov muddati tugadi. Operator siz bilan bog\'lanadi.'**
  String get ordersResolutionExpired;

  /// No description provided for @ordersResolutionDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash uchun qolgan vaqt: {time}'**
  String ordersResolutionDeadline(String time);

  /// No description provided for @ordersResolutionFromOperator.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya operatoridan'**
  String get ordersResolutionFromOperator;

  /// No description provided for @ordersResolutionChooseLabel.
  ///
  /// In uz, this message translates to:
  /// **'Qanday davom etishni tanlang'**
  String get ordersResolutionChooseLabel;

  /// No description provided for @ordersResolutionChoiceReassign.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis'**
  String get ordersResolutionChoiceReassign;

  /// No description provided for @ordersResolutionChoiceTextReassign.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mos mutaxassis biriktiriladi. Buyurtma, chat va hujjatlar saqlanadi.'**
  String get ordersResolutionChoiceTextReassign;

  /// No description provided for @ordersResolutionChoiceMetaReassign.
  ///
  /// In uz, this message translates to:
  /// **'Avvalgi shartlar saqlanadi'**
  String get ordersResolutionChoiceMetaReassign;

  /// No description provided for @ordersResolutionConfirmReassign.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis tanlansinmi?'**
  String get ordersResolutionConfirmReassign;

  /// No description provided for @ordersResolutionConfirmTextReassign.
  ///
  /// In uz, this message translates to:
  /// **'Avvalgi mutaxassisdan tashqari eng mos mutaxassis tanlanadi.'**
  String get ordersResolutionConfirmTextReassign;

  /// No description provided for @ordersResolutionSubmitReassign.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis'**
  String get ordersResolutionSubmitReassign;

  /// No description provided for @ordersResolutionBack.
  ///
  /// In uz, this message translates to:
  /// **'Orqaga'**
  String get ordersResolutionBack;

  /// No description provided for @ordersResolutionNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get ordersResolutionNote;

  /// No description provided for @ordersResolutionNotePh.
  ///
  /// In uz, this message translates to:
  /// **'Operator uchun qo\'shimcha ma\'lumot'**
  String get ordersResolutionNotePh;

  /// No description provided for @ordersResolutionError.
  ///
  /// In uz, this message translates to:
  /// **'Tanlovni yuborib bo\'lmadi'**
  String get ordersResolutionError;

  /// No description provided for @ordersResolutionLost.
  ///
  /// In uz, this message translates to:
  /// **'Javob kelmadi. Tanlovingiz o\'zgartirilmasdan qayta yuboriladi.'**
  String get ordersResolutionLost;

  /// No description provided for @ordersResolutionReassignSteps.
  ///
  /// In uz, this message translates to:
  /// **'Yangi mutaxassis bosqichlari'**
  String get ordersResolutionReassignSteps;

  /// No description provided for @ordersResolutionRstepChosen.
  ///
  /// In uz, this message translates to:
  /// **'Tanlov qabul qilindi'**
  String get ordersResolutionRstepChosen;

  /// No description provided for @ordersResolutionRstepSearching.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqilmoqda'**
  String get ordersResolutionRstepSearching;

  /// No description provided for @ordersResolutionRstepFound.
  ///
  /// In uz, this message translates to:
  /// **'{name} biriktirildi'**
  String ordersResolutionRstepFound(String name);

  /// No description provided for @ordersResolutionRstepContinue.
  ///
  /// In uz, this message translates to:
  /// **'Ish davom etadi'**
  String get ordersResolutionRstepContinue;

  /// No description provided for @ordersResolutionReassignWait.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya operatori so\'rovingizni ko\'rib chiqmoqda. Yangilik bo\'lishi bilan shu yerda va bildirishnomada ko\'rasiz.'**
  String get ordersResolutionReassignWait;

  /// No description provided for @ordersResolutionReassignGoing.
  ///
  /// In uz, this message translates to:
  /// **'Yangi mutaxassis biriktirildi. Buyurtma odatdagidek davom etadi.'**
  String get ordersResolutionReassignGoing;

  /// No description provided for @ordersResolutionClosedOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yopildi'**
  String get ordersResolutionClosedOrder;

  /// No description provided for @ordersResolutionClosedChatRead.
  ///
  /// In uz, this message translates to:
  /// **'Chat faqat o\'qish uchun'**
  String get ordersResolutionClosedChatRead;

  /// No description provided for @ordersResolutionClosedChatOpen.
  ///
  /// In uz, this message translates to:
  /// **'Chat tarixi saqlanadi'**
  String get ordersResolutionClosedChatOpen;

  /// No description provided for @ordersResolutionClosedChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat yopildi'**
  String get ordersResolutionClosedChat;

  /// No description provided for @ordersResolutionClosedCalls.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqlar o\'chirildi'**
  String get ordersResolutionClosedCalls;

  /// No description provided for @ordersResolutionClosedServices.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma bo\'yicha xizmatlar to\'xtatildi'**
  String get ordersResolutionClosedServices;

  /// No description provided for @ordersDetailTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get ordersDetailTitle;

  /// No description provided for @ordersEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali buyurtmangiz yo\'q'**
  String get ordersEmptyTitle;

  /// No description provided for @ordersEmptyCta.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarni ko\'rish'**
  String get ordersEmptyCta;

  /// No description provided for @ordersCase.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get ordersCase;

  /// No description provided for @ordersCaseAssigning.
  ///
  /// In uz, this message translates to:
  /// **'Tayinlanmoqda'**
  String get ordersCaseAssigning;

  /// No description provided for @ordersRowSpecialist.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis'**
  String get ordersRowSpecialist;

  /// No description provided for @ordersRowDetails.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma tafsilotlari'**
  String get ordersRowDetails;

  /// No description provided for @ordersRowHistory.
  ///
  /// In uz, this message translates to:
  /// **'Jarayon tarixi'**
  String get ordersRowHistory;

  /// No description provided for @ordersCreatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berildi: {date}'**
  String ordersCreatedAt(String date);

  /// No description provided for @ordersHistoryCreated.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berildi'**
  String get ordersHistoryCreated;

  /// No description provided for @ordersHistoryStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get ordersHistoryStarted;

  /// No description provided for @ordersHistoryResultLater.
  ///
  /// In uz, this message translates to:
  /// **'Natija shu yerda chiqadi'**
  String get ordersHistoryResultLater;

  /// No description provided for @ordersRequestShort.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya eng mos mutaxassisni tanlaydi'**
  String get ordersRequestShort;

  /// No description provided for @ordersAwaitingShort.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilgach, chat ochiladi'**
  String get ordersAwaitingShort;

  /// No description provided for @ordersChooseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qanday davom etamiz?'**
  String get ordersChooseTitle;

  /// No description provided for @ordersChooseShort.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis buyurtmani qabul qila olmadi'**
  String get ordersChooseShort;

  /// No description provided for @ordersChoose.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get ordersChoose;

  /// No description provided for @ordersResolvingShort.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya operatori shug\'ullanmoqda'**
  String get ordersResolvingShort;

  /// No description provided for @ordersStartWaitShort.
  ///
  /// In uz, this message translates to:
  /// **'Boshlagach, topshirish muddati hisoblanadi'**
  String get ordersStartWaitShort;

  /// No description provided for @ordersPausedShort.
  ///
  /// In uz, this message translates to:
  /// **'Davom etishi bilan shu yerda ko\'rasiz'**
  String get ordersPausedShort;

  /// No description provided for @ordersRateLeft.
  ///
  /// In uz, this message translates to:
  /// **'Baholash · {time} qoldi'**
  String ordersRateLeft(String time);

  /// No description provided for @ordersDueDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun'**
  String ordersDueDays(int n);

  /// No description provided for @ordersDueHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat'**
  String ordersDueHours(int n);

  /// No description provided for @ordersDueMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String ordersDueMinutes(int n);

  /// No description provided for @ordersCancelProblemLead.
  ///
  /// In uz, this message translates to:
  /// **'Fikringiz o\'zgargan bo\'lsa, buyurtmani bekor qilishingiz mumkin.'**
  String get ordersCancelProblemLead;

  /// No description provided for @ordersOptional.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get ordersOptional;

  /// No description provided for @ordersReviewReasonHint.
  ///
  /// In uz, this message translates to:
  /// **'Nima bo\'lganini batafsil yozing'**
  String get ordersReviewReasonHint;

  /// No description provided for @ordersSpeedWithin15Min.
  ///
  /// In uz, this message translates to:
  /// **'15 daqiqa ichida'**
  String get ordersSpeedWithin15Min;

  /// No description provided for @ordersSpeedWithin1Hour.
  ///
  /// In uz, this message translates to:
  /// **'1 soat ichida'**
  String get ordersSpeedWithin1Hour;

  /// No description provided for @ordersSpeedToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get ordersSpeedToday;

  /// No description provided for @ordersSpeedTomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get ordersSpeedTomorrow;

  /// No description provided for @ordersCallAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get ordersCallAudio;

  /// No description provided for @ordersCallVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video qo\'ng\'iroq'**
  String get ordersCallVideo;

  /// No description provided for @ordersCallAudioShort.
  ///
  /// In uz, this message translates to:
  /// **'Audio'**
  String get ordersCallAudioShort;

  /// No description provided for @ordersCallVideoShort.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get ordersCallVideoShort;

  /// No description provided for @ordersCallPeer.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassis'**
  String get ordersCallPeer;

  /// No description provided for @ordersCallFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni boshlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get ordersCallFailed;

  /// No description provided for @ordersCallUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmada hozircha qo\'ng\'iroq qilib bo\'lmaydi. Chatga yozing, mutaxassis javob beradi.'**
  String get ordersCallUnavailable;

  /// No description provided for @ordersCallEndCurrentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi qo\'ng\'iroq tugaydi'**
  String get ordersCallEndCurrentTitle;

  /// No description provided for @ordersCallEndCurrentText.
  ///
  /// In uz, this message translates to:
  /// **'Bir vaqtda bitta qo\'ng\'iroq bo\'ladi. Mutaxassisga qo\'ng\'iroq qilsangiz, davom etayotgan suhbat tugatiladi.'**
  String get ordersCallEndCurrentText;

  /// No description provided for @ordersCallEndCurrentConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tugatib, qo\'ng\'iroq qilish'**
  String get ordersCallEndCurrentConfirm;

  /// No description provided for @ordersTimelineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Jarayon'**
  String get ordersTimelineTitle;

  /// No description provided for @ordersBadgeChat.
  ///
  /// In uz, this message translates to:
  /// **'Himoyalangan chat'**
  String get ordersBadgeChat;

  /// No description provided for @ordersTimelineEstimated.
  ///
  /// In uz, this message translates to:
  /// **'taxminiy'**
  String get ordersTimelineEstimated;

  /// No description provided for @ordersTimelineWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get ordersTimelineWaiting;

  /// No description provided for @ordersCallRound.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish'**
  String get ordersCallRound;

  /// No description provided for @ordersCallChoose.
  ///
  /// In uz, this message translates to:
  /// **'Qanday qo\'ng\'iroq qilamiz?'**
  String get ordersCallChoose;

  /// No description provided for @ordersReplacementKept.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmangiz o\'zgarmaydi, faqat mutaxassis almashadi.'**
  String get ordersReplacementKept;

  /// No description provided for @ordersOutcomeNewTerms.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma shartlari yangilandi.'**
  String get ordersOutcomeNewTerms;

  /// No description provided for @organizationTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot'**
  String get organizationTitle;

  /// No description provided for @organizationListTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mening tashkilotim'**
  String get organizationListTitle;

  /// No description provided for @organizationLead.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlar tashkilotingiz va a\'zolarini boshqaring.'**
  String get organizationLead;

  /// No description provided for @organizationCreate.
  ///
  /// In uz, this message translates to:
  /// **'Yangi tashkilot'**
  String get organizationCreate;

  /// No description provided for @organizationEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha tashkilot yo\'q'**
  String get organizationEmpty;

  /// No description provided for @organizationEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo va xodim qo\'shish uchun tashkilot yarating.'**
  String get organizationEmptyText;

  /// No description provided for @organizationName.
  ///
  /// In uz, this message translates to:
  /// **'Nomi'**
  String get organizationName;

  /// No description provided for @organizationNameRequired.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot nomini yozing'**
  String get organizationNameRequired;

  /// No description provided for @organizationType.
  ///
  /// In uz, this message translates to:
  /// **'Turi'**
  String get organizationType;

  /// No description provided for @organizationTypeAdvocates.
  ///
  /// In uz, this message translates to:
  /// **'Advokat tashkiloti'**
  String get organizationTypeAdvocates;

  /// No description provided for @organizationPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon'**
  String get organizationPhone;

  /// No description provided for @organizationInn.
  ///
  /// In uz, this message translates to:
  /// **'STIR'**
  String get organizationInn;

  /// No description provided for @organizationRegion.
  ///
  /// In uz, this message translates to:
  /// **'Viloyat'**
  String get organizationRegion;

  /// No description provided for @organizationAddress.
  ///
  /// In uz, this message translates to:
  /// **'Manzil'**
  String get organizationAddress;

  /// No description provided for @organizationOptional.
  ///
  /// In uz, this message translates to:
  /// **'ixtiyoriy'**
  String get organizationOptional;

  /// No description provided for @organizationCreated.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot yaratildi'**
  String get organizationCreated;

  /// No description provided for @organizationCreateFailed.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot yaratilmadi'**
  String get organizationCreateFailed;

  /// No description provided for @organizationStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvda'**
  String get organizationStatusPending;

  /// No description provided for @organizationStatusVerified.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get organizationStatusVerified;

  /// No description provided for @organizationStatusRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get organizationStatusRejected;

  /// No description provided for @organizationStatusActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get organizationStatusActive;

  /// No description provided for @organizationStatusInactive.
  ///
  /// In uz, this message translates to:
  /// **'Nofaol'**
  String get organizationStatusInactive;

  /// No description provided for @organizationStatusSuspended.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatilgan'**
  String get organizationStatusSuspended;

  /// No description provided for @organizationStatusOwner.
  ///
  /// In uz, this message translates to:
  /// **'Egasi'**
  String get organizationStatusOwner;

  /// No description provided for @organizationStatusMember.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo'**
  String get organizationStatusMember;

  /// No description provided for @organizationStatusAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Administrator'**
  String get organizationStatusAdmin;

  /// No description provided for @organizationManage.
  ///
  /// In uz, this message translates to:
  /// **'Boshqaruv paneli'**
  String get organizationManage;

  /// No description provided for @organizationMembers.
  ///
  /// In uz, this message translates to:
  /// **'A\'zolar'**
  String get organizationMembers;

  /// No description provided for @organizationSumMembers.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} a\'zo}}'**
  String organizationSumMembers(int count);

  /// No description provided for @organizationSumVerified.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} tasi tasdiqlangan}}'**
  String organizationSumVerified(int count);

  /// No description provided for @organizationSumOrders.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} faol buyurtma}}'**
  String organizationSumOrders(int count);

  /// No description provided for @organizationSumCases.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ish}}'**
  String organizationSumCases(int count);

  /// No description provided for @organizationSumUrgent.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} Tezkor}}'**
  String organizationSumUrgent(int count);

  /// No description provided for @organizationWorkload.
  ///
  /// In uz, this message translates to:
  /// **'Ish yuklamasi'**
  String get organizationWorkload;

  /// No description provided for @organizationMembersHint.
  ///
  /// In uz, this message translates to:
  /// **'A\'zoni bossangiz, uning xizmatlari va ish yuki ochiladi.'**
  String get organizationMembersHint;

  /// No description provided for @organizationNoMembers.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilotda hali a\'zo yo\'q.'**
  String get organizationNoMembers;

  /// No description provided for @organizationActiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faol ishlar'**
  String get organizationActiveTitle;

  /// No description provided for @organizationTabOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get organizationTabOrders;

  /// No description provided for @organizationTabCases.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar'**
  String get organizationTabCases;

  /// No description provided for @organizationTabUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor'**
  String get organizationTabUrgent;

  /// No description provided for @organizationNoWorks.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda faol ish yo\'q.'**
  String get organizationNoWorks;

  /// No description provided for @organizationVerApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get organizationVerApproved;

  /// No description provided for @organizationVerPending.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get organizationVerPending;

  /// No description provided for @organizationVerRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get organizationVerRejected;

  /// No description provided for @organizationTypeAdvokat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get organizationTypeAdvokat;

  /// No description provided for @organizationTypeYurist.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get organizationTypeYurist;

  /// No description provided for @organizationUnrated.
  ///
  /// In uz, this message translates to:
  /// **'Hali baholanmagan'**
  String get organizationUnrated;

  /// No description provided for @organizationMemberLoad.
  ///
  /// In uz, this message translates to:
  /// **'{orders} buyurtma · {cases} ish · {urgent} Tezkor'**
  String organizationMemberLoad(int orders, int cases, int urgent);

  /// No description provided for @organizationKindOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get organizationKindOrder;

  /// No description provided for @organizationKindCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get organizationKindCase;

  /// No description provided for @organizationKindUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor so\'rov'**
  String get organizationKindUrgent;

  /// No description provided for @organizationKindDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi'**
  String get organizationKindDocument;

  /// No description provided for @organizationWorkPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get organizationWorkPending;

  /// No description provided for @organizationWorkInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get organizationWorkInProgress;

  /// No description provided for @organizationWorkActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get organizationWorkActive;

  /// No description provided for @organizationWorkCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get organizationWorkCompleted;

  /// No description provided for @organizationWorkCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get organizationWorkCancelled;

  /// No description provided for @organizationWorkClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Olingan'**
  String get organizationWorkClaimed;

  /// No description provided for @organizationWorkOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochiq'**
  String get organizationWorkOpen;

  /// No description provided for @organizationWorkUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get organizationWorkUntitled;

  /// No description provided for @organizationDetailId.
  ///
  /// In uz, this message translates to:
  /// **'Raqam'**
  String get organizationDetailId;

  /// No description provided for @organizationDetailKind.
  ///
  /// In uz, this message translates to:
  /// **'Turi'**
  String get organizationDetailKind;

  /// No description provided for @organizationDetailStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holat'**
  String get organizationDetailStatus;

  /// No description provided for @organizationDetailMember.
  ///
  /// In uz, this message translates to:
  /// **'Mas\'ul'**
  String get organizationDetailMember;

  /// No description provided for @organizationDetailClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get organizationDetailClient;

  /// No description provided for @organizationDetailCreated.
  ///
  /// In uz, this message translates to:
  /// **'Yaratilgan'**
  String get organizationDetailCreated;

  /// No description provided for @organizationDetailUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Yangilangan'**
  String get organizationDetailUpdated;

  /// No description provided for @organizationFilterMember.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo'**
  String get organizationFilterMember;

  /// No description provided for @organizationFilterStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holat'**
  String get organizationFilterStatus;

  /// No description provided for @organizationAllMembers.
  ///
  /// In uz, this message translates to:
  /// **'Barcha a\'zolar'**
  String get organizationAllMembers;

  /// No description provided for @organizationAllStatuses.
  ///
  /// In uz, this message translates to:
  /// **'Barcha holatlar'**
  String get organizationAllStatuses;

  /// No description provided for @organizationTotal.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{Jami: {count}}}'**
  String organizationTotal(int count);

  /// No description provided for @organizationAddMember.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo qo\'shish'**
  String get organizationAddMember;

  /// No description provided for @organizationAddSearch.
  ///
  /// In uz, this message translates to:
  /// **'Ism yoki telefon'**
  String get organizationAddSearch;

  /// No description provided for @organizationAddPickTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kimni qo\'shasiz?'**
  String get organizationAddPickTitle;

  /// No description provided for @organizationAddChange.
  ///
  /// In uz, this message translates to:
  /// **'Boshqasini tanlash'**
  String get organizationAddChange;

  /// No description provided for @organizationAddRole.
  ///
  /// In uz, this message translates to:
  /// **'Lavozim'**
  String get organizationAddRole;

  /// No description provided for @organizationAddRoleHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, katta yurist'**
  String get organizationAddRoleHint;

  /// No description provided for @organizationAddDone.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo qo\'shildi'**
  String get organizationAddDone;

  /// No description provided for @organizationAddFailed.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo qo\'shilmadi'**
  String get organizationAddFailed;

  /// No description provided for @organizationAddEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hech kim topilmadi'**
  String get organizationAddEmpty;

  /// No description provided for @organizationAddPickRequired.
  ///
  /// In uz, this message translates to:
  /// **'Kimni qo\'shishni tanlang'**
  String get organizationAddPickRequired;

  /// No description provided for @organizationAddDenied.
  ///
  /// In uz, this message translates to:
  /// **'Bu tashkilotga a\'zo qo\'sha olmaysiz.'**
  String get organizationAddDenied;

  /// No description provided for @organizationNotOwnerNote.
  ///
  /// In uz, this message translates to:
  /// **'Siz bu tashkilot egasi emassiz. Faqat a\'zolar ro\'yxati ko\'rinadi.'**
  String get organizationNotOwnerNote;

  /// No description provided for @organizationMemberKicker.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot a\'zosi'**
  String get organizationMemberKicker;

  /// No description provided for @organizationTabServices.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get organizationTabServices;

  /// No description provided for @organizationTabWorkload.
  ///
  /// In uz, this message translates to:
  /// **'Ish yuki'**
  String get organizationTabWorkload;

  /// No description provided for @organizationMemberNotFound.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo topilmadi'**
  String get organizationMemberNotFound;

  /// No description provided for @organizationMemberNotFoundText.
  ///
  /// In uz, this message translates to:
  /// **'Bu mutaxassis tashkilotingiz a\'zolari orasida yo\'q.'**
  String get organizationMemberNotFoundText;

  /// No description provided for @organizationServicesLead.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo xizmatlarini boshqarasiz: holat va o\'chirish. Qoidalarni a\'zo o\'zi qabul qiladi.'**
  String get organizationServicesLead;

  /// No description provided for @profileTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In uz, this message translates to:
  /// **'Profil rasmi yangilandi.'**
  String get profilePhotoUpdated;

  /// No description provided for @profileNotSet.
  ///
  /// In uz, this message translates to:
  /// **'Kiritilmagan'**
  String get profileNotSet;

  /// No description provided for @profileLoadError.
  ///
  /// In uz, this message translates to:
  /// **'Profilni yuklab bo\'lmadi'**
  String get profileLoadError;

  /// No description provided for @profileMenuPersonal.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy ma\'lumotlar'**
  String get profileMenuPersonal;

  /// No description provided for @profileMenuLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Til va mavzu'**
  String get profileMenuLanguage;

  /// No description provided for @profileMenuOtpChannel.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodlari'**
  String get profileMenuOtpChannel;

  /// No description provided for @profileMenuSessions.
  ///
  /// In uz, this message translates to:
  /// **'Faol sessiyalar'**
  String get profileMenuSessions;

  /// No description provided for @profileMenuNotifications.
  ///
  /// In uz, this message translates to:
  /// **'Xabarnoma sozlamalari'**
  String get profileMenuNotifications;

  /// No description provided for @profileMenuLegal.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy hujjatlar'**
  String get profileMenuLegal;

  /// No description provided for @profileMenuOrders.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat buyurtmalarim'**
  String get profileMenuOrders;

  /// No description provided for @profileMenuDocumentRequests.
  ///
  /// In uz, this message translates to:
  /// **'Yuridik hujjatlarim'**
  String get profileMenuDocumentRequests;

  /// No description provided for @profileMenuUrgentRequests.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Advokat so\'rovlarim'**
  String get profileMenuUrgentRequests;

  /// No description provided for @profileMenuReviews.
  ///
  /// In uz, this message translates to:
  /// **'Baholash va sharhlar'**
  String get profileMenuReviews;

  /// No description provided for @profileTfaOff.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirilgan'**
  String get profileTfaOff;

  /// No description provided for @profileSignOut.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish'**
  String get profileSignOut;

  /// No description provided for @profileSignOutTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobdan chiqasizmi?'**
  String get profileSignOutTitle;

  /// No description provided for @profileSignOutText.
  ///
  /// In uz, this message translates to:
  /// **'Qayta kirish uchun telefon raqamingiz va parolingiz kerak bo\'ladi.'**
  String get profileSignOutText;

  /// No description provided for @profileDataSoon.
  ///
  /// In uz, this message translates to:
  /// **'Hali mavjud emas'**
  String get profileDataSoon;

  /// No description provided for @profileDataDownloadTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumotlarimni yuklab olish'**
  String get profileDataDownloadTitle;

  /// No description provided for @profileEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profilni tahrirlash'**
  String get profileEditTitle;

  /// No description provided for @profileName.
  ///
  /// In uz, this message translates to:
  /// **'Ism'**
  String get profileName;

  /// No description provided for @profileNamePh.
  ///
  /// In uz, this message translates to:
  /// **'Ismingiz'**
  String get profileNamePh;

  /// No description provided for @profileEmail.
  ///
  /// In uz, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileEmailPh.
  ///
  /// In uz, this message translates to:
  /// **'you@email.com'**
  String get profileEmailPh;

  /// No description provided for @profilePhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon'**
  String get profilePhone;

  /// No description provided for @profilePhotoHint.
  ///
  /// In uz, this message translates to:
  /// **'JPG yoki PNG, 512×512 gacha'**
  String get profilePhotoHint;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni olib tashlash'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni o\'qib bo\'lmadi. Boshqa rasm tanlang.'**
  String get profilePhotoFailed;

  /// No description provided for @profileNameShort.
  ///
  /// In uz, this message translates to:
  /// **'Kamida 2 ta harf kiriting'**
  String get profileNameShort;

  /// No description provided for @profileEmailInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Email noto\'g\'ri, masalan: ism@mail.uz'**
  String get profileEmailInvalid;

  /// No description provided for @profileSaved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi.'**
  String get profileSaved;

  /// No description provided for @profileSaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab bo\'lmadi'**
  String get profileSaveFailed;

  /// No description provided for @profileLanguageSection.
  ///
  /// In uz, this message translates to:
  /// **'Ilova tili'**
  String get profileLanguageSection;

  /// No description provided for @profileThemeSection.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu'**
  String get profileThemeSection;

  /// No description provided for @profileThemeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Qurilma bo\'yicha'**
  String get profileThemeSystem;

  /// No description provided for @profileThemeLight.
  ///
  /// In uz, this message translates to:
  /// **'Yorug\''**
  String get profileThemeLight;

  /// No description provided for @profileThemeDark.
  ///
  /// In uz, this message translates to:
  /// **'Qorong\'i'**
  String get profileThemeDark;

  /// No description provided for @profileTfaTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ikki bosqichli himoya (2FA)'**
  String get profileTfaTitle;

  /// No description provided for @profileTfaDesc.
  ///
  /// In uz, this message translates to:
  /// **'Har kirishda tasdiq kodi siz tanlagan usulda keladi: Telegram bot, SMS, Telegram Verification Codes yoki Authenticator ilova. Shunda hisobingiz xavfsizroq bo\'ladi.'**
  String get profileTfaDesc;

  /// No description provided for @profileTfaEnabledBadge.
  ///
  /// In uz, this message translates to:
  /// **'Yoqilgan'**
  String get profileTfaEnabledBadge;

  /// No description provided for @profileTfaCurrentMethod.
  ///
  /// In uz, this message translates to:
  /// **'Joriy usul'**
  String get profileTfaCurrentMethod;

  /// No description provided for @profileTfaMethodTotp.
  ///
  /// In uz, this message translates to:
  /// **'Authenticator ilova'**
  String get profileTfaMethodTotp;

  /// No description provided for @profileTfaMethodTotpText.
  ///
  /// In uz, this message translates to:
  /// **'Kod Authenticator ilovasida (Google/Microsoft Authenticator) har 30 soniyada yangilanadi.'**
  String get profileTfaMethodTotpText;

  /// No description provided for @profileTfaMethodCode.
  ///
  /// In uz, this message translates to:
  /// **'Bir martalik kod'**
  String get profileTfaMethodCode;

  /// No description provided for @profileTfaMethodCodeText.
  ///
  /// In uz, this message translates to:
  /// **'Har kirishda 6 xonali kod «Tasdiqlash kodlari» bo\'limida tanlangan usulda yuboriladi.'**
  String get profileTfaMethodCodeText;

  /// No description provided for @profileTfaMandatory.
  ///
  /// In uz, this message translates to:
  /// **'Sizning rolingiz uchun ikki bosqichli himoya majburiy. Uni o\'chirib bo\'lmaydi.'**
  String get profileTfaMandatory;

  /// No description provided for @profileTfaMandatoryEnable.
  ///
  /// In uz, this message translates to:
  /// **'Sizning rolingiz uchun ikki bosqichli himoya majburiy. Uni hozir yoqing: Authenticator ilova yoki bir martalik kod orqali.'**
  String get profileTfaMandatoryEnable;

  /// No description provided for @profileTfaSwitchToTotp.
  ///
  /// In uz, this message translates to:
  /// **'Authenticator ilovaga o\'tish'**
  String get profileTfaSwitchToTotp;

  /// No description provided for @profileTfaDisable.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get profileTfaDisable;

  /// No description provided for @profileTfaDisableTitle.
  ///
  /// In uz, this message translates to:
  /// **'2FA o\'chirilsinmi?'**
  String get profileTfaDisableTitle;

  /// No description provided for @profileTfaDisableText.
  ///
  /// In uz, this message translates to:
  /// **'Kirishda faqat parol so\'raladi.'**
  String get profileTfaDisableText;

  /// No description provided for @profileTfaEnabled.
  ///
  /// In uz, this message translates to:
  /// **'2FA yoqildi.'**
  String get profileTfaEnabled;

  /// No description provided for @profileTfaDisabled.
  ///
  /// In uz, this message translates to:
  /// **'2FA o\'chirildi.'**
  String get profileTfaDisabled;

  /// No description provided for @profileTfaErrStart.
  ///
  /// In uz, this message translates to:
  /// **'Amalni bajarib bo\'lmadi. Qayta urining.'**
  String get profileTfaErrStart;

  /// No description provided for @profileTfaErrVerify.
  ///
  /// In uz, this message translates to:
  /// **'Kod noto\'g\'ri yoki muddati o\'tgan. Qayta urining.'**
  String get profileTfaErrVerify;

  /// No description provided for @profileTfaCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Sizga yuborilgan kod'**
  String get profileTfaCodeLabel;

  /// No description provided for @profileTfaTotpSetupTitle.
  ///
  /// In uz, this message translates to:
  /// **'Authenticator ilovasini ulash'**
  String get profileTfaTotpSetupTitle;

  /// No description provided for @profileTfaScanHint.
  ///
  /// In uz, this message translates to:
  /// **'QR kodni Google Authenticator, Authy yoki shunga o\'xshash ilovada skanerlang, so\'ng 6 xonali kodni kiriting.'**
  String get profileTfaScanHint;

  /// No description provided for @profileTfaSecretLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yoki kalitni qo\'lda kiriting'**
  String get profileTfaSecretLabel;

  /// No description provided for @profileTfaTotpCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ilovadagi 6 xonali kod'**
  String get profileTfaTotpCodeLabel;

  /// No description provided for @profileTfaOpenInApp.
  ///
  /// In uz, this message translates to:
  /// **'Authenticator ilovasida ochish'**
  String get profileTfaOpenInApp;

  /// No description provided for @profileTfaQrUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'QR kodni ko\'rsatib bo\'lmadi. Kalitni qo\'lda kiriting yoki ilovada oching.'**
  String get profileTfaQrUnavailable;

  /// No description provided for @profileTfaVerify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get profileTfaVerify;

  /// No description provided for @profileOtpExpiresIn.
  ///
  /// In uz, this message translates to:
  /// **'Kod yana {time} amal qiladi'**
  String profileOtpExpiresIn(String time);

  /// No description provided for @profileOtpExpired.
  ///
  /// In uz, this message translates to:
  /// **'Kod muddati tugadi. Yangisini so\'rang.'**
  String get profileOtpExpired;

  /// No description provided for @profileOtpBlockedFor.
  ///
  /// In uz, this message translates to:
  /// **'Kodni {time} dan keyin qayta kiritish mumkin.'**
  String profileOtpBlockedFor(String time);

  /// No description provided for @profileOtpResend.
  ///
  /// In uz, this message translates to:
  /// **'Kodni qayta yuborish'**
  String get profileOtpResend;

  /// No description provided for @profileOtpResendIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish: {time}'**
  String profileOtpResendIn(String time);

  /// No description provided for @profileOtpResent.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod yuborildi. Oldingi kod endi amal qilmaydi.'**
  String get profileOtpResent;

  /// No description provided for @profileOtpResendError.
  ///
  /// In uz, this message translates to:
  /// **'Kodni qayta yuborib bo\'lmadi. Birozdan so\'ng urinib ko\'ring.'**
  String get profileOtpResendError;

  /// No description provided for @profileOtpNewCode.
  ///
  /// In uz, this message translates to:
  /// **'Yangi kod olish'**
  String get profileOtpNewCode;

  /// No description provided for @profileOtpChannelDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kirish, 2FA va muhim amallar uchun kodlar qaysi usulda kelishini tanlang. Yangi usul shu usulda kelgan kodni tasdiqlaganingizdan keyingina yoqiladi.'**
  String get profileOtpChannelDesc;

  /// No description provided for @profileOtpChannelCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Joriy usul'**
  String get profileOtpChannelCurrent;

  /// No description provided for @profileOtpChannelChoose.
  ///
  /// In uz, this message translates to:
  /// **'Usullar'**
  String get profileOtpChannelChoose;

  /// No description provided for @profileOtpChannelCurrentBadge.
  ///
  /// In uz, this message translates to:
  /// **'Joriy'**
  String get profileOtpChannelCurrentBadge;

  /// No description provided for @profileOtpChannelDefaultBadge.
  ///
  /// In uz, this message translates to:
  /// **'Standart'**
  String get profileOtpChannelDefaultBadge;

  /// No description provided for @profileOtpChannelPickOther.
  ///
  /// In uz, this message translates to:
  /// **'O\'zgartirish uchun boshqa usulni tanlang.'**
  String get profileOtpChannelPickOther;

  /// No description provided for @profileOtpChannelSend.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodini yuborish'**
  String get profileOtpChannelSend;

  /// No description provided for @profileOtpChannelModalTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi usulni tasdiqlang'**
  String get profileOtpChannelModalTitle;

  /// No description provided for @profileOtpChannelCodeLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash kodi'**
  String get profileOtpChannelCodeLabel;

  /// No description provided for @profileOtpChannelConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get profileOtpChannelConfirm;

  /// No description provided for @profileOtpChannelSuccessTitle.
  ///
  /// In uz, this message translates to:
  /// **'Usul o\'zgartirildi'**
  String get profileOtpChannelSuccessTitle;

  /// No description provided for @profileOtpChannelSuccess.
  ///
  /// In uz, this message translates to:
  /// **'Endi tasdiqlash kodlari {method} orqali keladi.'**
  String profileOtpChannelSuccess(String method);

  /// No description provided for @profileOtpChannelIncorrect.
  ///
  /// In uz, this message translates to:
  /// **'Kod noto\'g\'ri yoki muddati o\'tgan. Qayta urinib ko\'ring.'**
  String get profileOtpChannelIncorrect;

  /// No description provided for @profileOtpChannelNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu tasdiqlash so\'rovi topilmadi yoki allaqachon ishlatilgan. Yangi kod so\'rang.'**
  String get profileOtpChannelNotFound;

  /// No description provided for @profileOtpChannelInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Bu usulni tanlab bo\'lmaydi. Boshqa usulni tanlang.'**
  String get profileOtpChannelInvalid;

  /// No description provided for @profileOtpChannelSessionExpired.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya muddati tugadi. Qaytadan kiring.'**
  String get profileOtpChannelSessionExpired;

  /// No description provided for @profileOtpChannelError.
  ///
  /// In uz, this message translates to:
  /// **'Amalni bajarib bo\'lmadi. Qayta urining.'**
  String get profileOtpChannelError;

  /// No description provided for @profileOtpChannelNoOther.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha boshqa usul mavjud emas.'**
  String get profileOtpChannelNoOther;

  /// No description provided for @profileOtpChannelUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'{method} orqali kod yuborib bo\'lmadi. Bu usul vaqtincha ishlamayapti. Boshqa usulni tanlang yoki birozdan so\'ng qayta urining.'**
  String profileOtpChannelUnavailable(String method);

  /// No description provided for @profileOtpChannelOpenBot.
  ///
  /// In uz, this message translates to:
  /// **'Telegram botni ochish'**
  String get profileOtpChannelOpenBot;

  /// No description provided for @profileOtpChannelMissing.
  ///
  /// In uz, this message translates to:
  /// **'Bu sozlama hozircha mavjud emas.'**
  String get profileOtpChannelMissing;

  /// No description provided for @profileOtpMethodTelegramBot.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya Telegram boti'**
  String get profileOtpMethodTelegramBot;

  /// No description provided for @profileOtpMethodTelegramBotDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod Tezkor Himoya Verification Codes Telegram botidan keladi.'**
  String get profileOtpMethodTelegramBotDesc;

  /// No description provided for @profileOtpMethodSms.
  ///
  /// In uz, this message translates to:
  /// **'SMS'**
  String get profileOtpMethodSms;

  /// No description provided for @profileOtpMethodSmsDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod shu telefon raqamiga SMS bo\'lib keladi.'**
  String get profileOtpMethodSmsDesc;

  /// No description provided for @profileOtpMethodGateway.
  ///
  /// In uz, this message translates to:
  /// **'Telegram Verification Codes'**
  String get profileOtpMethodGateway;

  /// No description provided for @profileOtpMethodGatewayDesc.
  ///
  /// In uz, this message translates to:
  /// **'Kod Telegramning rasmiy tasdiqlash xizmati orqali keladi.'**
  String get profileOtpMethodGatewayDesc;

  /// No description provided for @profileOtpSentTelegramBot.
  ///
  /// In uz, this message translates to:
  /// **'Kod Tezkor Himoya Telegram botiga yuborildi. Botni oching va kelgan 6 xonali kodni kiriting.'**
  String get profileOtpSentTelegramBot;

  /// No description provided for @profileOtpSentSms.
  ///
  /// In uz, this message translates to:
  /// **'Kod {phone} raqamiga SMS orqali yuborildi.'**
  String profileOtpSentSms(String phone);

  /// No description provided for @profileOtpSentGateway.
  ///
  /// In uz, this message translates to:
  /// **'Kod {phone} raqamiga Telegram Verification Codes orqali yuborildi.'**
  String profileOtpSentGateway(String phone);

  /// No description provided for @profileSessionsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Faol sessiyalar yo\'q.'**
  String get profileSessionsEmpty;

  /// No description provided for @profileSessionDevice.
  ///
  /// In uz, this message translates to:
  /// **'Qurilma'**
  String get profileSessionDevice;

  /// No description provided for @profileSessionThisDevice.
  ///
  /// In uz, this message translates to:
  /// **'Shu qurilma'**
  String get profileSessionThisDevice;

  /// No description provided for @profileSessionRevoke.
  ///
  /// In uz, this message translates to:
  /// **'Chiqarish'**
  String get profileSessionRevoke;

  /// No description provided for @profileSessionRevokeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sessiyani yakunlaysizmi?'**
  String get profileSessionRevokeTitle;

  /// No description provided for @profileSessionRevokeText.
  ///
  /// In uz, this message translates to:
  /// **'Shu qurilmadagi kirish yopiladi.'**
  String get profileSessionRevokeText;

  /// No description provided for @profileSessionRevokeCurrentText.
  ///
  /// In uz, this message translates to:
  /// **'Bu siz hozir foydalanayotgan qurilma. Yakunlasangiz, hisobdan chiqasiz.'**
  String get profileSessionRevokeCurrentText;

  /// No description provided for @profileSessionRevokeFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sessiyani yakunlab bo\'lmadi'**
  String get profileSessionRevokeFailed;

  /// No description provided for @profileReviewsPendingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Baholanmagan ishlar'**
  String get profileReviewsPendingTitle;

  /// No description provided for @profileReviewsPendingLead.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan ishlaringizni baholang.'**
  String get profileReviewsPendingLead;

  /// No description provided for @profileReviewsRate.
  ///
  /// In uz, this message translates to:
  /// **'Baholash'**
  String get profileReviewsRate;

  /// No description provided for @profileReviewsMineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mening sharhlarim'**
  String get profileReviewsMineTitle;

  /// No description provided for @profileReviewsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Baholanmagan ish yo\'q. Ish yakunlangach shu yerda ko\'rinadi.'**
  String get profileReviewsEmpty;

  /// No description provided for @profileReviewsNoPending.
  ///
  /// In uz, this message translates to:
  /// **'Baholanmagan ish yo\'q'**
  String get profileReviewsNoPending;

  /// No description provided for @profileReviewsNoMine.
  ///
  /// In uz, this message translates to:
  /// **'Qoldirgan sharhlaringiz shu yerda ko\'rinadi.'**
  String get profileReviewsNoMine;

  /// No description provided for @profileReviewsModalTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni baholash'**
  String get profileReviewsModalTitle;

  /// No description provided for @profileReviewsRatingLabel.
  ///
  /// In uz, this message translates to:
  /// **'Bahoyingiz'**
  String get profileReviewsRatingLabel;

  /// No description provided for @profileReviewsCommentLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get profileReviewsCommentLabel;

  /// No description provided for @profileReviewsCommentPh.
  ///
  /// In uz, this message translates to:
  /// **'Tajribangiz haqida yozing…'**
  String get profileReviewsCommentPh;

  /// No description provided for @profileReviewsThanks.
  ///
  /// In uz, this message translates to:
  /// **'Sharhingiz uchun rahmat!'**
  String get profileReviewsThanks;

  /// No description provided for @profileReviewsSendFailed.
  ///
  /// In uz, this message translates to:
  /// **'Bahoni yuborib bo\'lmadi'**
  String get profileReviewsSendFailed;

  /// No description provided for @profileRating1.
  ///
  /// In uz, this message translates to:
  /// **'Juda yomon'**
  String get profileRating1;

  /// No description provided for @profileRating2.
  ///
  /// In uz, this message translates to:
  /// **'Yomon'**
  String get profileRating2;

  /// No description provided for @profileRating3.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get profileRating3;

  /// No description provided for @profileRating4.
  ///
  /// In uz, this message translates to:
  /// **'Yaxshi'**
  String get profileRating4;

  /// No description provided for @profileRating5.
  ///
  /// In uz, this message translates to:
  /// **'A\'lo'**
  String get profileRating5;

  /// No description provided for @profileRatingStar.
  ///
  /// In uz, this message translates to:
  /// **'{n} yulduz'**
  String profileRatingStar(int n);

  /// No description provided for @profileAppVersion.
  ///
  /// In uz, this message translates to:
  /// **'Versiya {version}'**
  String profileAppVersion(String version);

  /// No description provided for @profilePhotoChange.
  ///
  /// In uz, this message translates to:
  /// **'Rasmni almashtirish'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoAdd.
  ///
  /// In uz, this message translates to:
  /// **'Rasm qo\'shish'**
  String get profilePhotoAdd;

  /// No description provided for @profilePhoneHint.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqami hisobingizga bog\'langan. Uni o\'zgartirib bo\'lmaydi.'**
  String get profilePhoneHint;

  /// No description provided for @profileSessionsHint.
  ///
  /// In uz, this message translates to:
  /// **'Notanish qurilmani ko\'rsangiz, uni darhol chiqaring.'**
  String get profileSessionsHint;

  /// No description provided for @profileTfaChooseMethod.
  ///
  /// In uz, this message translates to:
  /// **'Usulni tanlang'**
  String get profileTfaChooseMethod;

  /// No description provided for @profileTfaRecommended.
  ///
  /// In uz, this message translates to:
  /// **'Tavsiya etiladi'**
  String get profileTfaRecommended;

  /// No description provided for @profileSecuritySignIn.
  ///
  /// In uz, this message translates to:
  /// **'Kirish va qurilmalar'**
  String get profileSecuritySignIn;

  /// No description provided for @profileSecurityEventsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xavfsizlik hodisalari'**
  String get profileSecurityEventsTitle;

  /// No description provided for @profileSecurityEventsLead.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qurilma yoki IP\'dan kirish va kod urinishlari shu yerda ko\'rinadi.'**
  String get profileSecurityEventsLead;

  /// No description provided for @profileSecurityEventsEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Shubhali hodisalar yo\'q'**
  String get profileSecurityEventsEmpty;

  /// No description provided for @profileLogPrivate.
  ///
  /// In uz, this message translates to:
  /// **'Bu ma\'lumot faqat sizga ko\'rinadi.'**
  String get profileLogPrivate;

  /// No description provided for @profileLogLogin.
  ///
  /// In uz, this message translates to:
  /// **'Tizimga kirish'**
  String get profileLogLogin;

  /// No description provided for @profileLogLogout.
  ///
  /// In uz, this message translates to:
  /// **'Tizimdan chiqish'**
  String get profileLogLogout;

  /// No description provided for @profileLogSuspiciousLogin.
  ///
  /// In uz, this message translates to:
  /// **'Shubhali kirish (IP o\'zgardi)'**
  String get profileLogSuspiciousLogin;

  /// No description provided for @profileLogPasswordChanged.
  ///
  /// In uz, this message translates to:
  /// **'Parol o\'zgartirildi'**
  String get profileLogPasswordChanged;

  /// No description provided for @profileLogTwoFactorEnabled.
  ///
  /// In uz, this message translates to:
  /// **'2FA yoqildi'**
  String get profileLogTwoFactorEnabled;

  /// No description provided for @profileLogTwoFactorDisabled.
  ///
  /// In uz, this message translates to:
  /// **'2FA o\'chirildi'**
  String get profileLogTwoFactorDisabled;

  /// No description provided for @profileLogNewDeviceLogin.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qurilmadan kirish'**
  String get profileLogNewDeviceLogin;

  /// No description provided for @profileLogNewIpLogin.
  ///
  /// In uz, this message translates to:
  /// **'Yangi IP manzildan kirish'**
  String get profileLogNewIpLogin;

  /// No description provided for @profileLogFailedLogin.
  ///
  /// In uz, this message translates to:
  /// **'Kirish urinishi muvaffaqiyatsiz'**
  String get profileLogFailedLogin;

  /// No description provided for @profileLogOtpFailed.
  ///
  /// In uz, this message translates to:
  /// **'Noto\'g\'ri kod kiritildi'**
  String get profileLogOtpFailed;

  /// No description provided for @profileLogSessionRevoked.
  ///
  /// In uz, this message translates to:
  /// **'Sessiya yopildi'**
  String get profileLogSessionRevoked;

  /// No description provided for @profileLogPasswordReset.
  ///
  /// In uz, this message translates to:
  /// **'Parol tiklandi'**
  String get profileLogPasswordReset;

  /// No description provided for @profileLogTelegramLinked.
  ///
  /// In uz, this message translates to:
  /// **'Telegram ulandi'**
  String get profileLogTelegramLinked;

  /// No description provided for @profileLogOtpDeliveryChanged.
  ///
  /// In uz, this message translates to:
  /// **'Kod yuborish usuli o\'zgartirildi'**
  String get profileLogOtpDeliveryChanged;

  /// No description provided for @profileDataDeleteButton.
  ///
  /// In uz, this message translates to:
  /// **'Hisobni o\'chirish'**
  String get profileDataDeleteButton;

  /// No description provided for @profileDataDeleteText.
  ///
  /// In uz, this message translates to:
  /// **'Nima o\'chirilishi va nima saqlanishini ko\'ring, so\'ng so\'rov yuboring.'**
  String get profileDataDeleteText;

  /// No description provided for @profileDeleteSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingizni o\'chirmoqchimisiz?'**
  String get profileDeleteSheetTitle;

  /// No description provided for @profileDeleteSheetLead.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov veb-saytdagi sahifadan yuboriladi. Natija haqida sizga xabar beramiz.'**
  String get profileDeleteSheetLead;

  /// No description provided for @profileDeleteRemoved.
  ///
  /// In uz, this message translates to:
  /// **'Hisob yopiladi. Ism, telefon raqami, chatlardagi xabarlar va fayllar o\'chiriladi.'**
  String get profileDeleteRemoved;

  /// No description provided for @profileDeleteKept.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yozuvlari qonun talabiga ko\'ra saqlanadi.'**
  String get profileDeleteKept;

  /// No description provided for @profileDeleteActive.
  ///
  /// In uz, this message translates to:
  /// **'Tugallanmagan buyurtmangiz bo\'lsa, u bo\'yicha yordam beramiz.'**
  String get profileDeleteActive;

  /// No description provided for @profileDeleteFinal.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirilgan hisobni tiklab bo\'lmaydi.'**
  String get profileDeleteFinal;

  /// No description provided for @profileDeleteContinue.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborishga o\'tish'**
  String get profileDeleteContinue;

  /// No description provided for @recordingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv yozuvlari'**
  String get recordingsTitle;

  /// No description provided for @recordingsMenu.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv yozuvlari'**
  String get recordingsMenu;

  /// No description provided for @recordingsPrivacy.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvlar faqat shu telefonda saqlanadi. Ular Tezkor Himoyaga yuklanmaydi va zaxira nusxalariga kirmaydi.'**
  String get recordingsPrivacy;

  /// No description provided for @recordingsPrivacyKeep.
  ///
  /// In uz, this message translates to:
  /// **'Ilova o\'chirilsa yoki telefon almashtirilsa, yozuvlar yo\'qoladi. Keraklisini «Ulashish» orqali saqlab qo\'ying.'**
  String get recordingsPrivacyKeep;

  /// No description provided for @recordingsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali yozuv yo\'q'**
  String get recordingsEmptyTitle;

  /// No description provided for @recordingsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq paytida yuqoridagi yozib olish tugmasini bosing.'**
  String get recordingsEmptyText;

  /// No description provided for @recordingsRecovered.
  ///
  /// In uz, this message translates to:
  /// **'Tiklangan'**
  String get recordingsRecovered;

  /// No description provided for @recordingsRecoveredHint.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv paytida ilova yopilib qolgan. Oxirgi soniyalar yozilmagan bo\'lishi mumkin.'**
  String get recordingsRecoveredHint;

  /// No description provided for @recordingsConsentBy.
  ///
  /// In uz, this message translates to:
  /// **'Rozilik: {names}'**
  String recordingsConsentBy(String names);

  /// No description provided for @recordingsAllowedBy.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat: {names}'**
  String recordingsAllowedBy(String names);

  /// No description provided for @recordingsNotified.
  ///
  /// In uz, this message translates to:
  /// **'Xabardor qilingan: {names}'**
  String recordingsNotified(String names);

  /// No description provided for @recordingsPlay.
  ///
  /// In uz, this message translates to:
  /// **'Tinglash'**
  String get recordingsPlay;

  /// No description provided for @recordingsShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get recordingsShare;

  /// No description provided for @recordingsDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get recordingsDelete;

  /// No description provided for @recordingsDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvni o\'chirish'**
  String get recordingsDeleteTitle;

  /// No description provided for @recordingsDeleteLead.
  ///
  /// In uz, this message translates to:
  /// **'U shu telefondan butunlay o\'chadi va uni qaytarib bo\'lmaydi.'**
  String get recordingsDeleteLead;

  /// No description provided for @recordingsDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get recordingsDeleteFailed;

  /// No description provided for @recordingsDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv o\'chirildi'**
  String get recordingsDeleted;

  /// No description provided for @recordingsNoApp.
  ///
  /// In uz, this message translates to:
  /// **'Bu faylni ochadigan ilova topilmadi. Uni «Ulashish» orqali oching.'**
  String get recordingsNoApp;

  /// No description provided for @recordingsMissing.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv fayli topilmadi'**
  String get recordingsMissing;

  /// No description provided for @recordingsShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ulashib bo\'lmadi'**
  String get recordingsShareFailed;

  /// No description provided for @recordingsTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami: {count} ta · {size}'**
  String recordingsTotal(int count, String size);

  /// No description provided for @recordingsUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv'**
  String get recordingsUntitled;

  /// No description provided for @recordingsToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get recordingsToday;

  /// No description provided for @recordingsYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get recordingsYesterday;

  /// No description provided for @recordingsToFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarimga yuklash'**
  String get recordingsToFiles;

  /// No description provided for @recordingsToFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz papkasiga qo\'ying, u yerda matnga o\'girsa bo\'ladi'**
  String get recordingsToFilesHint;

  /// No description provided for @regionsTashkent.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent shahri'**
  String get regionsTashkent;

  /// No description provided for @regionsAndijan.
  ///
  /// In uz, this message translates to:
  /// **'Andijon viloyati'**
  String get regionsAndijan;

  /// No description provided for @regionsBukhara.
  ///
  /// In uz, this message translates to:
  /// **'Buxoro viloyati'**
  String get regionsBukhara;

  /// No description provided for @regionsFergana.
  ///
  /// In uz, this message translates to:
  /// **'Farg‘ona viloyati'**
  String get regionsFergana;

  /// No description provided for @regionsJizzakh.
  ///
  /// In uz, this message translates to:
  /// **'Jizzax viloyati'**
  String get regionsJizzakh;

  /// No description provided for @regionsNamangan.
  ///
  /// In uz, this message translates to:
  /// **'Namangan viloyati'**
  String get regionsNamangan;

  /// No description provided for @regionsNavoi.
  ///
  /// In uz, this message translates to:
  /// **'Navoiy viloyati'**
  String get regionsNavoi;

  /// No description provided for @regionsKashkadarya.
  ///
  /// In uz, this message translates to:
  /// **'Qashqadaryo viloyati'**
  String get regionsKashkadarya;

  /// No description provided for @regionsKarakalpakstan.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpog‘iston Respublikasi'**
  String get regionsKarakalpakstan;

  /// No description provided for @regionsSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand viloyati'**
  String get regionsSamarkand;

  /// No description provided for @regionsSyrdarya.
  ///
  /// In uz, this message translates to:
  /// **'Sirdaryo viloyati'**
  String get regionsSyrdarya;

  /// No description provided for @regionsSurkhandarya.
  ///
  /// In uz, this message translates to:
  /// **'Surxondaryo viloyati'**
  String get regionsSurkhandarya;

  /// No description provided for @regionsTashkentRegion.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent viloyati'**
  String get regionsTashkentRegion;

  /// No description provided for @regionsKhorezm.
  ///
  /// In uz, this message translates to:
  /// **'Xorazm viloyati'**
  String get regionsKhorezm;

  /// No description provided for @regionsShortTashkent.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent shahri'**
  String get regionsShortTashkent;

  /// No description provided for @regionsShortAndijan.
  ///
  /// In uz, this message translates to:
  /// **'Andijon'**
  String get regionsShortAndijan;

  /// No description provided for @regionsShortBukhara.
  ///
  /// In uz, this message translates to:
  /// **'Buxoro'**
  String get regionsShortBukhara;

  /// No description provided for @regionsShortFergana.
  ///
  /// In uz, this message translates to:
  /// **'Farg\'ona'**
  String get regionsShortFergana;

  /// No description provided for @regionsShortJizzakh.
  ///
  /// In uz, this message translates to:
  /// **'Jizzax'**
  String get regionsShortJizzakh;

  /// No description provided for @regionsShortNamangan.
  ///
  /// In uz, this message translates to:
  /// **'Namangan'**
  String get regionsShortNamangan;

  /// No description provided for @regionsShortNavoi.
  ///
  /// In uz, this message translates to:
  /// **'Navoiy'**
  String get regionsShortNavoi;

  /// No description provided for @regionsShortKashkadarya.
  ///
  /// In uz, this message translates to:
  /// **'Qashqadaryo'**
  String get regionsShortKashkadarya;

  /// No description provided for @regionsShortKarakalpakstan.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpog\'iston Respublikasi'**
  String get regionsShortKarakalpakstan;

  /// No description provided for @regionsShortSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand'**
  String get regionsShortSamarkand;

  /// No description provided for @regionsShortSyrdarya.
  ///
  /// In uz, this message translates to:
  /// **'Sirdaryo'**
  String get regionsShortSyrdarya;

  /// No description provided for @regionsShortSurkhandarya.
  ///
  /// In uz, this message translates to:
  /// **'Surxondaryo'**
  String get regionsShortSurkhandarya;

  /// No description provided for @regionsShortTashkentRegion.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent viloyati'**
  String get regionsShortTashkentRegion;

  /// No description provided for @regionsShortKhorezm.
  ///
  /// In uz, this message translates to:
  /// **'Xorazm'**
  String get regionsShortKhorezm;

  /// No description provided for @scannerTooltip.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni skanerlash'**
  String get scannerTooltip;

  /// No description provided for @scannerCameraTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga ruxsat berilmagan'**
  String get scannerCameraTitle;

  /// No description provided for @scannerCameraLead.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni skanerlash uchun telefon sozlamalarida Tezkor Himoyaga kamerani yoqing.'**
  String get scannerCameraLead;

  /// No description provided for @scannerCameraShort.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga ruxsat berilmagan. Uni telefon sozlamalarida yoqing'**
  String get scannerCameraShort;

  /// No description provided for @scannerOpenSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get scannerOpenSettings;

  /// No description provided for @scannerCameraRestricted.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda kamera cheklangan, shuning uchun skanerlab bo\'lmaydi'**
  String get scannerCameraRestricted;

  /// No description provided for @scannerUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda hujjat skaneri yo\'q'**
  String get scannerUnavailable;

  /// No description provided for @scannerNetwork.
  ///
  /// In uz, this message translates to:
  /// **'Skaner birinchi ochilganda yuklab olinadi. Internetni yoqib, qayta urinib ko\'ring'**
  String get scannerNetwork;

  /// No description provided for @scannerFailed.
  ///
  /// In uz, this message translates to:
  /// **'Skanerni ochib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerFailed;

  /// No description provided for @scannerWriteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sahifalarni saqlab bo\'lmadi. Telefonda joy borligini tekshirib, qayta urinib ko\'ring.'**
  String get scannerWriteFailed;

  /// No description provided for @scannerImportFailed.
  ///
  /// In uz, this message translates to:
  /// **'Suratlarni ochib bo\'lmadi'**
  String get scannerImportFailed;

  /// No description provided for @scannerDropped.
  ///
  /// In uz, this message translates to:
  /// **'Bitta hujjatga ko\'pi bilan {max} ta sahifa olinadi. Qolganlari qo\'shilmadi'**
  String scannerDropped(int max);

  /// No description provided for @scannerReviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi skan'**
  String get scannerReviewTitle;

  /// No description provided for @scannerPages.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} sahifa}}'**
  String scannerPages(int count);

  /// No description provided for @scannerNameLabel.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat nomi'**
  String get scannerNameLabel;

  /// No description provided for @scannerDefaultName.
  ///
  /// In uz, this message translates to:
  /// **'Skan {date}'**
  String scannerDefaultName(String date);

  /// No description provided for @scannerAddPage.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa qo\'shish'**
  String get scannerAddPage;

  /// No description provided for @scannerAddCamera.
  ///
  /// In uz, this message translates to:
  /// **'Kamera bilan skanerlash'**
  String get scannerAddCamera;

  /// No description provided for @scannerAddCameraHint.
  ///
  /// In uz, this message translates to:
  /// **'Chetlari o\'zi topiladi va to\'g\'rilanadi'**
  String get scannerAddCameraHint;

  /// No description provided for @scannerAddGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereyadan'**
  String get scannerAddGallery;

  /// No description provided for @scannerAddGalleryHint.
  ///
  /// In uz, this message translates to:
  /// **'Suratdagi hujjat chetlari o\'zi kesiladi'**
  String get scannerAddGalleryHint;

  /// No description provided for @scannerLimit.
  ///
  /// In uz, this message translates to:
  /// **'Bitta hujjatga ko\'pi bilan {max} ta sahifa'**
  String scannerLimit(int max);

  /// No description provided for @scannerWriting.
  ///
  /// In uz, this message translates to:
  /// **'Sahifalar tayyorlanmoqda'**
  String get scannerWriting;

  /// No description provided for @scannerSavePdf.
  ///
  /// In uz, this message translates to:
  /// **'PDF saqlash'**
  String get scannerSavePdf;

  /// No description provided for @scannerShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get scannerShare;

  /// No description provided for @scannerView.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rish'**
  String get scannerView;

  /// No description provided for @scannerSaved.
  ///
  /// In uz, this message translates to:
  /// **'Skan saqlandi'**
  String get scannerSaved;

  /// No description provided for @scannerSavedAction.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlarim'**
  String get scannerSavedAction;

  /// No description provided for @scannerSaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab bo\'lmadi. Telefonda joy borligini tekshirib, qayta urinib ko\'ring.'**
  String get scannerSaveFailed;

  /// No description provided for @scannerBuildFailed.
  ///
  /// In uz, this message translates to:
  /// **'PDF tayyorlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerBuildFailed;

  /// No description provided for @scannerPageTitle.
  ///
  /// In uz, this message translates to:
  /// **'{n}-sahifa'**
  String scannerPageTitle(int n);

  /// No description provided for @scannerPageCounter.
  ///
  /// In uz, this message translates to:
  /// **'{page} / {total}'**
  String scannerPageCounter(int page, int total);

  /// No description provided for @scannerPageRotate.
  ///
  /// In uz, this message translates to:
  /// **'Burish'**
  String get scannerPageRotate;

  /// No description provided for @scannerPageDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get scannerPageDelete;

  /// No description provided for @scannerPageMoveEarlier.
  ///
  /// In uz, this message translates to:
  /// **'Oldinga surish'**
  String get scannerPageMoveEarlier;

  /// No description provided for @scannerPageMoveLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinga surish'**
  String get scannerPageMoveLater;

  /// No description provided for @scannerPageActions.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa amallari'**
  String get scannerPageActions;

  /// No description provided for @scannerPageDeleted.
  ///
  /// In uz, this message translates to:
  /// **'{n}-sahifa o\'chirildi'**
  String scannerPageDeleted(int n);

  /// No description provided for @scannerUndo.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish'**
  String get scannerUndo;

  /// No description provided for @scannerDiscardTitle.
  ///
  /// In uz, this message translates to:
  /// **'Chiqib ketasizmi?'**
  String get scannerDiscardTitle;

  /// No description provided for @scannerDiscardLead.
  ///
  /// In uz, this message translates to:
  /// **'Skan saqlanmaydi. Sahifalar o\'chadi va ularni qaytarib bo\'lmaydi.'**
  String get scannerDiscardLead;

  /// No description provided for @scannerDiscard.
  ///
  /// In uz, this message translates to:
  /// **'Saqlamasdan chiqish'**
  String get scannerDiscard;

  /// No description provided for @scannerKeep.
  ///
  /// In uz, this message translates to:
  /// **'Qolish'**
  String get scannerKeep;

  /// No description provided for @scannerEmptyReviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa qolmadi'**
  String get scannerEmptyReviewTitle;

  /// No description provided for @scannerEmptyReviewText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi sahifa qo\'shing yoki chiqib keting.'**
  String get scannerEmptyReviewText;

  /// No description provided for @scannerListTitle.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlarim'**
  String get scannerListTitle;

  /// No description provided for @scannerMenu.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlarim'**
  String get scannerMenu;

  /// No description provided for @scannerPrivacy.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlangan hujjatlar faqat shu telefonda saqlanadi. Ular Tezkor Himoyaga yuklanmaydi va zaxira nusxalariga kirmaydi.'**
  String get scannerPrivacy;

  /// No description provided for @scannerPrivacyKeep.
  ///
  /// In uz, this message translates to:
  /// **'Ilova o\'chirilsa yoki telefon almashtirilsa, ular yo\'qoladi. Keraklisini «Ulashish» orqali saqlab qo\'ying.'**
  String get scannerPrivacyKeep;

  /// No description provided for @scannerEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali skan yo\'q'**
  String get scannerEmptyTitle;

  /// No description provided for @scannerEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni kamera bilan skanerlang. Chetlari o\'zi to\'g\'rilanadi va PDF bo\'ladi.'**
  String get scannerEmptyText;

  /// No description provided for @scannerEmptyNoScanner.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda hujjat skaneri yo\'q. Skanerlangan hujjatlar shu yerda ko\'rinadi.'**
  String get scannerEmptyNoScanner;

  /// No description provided for @scannerNew.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni skanerlash'**
  String get scannerNew;

  /// No description provided for @scannerRename.
  ///
  /// In uz, this message translates to:
  /// **'Nomini o\'zgartirish'**
  String get scannerRename;

  /// No description provided for @scannerRenameTitle.
  ///
  /// In uz, this message translates to:
  /// **'Skan nomi'**
  String get scannerRenameTitle;

  /// No description provided for @scannerRenameEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Nom yozing'**
  String get scannerRenameEmpty;

  /// No description provided for @scannerRenameFailed.
  ///
  /// In uz, this message translates to:
  /// **'Nomini o\'zgartirib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerRenameFailed;

  /// No description provided for @scannerDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Skanni o\'chirish'**
  String get scannerDeleteTitle;

  /// No description provided for @scannerDeleteLead.
  ///
  /// In uz, this message translates to:
  /// **'U shu telefondan butunlay o\'chadi va uni qaytarib bo\'lmaydi.'**
  String get scannerDeleteLead;

  /// No description provided for @scannerDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Skan o\'chirildi'**
  String get scannerDeleted;

  /// No description provided for @scannerDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerDeleteFailed;

  /// No description provided for @scannerMissing.
  ///
  /// In uz, this message translates to:
  /// **'Skan fayli topilmadi'**
  String get scannerMissing;

  /// No description provided for @scannerOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Skanni ochib bo\'lmadi'**
  String get scannerOpenFailed;

  /// No description provided for @scannerPdfSubtitle.
  ///
  /// In uz, this message translates to:
  /// **'Skan'**
  String get scannerPdfSubtitle;

  /// No description provided for @scannerTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami: {count} ta · {size}'**
  String scannerTotal(int count, String size);

  /// No description provided for @scannerToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get scannerToday;

  /// No description provided for @scannerYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get scannerYesterday;

  /// No description provided for @scannerEditHint.
  ///
  /// In uz, this message translates to:
  /// **'Sahifani bosib tahrirlang. Tartibni o\'zgartirish uchun bosib turib suring.'**
  String get scannerEditHint;

  /// No description provided for @scannerToolCrop.
  ///
  /// In uz, this message translates to:
  /// **'Kesish'**
  String get scannerToolCrop;

  /// No description provided for @scannerToolFilter.
  ///
  /// In uz, this message translates to:
  /// **'Filtr'**
  String get scannerToolFilter;

  /// No description provided for @scannerToolText.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get scannerToolText;

  /// No description provided for @scannerFilterOriginal.
  ///
  /// In uz, this message translates to:
  /// **'Asl'**
  String get scannerFilterOriginal;

  /// No description provided for @scannerFilterAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avto'**
  String get scannerFilterAuto;

  /// No description provided for @scannerFilterBright.
  ///
  /// In uz, this message translates to:
  /// **'Yorqin'**
  String get scannerFilterBright;

  /// No description provided for @scannerFilterGray.
  ///
  /// In uz, this message translates to:
  /// **'Kulrang'**
  String get scannerFilterGray;

  /// No description provided for @scannerFilterBw.
  ///
  /// In uz, this message translates to:
  /// **'Oq-qora'**
  String get scannerFilterBw;

  /// No description provided for @scannerFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasiga'**
  String get scannerFilterAll;

  /// No description provided for @scannerFilterAllDone.
  ///
  /// In uz, this message translates to:
  /// **'Filtr hamma sahifaga qo\'llandi'**
  String get scannerFilterAllDone;

  /// No description provided for @scannerCropTitle.
  ///
  /// In uz, this message translates to:
  /// **'Chetlarni kesish'**
  String get scannerCropTitle;

  /// No description provided for @scannerCropAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avto'**
  String get scannerCropAuto;

  /// No description provided for @scannerCropFull.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq'**
  String get scannerCropFull;

  /// No description provided for @scannerCropApply.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llash'**
  String get scannerCropApply;

  /// No description provided for @scannerCropHint.
  ///
  /// In uz, this message translates to:
  /// **'Burchaklarni hujjat chetlariga suring'**
  String get scannerCropHint;

  /// No description provided for @scannerCropInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Burchaklar noto\'g\'ri turibdi. Ularni hujjat chetlariga qo\'ying'**
  String get scannerCropInvalid;

  /// No description provided for @scannerCropArea.
  ///
  /// In uz, this message translates to:
  /// **'Kesish maydoni'**
  String get scannerCropArea;

  /// No description provided for @scannerTextTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa matni'**
  String get scannerTextTitle;

  /// No description provided for @scannerTextReading.
  ///
  /// In uz, this message translates to:
  /// **'Matn o\'qilmoqda'**
  String get scannerTextReading;

  /// No description provided for @scannerTextEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu sahifada matn topilmadi'**
  String get scannerTextEmpty;

  /// No description provided for @scannerTextEmptyHint.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa tiniq va to\'g\'ri burilganini tekshiring.'**
  String get scannerTextEmptyHint;

  /// No description provided for @scannerTextFailed.
  ///
  /// In uz, this message translates to:
  /// **'Matnni o\'qib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerTextFailed;

  /// No description provided for @scannerTextCopy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olish'**
  String get scannerTextCopy;

  /// No description provided for @scannerTextCopied.
  ///
  /// In uz, this message translates to:
  /// **'Matn nusxalandi'**
  String get scannerTextCopied;

  /// No description provided for @scannerTextNote.
  ///
  /// In uz, this message translates to:
  /// **'Matnni tekshirib oling. Ba\'zi harflar xato o\'qilishi mumkin.'**
  String get scannerTextNote;

  /// No description provided for @scannerShareLead.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni qanday yuboramiz?'**
  String get scannerShareLead;

  /// No description provided for @scannerSharePdf.
  ///
  /// In uz, this message translates to:
  /// **'PDF fayl'**
  String get scannerSharePdf;

  /// No description provided for @scannerSharePdfHint.
  ///
  /// In uz, this message translates to:
  /// **'Bitta fayl · {size}'**
  String scannerSharePdfHint(String size);

  /// No description provided for @scannerShareImages.
  ///
  /// In uz, this message translates to:
  /// **'Rasmlar (JPG)'**
  String get scannerShareImages;

  /// No description provided for @scannerShareImagesHint.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta rasm}}'**
  String scannerShareImagesHint(int count);

  /// No description provided for @scannerRenderFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sahifani ishlab bo\'lmadi. U asl holida qoldi.'**
  String get scannerRenderFailed;

  /// No description provided for @scannerExportFailed.
  ///
  /// In uz, this message translates to:
  /// **'Rasmlarni tayyorlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerExportFailed;

  /// No description provided for @scannerCaptureModesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nimani skanerlaymiz?'**
  String get scannerCaptureModesTitle;

  /// No description provided for @scannerCaptureModesLead.
  ///
  /// In uz, this message translates to:
  /// **'Turini tanlang. Qolganini ilova o\'zi qiladi.'**
  String get scannerCaptureModesLead;

  /// No description provided for @scannerCaptureModeDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get scannerCaptureModeDocument;

  /// No description provided for @scannerCaptureModeDocumentHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir yoki bir nechta sahifa'**
  String get scannerCaptureModeDocumentHint;

  /// No description provided for @scannerCaptureModeIdCard.
  ///
  /// In uz, this message translates to:
  /// **'ID karta'**
  String get scannerCaptureModeIdCard;

  /// No description provided for @scannerCaptureModeIdCardHint.
  ///
  /// In uz, this message translates to:
  /// **'Ikki tomoni bitta A4 varaqda'**
  String get scannerCaptureModeIdCardHint;

  /// No description provided for @scannerCaptureModeBook.
  ///
  /// In uz, this message translates to:
  /// **'Kitob'**
  String get scannerCaptureModeBook;

  /// No description provided for @scannerCaptureModeBookHint.
  ///
  /// In uz, this message translates to:
  /// **'Ochiq ikki bet alohida sahifa bo\'ladi'**
  String get scannerCaptureModeBookHint;

  /// No description provided for @scannerCaptureModeText.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get scannerCaptureModeText;

  /// No description provided for @scannerCaptureModeTextHint.
  ///
  /// In uz, this message translates to:
  /// **'Rasmdagi yozuv matnga aylanadi'**
  String get scannerCaptureModeTextHint;

  /// No description provided for @scannerCaptureModeIdPhoto.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat uchun surat'**
  String get scannerCaptureModeIdPhoto;

  /// No description provided for @scannerCaptureModeIdPhotoHint.
  ///
  /// In uz, this message translates to:
  /// **'3×4 va boshqa o\'lchamlar, oq fon'**
  String get scannerCaptureModeIdPhotoHint;

  /// No description provided for @scannerCaptureCamera.
  ///
  /// In uz, this message translates to:
  /// **'Kamera'**
  String get scannerCaptureCamera;

  /// No description provided for @scannerCaptureGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereya'**
  String get scannerCaptureGallery;

  /// No description provided for @scannerCaptureRetake.
  ///
  /// In uz, this message translates to:
  /// **'Qayta olish'**
  String get scannerCaptureRetake;

  /// No description provided for @scannerCaptureAgain.
  ///
  /// In uz, this message translates to:
  /// **'Qayta skanerlash'**
  String get scannerCaptureAgain;

  /// No description provided for @scannerCaptureEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sahifalar kelmadi'**
  String get scannerCaptureEmptyTitle;

  /// No description provided for @scannerCaptureEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Qayta skanerlab ko\'ring.'**
  String get scannerCaptureEmptyText;

  /// No description provided for @scannerCaptureComposeFailed.
  ///
  /// In uz, this message translates to:
  /// **'Varaqni tayyorlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerCaptureComposeFailed;

  /// No description provided for @scannerCaptureIdHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Ikki tomonini oling'**
  String get scannerCaptureIdHeadline;

  /// No description provided for @scannerCaptureIdLead.
  ///
  /// In uz, this message translates to:
  /// **'Ikkala tomon bitta A4 varaqqa haqiqiy o\'lchamda joylanadi.'**
  String get scannerCaptureIdLead;

  /// No description provided for @scannerCaptureIdFront.
  ///
  /// In uz, this message translates to:
  /// **'Old tomoni'**
  String get scannerCaptureIdFront;

  /// No description provided for @scannerCaptureIdBack.
  ///
  /// In uz, this message translates to:
  /// **'Orqa tomoni'**
  String get scannerCaptureIdBack;

  /// No description provided for @scannerCaptureIdFrontPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Kartani old tomoni bilan qo\'ying'**
  String get scannerCaptureIdFrontPrompt;

  /// No description provided for @scannerCaptureIdBackPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Endi kartani ag\'daring'**
  String get scannerCaptureIdBackPrompt;

  /// No description provided for @scannerCaptureIdBackWait.
  ///
  /// In uz, this message translates to:
  /// **'Avval old tomonini oling'**
  String get scannerCaptureIdBackWait;

  /// No description provided for @scannerCaptureIdFrontOnly.
  ///
  /// In uz, this message translates to:
  /// **'Orqa tomoni bo\'lmasa, varaqqa faqat old tomoni joylanadi.'**
  String get scannerCaptureIdFrontOnly;

  /// No description provided for @scannerCaptureBookLead.
  ///
  /// In uz, this message translates to:
  /// **'Chiziqni betlar orasidagi bukilgan joyga suring.'**
  String get scannerCaptureBookLead;

  /// No description provided for @scannerCaptureBookCounter.
  ///
  /// In uz, this message translates to:
  /// **'{index} / {count}'**
  String scannerCaptureBookCounter(int index, int count);

  /// No description provided for @scannerCaptureBookSpread.
  ///
  /// In uz, this message translates to:
  /// **'{n}-yoyilma'**
  String scannerCaptureBookSpread(int n);

  /// No description provided for @scannerCaptureBookLeft.
  ///
  /// In uz, this message translates to:
  /// **'Chap bet'**
  String get scannerCaptureBookLeft;

  /// No description provided for @scannerCaptureBookRight.
  ///
  /// In uz, this message translates to:
  /// **'O\'ng bet'**
  String get scannerCaptureBookRight;

  /// No description provided for @scannerCaptureBookCenter.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtaga'**
  String get scannerCaptureBookCenter;

  /// No description provided for @scannerCaptureBookSplit.
  ///
  /// In uz, this message translates to:
  /// **'Betlarga bo\'lish'**
  String get scannerCaptureBookSplit;

  /// No description provided for @scannerCaptureBookResult.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} sahifa bo\'ladi}}'**
  String scannerCaptureBookResult(int count);

  /// No description provided for @scannerCaptureBookLine.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'lish chizig\'i'**
  String get scannerCaptureBookLine;

  /// No description provided for @scannerCaptureBookLoading.
  ///
  /// In uz, this message translates to:
  /// **'Yoyilmalar tayyorlanmoqda'**
  String get scannerCaptureBookLoading;

  /// No description provided for @scannerCaptureTextProgress.
  ///
  /// In uz, this message translates to:
  /// **'{done} / {total} sahifa o\'qildi'**
  String scannerCaptureTextProgress(int done, int total);

  /// No description provided for @scannerCaptureTextWords.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} so\'z}}'**
  String scannerCaptureTextWords(int count);

  /// No description provided for @scannerCaptureTextSaveAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini saqlash'**
  String get scannerCaptureTextSaveAll;

  /// No description provided for @scannerCaptureTextSaveHint.
  ///
  /// In uz, this message translates to:
  /// **'Sahifalar PDF bo\'lib «Skanerlarim»ga tushadi.'**
  String get scannerCaptureTextSaveHint;

  /// No description provided for @scannerCaptureTextSaved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi'**
  String get scannerCaptureTextSaved;

  /// No description provided for @scannerCaptureTextFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl sifatida'**
  String get scannerCaptureTextFile;

  /// No description provided for @scannerCaptureTextFileLead.
  ///
  /// In uz, this message translates to:
  /// **'Matn qaysi formatda yuborilsin?'**
  String get scannerCaptureTextFileLead;

  /// No description provided for @scannerCaptureTextWord.
  ///
  /// In uz, this message translates to:
  /// **'Word hujjati'**
  String get scannerCaptureTextWord;

  /// No description provided for @scannerCaptureTextWordHint.
  ///
  /// In uz, this message translates to:
  /// **'DOCX · tahrirlasa bo\'ladi'**
  String get scannerCaptureTextWordHint;

  /// No description provided for @scannerCaptureTextTxt.
  ///
  /// In uz, this message translates to:
  /// **'Matn fayli'**
  String get scannerCaptureTextTxt;

  /// No description provided for @scannerCaptureTextTxtHint.
  ///
  /// In uz, this message translates to:
  /// **'TXT · har qanday ilovada ochiladi'**
  String get scannerCaptureTextTxtHint;

  /// No description provided for @scannerCaptureTextFileFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni tayyorlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerCaptureTextFileFailed;

  /// No description provided for @scannerCaptureTextPageFailed.
  ///
  /// In uz, this message translates to:
  /// **'Bu sahifani o\'qib bo\'lmadi'**
  String get scannerCaptureTextPageFailed;

  /// No description provided for @scannerCaptureTextPageEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu sahifada matn yo\'q'**
  String get scannerCaptureTextPageEmpty;

  /// No description provided for @scannerCaptureTextCopyPage.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa matnini nusxalash'**
  String get scannerCaptureTextCopyPage;

  /// No description provided for @scannerCaptureTextUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda matnni o\'qib bo\'lmaydi'**
  String get scannerCaptureTextUnavailable;

  /// No description provided for @scannerCaptureTextModel.
  ///
  /// In uz, this message translates to:
  /// **'Matnni o\'qish uchun model yuklab olinadi. Internetni yoqib, qayta urinib ko\'ring.'**
  String get scannerCaptureTextModel;

  /// No description provided for @scannerCapturePhotoHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Surat oling yoki tanlang'**
  String get scannerCapturePhotoHeadline;

  /// No description provided for @scannerCapturePhotoLead.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga to\'g\'ri qarang. Yorug\'lik yuzga tekis tushsin.'**
  String get scannerCapturePhotoLead;

  /// No description provided for @scannerCapturePhotoTake.
  ///
  /// In uz, this message translates to:
  /// **'Suratga olish'**
  String get scannerCapturePhotoTake;

  /// No description provided for @scannerCapturePhotoTakeHint.
  ///
  /// In uz, this message translates to:
  /// **'Kamera ochiladi'**
  String get scannerCapturePhotoTakeHint;

  /// No description provided for @scannerCapturePhotoPick.
  ///
  /// In uz, this message translates to:
  /// **'Galereyadan tanlash'**
  String get scannerCapturePhotoPick;

  /// No description provided for @scannerCapturePhotoPickHint.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor suratdan'**
  String get scannerCapturePhotoPickHint;

  /// No description provided for @scannerCapturePhotoPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Surat tayyorlanmoqda'**
  String get scannerCapturePhotoPreparing;

  /// No description provided for @scannerCapturePhotoNoPerson.
  ///
  /// In uz, this message translates to:
  /// **'Suratda odam topilmadi. Boshqa surat tanlang.'**
  String get scannerCapturePhotoNoPerson;

  /// No description provided for @scannerCapturePhotoNoBackground.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda fon almashtirilmaydi. Kesish va o\'lcham ishlaydi.'**
  String get scannerCapturePhotoNoBackground;

  /// No description provided for @scannerCapturePhotoSize.
  ///
  /// In uz, this message translates to:
  /// **'O\'lcham'**
  String get scannerCapturePhotoSize;

  /// No description provided for @scannerCapturePhotoBackground.
  ///
  /// In uz, this message translates to:
  /// **'Fon rangi'**
  String get scannerCapturePhotoBackground;

  /// No description provided for @scannerCapturePhotoBgWhite.
  ///
  /// In uz, this message translates to:
  /// **'Oq'**
  String get scannerCapturePhotoBgWhite;

  /// No description provided for @scannerCapturePhotoBgBlue.
  ///
  /// In uz, this message translates to:
  /// **'Och ko\'k'**
  String get scannerCapturePhotoBgBlue;

  /// No description provided for @scannerCapturePhotoBgGrey.
  ///
  /// In uz, this message translates to:
  /// **'Kulrang'**
  String get scannerCapturePhotoBgGrey;

  /// No description provided for @scannerCapturePhotoSize3x4.
  ///
  /// In uz, this message translates to:
  /// **'3×4 sm'**
  String get scannerCapturePhotoSize3x4;

  /// No description provided for @scannerCapturePhotoSize35x45.
  ///
  /// In uz, this message translates to:
  /// **'3,5×4,5 sm'**
  String get scannerCapturePhotoSize35x45;

  /// No description provided for @scannerCapturePhotoSize5x5.
  ///
  /// In uz, this message translates to:
  /// **'5×5 sm'**
  String get scannerCapturePhotoSize5x5;

  /// No description provided for @scannerCapturePhotoSize4x6.
  ///
  /// In uz, this message translates to:
  /// **'4×6 sm'**
  String get scannerCapturePhotoSize4x6;

  /// No description provided for @scannerCapturePhotoSize3x4Hint.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'p hujjatlar uchun'**
  String get scannerCapturePhotoSize3x4Hint;

  /// No description provided for @scannerCapturePhotoSize35x45Hint.
  ///
  /// In uz, this message translates to:
  /// **'Pasport va viza'**
  String get scannerCapturePhotoSize35x45Hint;

  /// No description provided for @scannerCapturePhotoSize5x5Hint.
  ///
  /// In uz, this message translates to:
  /// **'AQSh vizasi, 2×2 dyuym'**
  String get scannerCapturePhotoSize5x5Hint;

  /// No description provided for @scannerCapturePhotoSize4x6Hint.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma va shaxsiy ish'**
  String get scannerCapturePhotoSize4x6Hint;

  /// No description provided for @scannerCapturePhotoGuide.
  ///
  /// In uz, this message translates to:
  /// **'Boshni oval ichiga joylang. Suring yoki ikki barmoq bilan kattalashtiring.'**
  String get scannerCapturePhotoGuide;

  /// No description provided for @scannerCapturePhotoFit.
  ///
  /// In uz, this message translates to:
  /// **'Avto'**
  String get scannerCapturePhotoFit;

  /// No description provided for @scannerCapturePhotoChange.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa surat'**
  String get scannerCapturePhotoChange;

  /// No description provided for @scannerCapturePhotoResultTitle.
  ///
  /// In uz, this message translates to:
  /// **'Surat tayyor'**
  String get scannerCapturePhotoResultTitle;

  /// No description provided for @scannerCapturePhotoResultLead.
  ///
  /// In uz, this message translates to:
  /// **'Bitta surat yoki chop etish varag\'ini tanlang.'**
  String get scannerCapturePhotoResultLead;

  /// No description provided for @scannerCapturePhotoSingle.
  ///
  /// In uz, this message translates to:
  /// **'Bitta surat'**
  String get scannerCapturePhotoSingle;

  /// No description provided for @scannerCapturePhotoSingleHint.
  ///
  /// In uz, this message translates to:
  /// **'JPG · {size}'**
  String scannerCapturePhotoSingleHint(String size);

  /// No description provided for @scannerCapturePhotoSheetA4.
  ///
  /// In uz, this message translates to:
  /// **'A4 varaq'**
  String get scannerCapturePhotoSheetA4;

  /// No description provided for @scannerCapturePhotoSheet10x15.
  ///
  /// In uz, this message translates to:
  /// **'10×15 sm surat qog\'ozi'**
  String get scannerCapturePhotoSheet10x15;

  /// No description provided for @scannerCapturePhotoCopies.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta surat}}'**
  String scannerCapturePhotoCopies(int count);

  /// No description provided for @scannerCapturePhotoSaveScans.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlarimga saqlash'**
  String get scannerCapturePhotoSaveScans;

  /// No description provided for @scannerCapturePhotoFailed.
  ///
  /// In uz, this message translates to:
  /// **'Suratni tayyorlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get scannerCapturePhotoFailed;

  /// No description provided for @scannerCapturePhotoFrame.
  ///
  /// In uz, this message translates to:
  /// **'Surat ramkasi'**
  String get scannerCapturePhotoFrame;

  /// No description provided for @scannerEditorTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get scannerEditorTitle;

  /// No description provided for @scannerEditorTool.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlash'**
  String get scannerEditorTool;

  /// No description provided for @scannerEditorUndo.
  ///
  /// In uz, this message translates to:
  /// **'Ortga'**
  String get scannerEditorUndo;

  /// No description provided for @scannerEditorRedo.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarish'**
  String get scannerEditorRedo;

  /// No description provided for @scannerEditorApply.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llash'**
  String get scannerEditorApply;

  /// No description provided for @scannerEditorDiscardTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirlar saqlanmaydimi?'**
  String get scannerEditorDiscardTitle;

  /// No description provided for @scannerEditorDiscardLead.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'llanmagan o\'zgarishlar o\'chadi.'**
  String get scannerEditorDiscardLead;

  /// No description provided for @scannerEditorSelect.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get scannerEditorSelect;

  /// No description provided for @scannerEditorPen.
  ///
  /// In uz, this message translates to:
  /// **'Qalam'**
  String get scannerEditorPen;

  /// No description provided for @scannerEditorMarker.
  ///
  /// In uz, this message translates to:
  /// **'Marker'**
  String get scannerEditorMarker;

  /// No description provided for @scannerEditorErase.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirg\'ich'**
  String get scannerEditorErase;

  /// No description provided for @scannerEditorRect.
  ///
  /// In uz, this message translates to:
  /// **'Ramka'**
  String get scannerEditorRect;

  /// No description provided for @scannerEditorArrow.
  ///
  /// In uz, this message translates to:
  /// **'Strelka'**
  String get scannerEditorArrow;

  /// No description provided for @scannerEditorText.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get scannerEditorText;

  /// No description provided for @scannerEditorSign.
  ///
  /// In uz, this message translates to:
  /// **'Imzo'**
  String get scannerEditorSign;

  /// No description provided for @scannerEditorWatermark.
  ///
  /// In uz, this message translates to:
  /// **'Suv belgisi'**
  String get scannerEditorWatermark;

  /// No description provided for @scannerEditorAdjust.
  ///
  /// In uz, this message translates to:
  /// **'Sozlash'**
  String get scannerEditorAdjust;

  /// No description provided for @scannerEditorBrightness.
  ///
  /// In uz, this message translates to:
  /// **'Yorqinlik'**
  String get scannerEditorBrightness;

  /// No description provided for @scannerEditorContrast.
  ///
  /// In uz, this message translates to:
  /// **'Kontrast'**
  String get scannerEditorContrast;

  /// No description provided for @scannerEditorSelectHint.
  ///
  /// In uz, this message translates to:
  /// **'Belgini bosing — uni surish, kattalashtirish yoki o\'chirish mumkin.'**
  String get scannerEditorSelectHint;

  /// No description provided for @scannerEditorSelectedHint.
  ///
  /// In uz, this message translates to:
  /// **'Barmoq bilan suring. Ikki barmoq bilan kattalashtiring yoki bursangiz bo\'ladi.'**
  String get scannerEditorSelectedHint;

  /// No description provided for @scannerEditorTextTitle.
  ///
  /// In uz, this message translates to:
  /// **'Matn qo\'shish'**
  String get scannerEditorTextTitle;

  /// No description provided for @scannerEditorTextHint.
  ///
  /// In uz, this message translates to:
  /// **'Matnni yozing'**
  String get scannerEditorTextHint;

  /// No description provided for @scannerEditorAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get scannerEditorAdd;

  /// No description provided for @scannerEditorSignTitle.
  ///
  /// In uz, this message translates to:
  /// **'Imzo qo\'yish'**
  String get scannerEditorSignTitle;

  /// No description provided for @scannerEditorSignLead.
  ///
  /// In uz, this message translates to:
  /// **'Imzoingizni barmoq bilan chizing. U faqat shu telefonda qoladi.'**
  String get scannerEditorSignLead;

  /// No description provided for @scannerEditorSignHere.
  ///
  /// In uz, this message translates to:
  /// **'Shu yerga imzo qo\'ying'**
  String get scannerEditorSignHere;

  /// No description provided for @scannerEditorClear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get scannerEditorClear;

  /// No description provided for @scannerEditorPlace.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'yish'**
  String get scannerEditorPlace;

  /// No description provided for @scannerEditorWatermarkHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: NUSXA'**
  String get scannerEditorWatermarkHint;

  /// No description provided for @scannerEditorWatermarkTiled.
  ///
  /// In uz, this message translates to:
  /// **'Butun varaq bo\'ylab'**
  String get scannerEditorWatermarkTiled;

  /// No description provided for @scannerEditorOpacity.
  ///
  /// In uz, this message translates to:
  /// **'Shaffoflik'**
  String get scannerEditorOpacity;

  /// No description provided for @scannerEditorRemove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get scannerEditorRemove;

  /// No description provided for @scannerEditorStudioPages.
  ///
  /// In uz, this message translates to:
  /// **'Barcha sahifalar'**
  String get scannerEditorStudioPages;

  /// No description provided for @scannerEditorStudioOcr.
  ///
  /// In uz, this message translates to:
  /// **'Matnni olish'**
  String get scannerEditorStudioOcr;

  /// No description provided for @scannerEditorStudioPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Rasm tayyorlanmoqda'**
  String get scannerEditorStudioPreparing;

  /// No description provided for @scannerEditorCameraHint.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni ramkaga joylang'**
  String get scannerEditorCameraHint;

  /// No description provided for @scannerEditorCameraCropping.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat kesilmoqda'**
  String get scannerEditorCameraCropping;

  /// No description provided for @scannerEditorCameraFlash.
  ///
  /// In uz, this message translates to:
  /// **'Chiroq'**
  String get scannerEditorCameraFlash;

  /// No description provided for @scannerEditorCameraShoot.
  ///
  /// In uz, this message translates to:
  /// **'Rasmga olish'**
  String get scannerEditorCameraShoot;

  /// No description provided for @scannerEditorMarkDelete.
  ///
  /// In uz, this message translates to:
  /// **'Belgini o\'chirish'**
  String get scannerEditorMarkDelete;

  /// No description provided for @scannerEditorMarkResize.
  ///
  /// In uz, this message translates to:
  /// **'Kattalashtirish va burish'**
  String get scannerEditorMarkResize;

  /// No description provided for @scannerEditorMarkRotate.
  ///
  /// In uz, this message translates to:
  /// **'Burish'**
  String get scannerEditorMarkRotate;

  /// No description provided for @scannerEditorPageMenu.
  ///
  /// In uz, this message translates to:
  /// **'Sahifa amallari'**
  String get scannerEditorPageMenu;

  /// No description provided for @scannerEditorClearMarks.
  ///
  /// In uz, this message translates to:
  /// **'Belgilarni tozalash'**
  String get scannerEditorClearMarks;

  /// No description provided for @scannerEditorPageOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu sahifaga qo\'llanadi'**
  String get scannerEditorPageOnly;

  /// No description provided for @scannerEditorSharpness.
  ///
  /// In uz, this message translates to:
  /// **'Tiniqlik'**
  String get scannerEditorSharpness;

  /// No description provided for @scannerEditorEnhancing.
  ///
  /// In uz, this message translates to:
  /// **'Tiniqlashtirilmoqda'**
  String get scannerEditorEnhancing;

  /// No description provided for @scannerHubDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get scannerHubDocument;

  /// No description provided for @scannerHubDocumentLead.
  ///
  /// In uz, this message translates to:
  /// **'Chetlari o\'zi topiladi va to\'g\'rilanadi'**
  String get scannerHubDocumentLead;

  /// No description provided for @scannerHubIdCard.
  ///
  /// In uz, this message translates to:
  /// **'ID karta'**
  String get scannerHubIdCard;

  /// No description provided for @scannerHubIdCardLead.
  ///
  /// In uz, this message translates to:
  /// **'Old va orqa tomoni bitta varaqda, asl o\'lchamda'**
  String get scannerHubIdCardLead;

  /// No description provided for @scannerHubBook.
  ///
  /// In uz, this message translates to:
  /// **'Kitob'**
  String get scannerHubBook;

  /// No description provided for @scannerHubBookLead.
  ///
  /// In uz, this message translates to:
  /// **'Ochiq kitob ikki sahifaga bo\'linadi'**
  String get scannerHubBookLead;

  /// No description provided for @scannerHubText.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get scannerHubText;

  /// No description provided for @scannerHubTextLead.
  ///
  /// In uz, this message translates to:
  /// **'Sahifadagi yozuv matnga aylanadi'**
  String get scannerHubTextLead;

  /// No description provided for @scannerHubModesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nimani skanerlaymiz?'**
  String get scannerHubModesTitle;

  /// No description provided for @scannerHubModesHint.
  ///
  /// In uz, this message translates to:
  /// **'Bosib turing — skanerlash turini tanlang'**
  String get scannerHubModesHint;

  /// No description provided for @scannerHubSearch.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat nomini qidiring'**
  String get scannerHubSearch;

  /// No description provided for @scannerHubRecent.
  ///
  /// In uz, this message translates to:
  /// **'Oxirgilar'**
  String get scannerHubRecent;

  /// No description provided for @scannerHubNoResults.
  ///
  /// In uz, this message translates to:
  /// **'Bu nom bilan hujjat topilmadi'**
  String get scannerHubNoResults;

  /// No description provided for @scannerHubTips.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni yorug\' joyda, tekis yuzaga qo\'ying. Kamera chetlarni o\'zi topadi. Saqlagach PDF\'ni ulashish mumkin.'**
  String get scannerHubTips;

  /// No description provided for @screenPrivacyCapturedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ekran yozib olinmoqda'**
  String get screenPrivacyCapturedTitle;

  /// No description provided for @screenPrivacyCapturedText.
  ///
  /// In uz, this message translates to:
  /// **'Ekran yozib olinayotgan yoki boshqa ekranga uzatilayotgan paytda hujjat namunasi ko\'rsatilmaydi. To\'xtatsangiz, matn qaytadi.'**
  String get screenPrivacyCapturedText;

  /// No description provided for @screenPrivacyScreenshot.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat namunasi himoyalangan, skrinshotda ko\'rinmaydi.'**
  String get screenPrivacyScreenshot;

  /// No description provided for @screenPrivacyFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Himoyalangan ko\'rinish ochilmadi'**
  String get screenPrivacyFailedTitle;

  /// No description provided for @screenPrivacyFailedText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat namunasi faqat himoyalangan holda ko\'rsatiladi. Qayta urinib ko\'ring.'**
  String get screenPrivacyFailedText;

  /// No description provided for @securityTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xavfsizlik'**
  String get securityTitle;

  /// No description provided for @securityStatusBoth.
  ///
  /// In uz, this message translates to:
  /// **'2FA va ilova qulfi yoqilgan'**
  String get securityStatusBoth;

  /// No description provided for @securityStatusTfa.
  ///
  /// In uz, this message translates to:
  /// **'2FA yoqilgan'**
  String get securityStatusTfa;

  /// No description provided for @securityStatusLock.
  ///
  /// In uz, this message translates to:
  /// **'Ilova qulfi yoqilgan'**
  String get securityStatusLock;

  /// No description provided for @securityStatusOff.
  ///
  /// In uz, this message translates to:
  /// **'Himoya yoqilmagan'**
  String get securityStatusOff;

  /// No description provided for @securityLockGroup.
  ///
  /// In uz, this message translates to:
  /// **'Ilova qulfi'**
  String get securityLockGroup;

  /// No description provided for @securityLockLead.
  ///
  /// In uz, this message translates to:
  /// **'Telefoningiz boshqa birovning qo\'liga tushsa ham, ilovadagi ma\'lumotlaringiz yopiq qoladi.'**
  String get securityLockLead;

  /// No description provided for @securityPinSwitch.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kod bilan qulflash'**
  String get securityPinSwitch;

  /// No description provided for @securityPinSwitchHint.
  ///
  /// In uz, this message translates to:
  /// **'Ilovaga kirganda 4 xonali PIN-kod so\'raladi'**
  String get securityPinSwitchHint;

  /// No description provided for @securityBioRowFace.
  ///
  /// In uz, this message translates to:
  /// **'Face ID bilan kirish'**
  String get securityBioRowFace;

  /// No description provided for @securityBioRowTouch.
  ///
  /// In uz, this message translates to:
  /// **'Touch ID bilan kirish'**
  String get securityBioRowTouch;

  /// No description provided for @securityBioNameFace.
  ///
  /// In uz, this message translates to:
  /// **'Face ID'**
  String get securityBioNameFace;

  /// No description provided for @securityBioNameTouch.
  ///
  /// In uz, this message translates to:
  /// **'Touch ID'**
  String get securityBioNameTouch;

  /// No description provided for @securityBioNameFinger.
  ///
  /// In uz, this message translates to:
  /// **'Barmoq izi bilan kirish'**
  String get securityBioNameFinger;

  /// No description provided for @securityBioNameFaceUnlock.
  ///
  /// In uz, this message translates to:
  /// **'Yuz bilan kirish'**
  String get securityBioNameFaceUnlock;

  /// No description provided for @securityBioNameBoth.
  ///
  /// In uz, this message translates to:
  /// **'Barmoq izi yoki yuz bilan kirish'**
  String get securityBioNameBoth;

  /// No description provided for @securityBioNameOther.
  ///
  /// In uz, this message translates to:
  /// **'Biometrik kirish'**
  String get securityBioNameOther;

  /// No description provided for @securityBioHint.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodsiz, bir zumda'**
  String get securityBioHint;

  /// No description provided for @securityBioUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Telefon sozlamalarida yoqilmagan yoki ruxsat berilmagan'**
  String get securityBioUnavailable;

  /// No description provided for @securityBioWeak.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefondagi biometrik tasdiq yetarlicha ishonchli emas'**
  String get securityBioWeak;

  /// No description provided for @securityBioOpenSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get securityBioOpenSettings;

  /// No description provided for @securityAutoLock.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik qulflash'**
  String get securityAutoLock;

  /// No description provided for @securityAutoLockSheet.
  ///
  /// In uz, this message translates to:
  /// **'Ilovadan chiqqach qachon qulflansin?'**
  String get securityAutoLockSheet;

  /// No description provided for @securityAutoLockNow.
  ///
  /// In uz, this message translates to:
  /// **'Darhol'**
  String get securityAutoLockNow;

  /// No description provided for @securityAutoLockNowHint.
  ///
  /// In uz, this message translates to:
  /// **'Ilovadan chiqishingiz bilan'**
  String get securityAutoLockNowHint;

  /// No description provided for @securityAutoLockMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n, plural, other{{n} daqiqadan keyin}}'**
  String securityAutoLockMinutes(int n);

  /// No description provided for @securityChangePin.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni o\'zgartirish'**
  String get securityChangePin;

  /// No description provided for @securityStoredNote.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kod faqat shu telefonda, himoyalangan holda saqlanadi. Hisobdan chiqsangiz, qulf o\'chadi.'**
  String get securityStoredNote;

  /// No description provided for @securityLockOffDone.
  ///
  /// In uz, this message translates to:
  /// **'Ilova qulfi o\'chirildi'**
  String get securityLockOffDone;

  /// No description provided for @securityBioEnableFailed.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlanmadi. Qaytadan urinib ko\'ring'**
  String get securityBioEnableFailed;

  /// No description provided for @securitySaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamani saqlab bo\'lmadi. Qaytadan urinib ko\'ring'**
  String get securitySaveFailed;

  /// No description provided for @securityLoadFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qulf sozlamalarini o\'qib bo\'lmadi'**
  String get securityLoadFailed;

  /// No description provided for @securityPinCreateTitle.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kod o\'ylab toping'**
  String get securityPinCreateTitle;

  /// No description provided for @securityPinCreateText.
  ///
  /// In uz, this message translates to:
  /// **'Faqat o\'zingiz biladigan 4 ta raqam'**
  String get securityPinCreateText;

  /// No description provided for @securityPinRepeatTitle.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni takrorlang'**
  String get securityPinRepeatTitle;

  /// No description provided for @securityPinRepeatText.
  ///
  /// In uz, this message translates to:
  /// **'Adashmaslik uchun yana bir marta kiriting'**
  String get securityPinRepeatText;

  /// No description provided for @securityPinMismatch.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodlar mos kelmadi. Qaytadan o\'ylab toping'**
  String get securityPinMismatch;

  /// No description provided for @securityPinWeak.
  ///
  /// In uz, this message translates to:
  /// **'Bu PIN-kodni topish oson. Boshqasini tanlang'**
  String get securityPinWeak;

  /// No description provided for @securityPinCurrentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Joriy PIN-kodni kiriting'**
  String get securityPinCurrentTitle;

  /// No description provided for @securityPinNewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi PIN-kod o\'ylab toping'**
  String get securityPinNewTitle;

  /// No description provided for @securityPinOffTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qulfni o\'chirish uchun PIN-kodni kiriting'**
  String get securityPinOffTitle;

  /// No description provided for @securityPinVerifyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish uchun PIN-kodni kiriting'**
  String get securityPinVerifyTitle;

  /// No description provided for @securityPinDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ilova qulfi yoqildi'**
  String get securityPinDoneTitle;

  /// No description provided for @securityPinDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Endi ilovaga kirganda PIN-kod so\'raladi.'**
  String get securityPinDoneText;

  /// No description provided for @securityBioOfferText.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi safar kod kiritmasdan, bir zumda kirishingiz mumkin.'**
  String get securityBioOfferText;

  /// No description provided for @securityBioEnableFace.
  ///
  /// In uz, this message translates to:
  /// **'Face ID\'ni yoqish'**
  String get securityBioEnableFace;

  /// No description provided for @securityBioEnableTouch.
  ///
  /// In uz, this message translates to:
  /// **'Touch ID\'ni yoqish'**
  String get securityBioEnableTouch;

  /// No description provided for @securityBioEnableOther.
  ///
  /// In uz, this message translates to:
  /// **'Biometrik kirishni yoqish'**
  String get securityBioEnableOther;

  /// No description provided for @securityLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get securityLater;

  /// No description provided for @securityPinChangedTitle.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kod o\'zgartirildi'**
  String get securityPinChangedTitle;

  /// No description provided for @securityPinChangedText.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi safar yangi PIN-kodni kiriting.'**
  String get securityPinChangedText;

  /// No description provided for @securityLockTitle.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni kiriting'**
  String get securityLockTitle;

  /// No description provided for @securityLockA11y.
  ///
  /// In uz, this message translates to:
  /// **'Ilova qulflangan'**
  String get securityLockA11y;

  /// No description provided for @securityLockDigitsA11y.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kod: {count} / {total}'**
  String securityLockDigitsA11y(int count, int total);

  /// No description provided for @securityLockVerifying.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilmoqda'**
  String get securityLockVerifying;

  /// No description provided for @securityLockWrong.
  ///
  /// In uz, this message translates to:
  /// **'Noto\'g\'ri PIN-kod'**
  String get securityLockWrong;

  /// No description provided for @securityLockWarnSignOut.
  ///
  /// In uz, this message translates to:
  /// **'{n, plural, =1{Oxirgi urinish: xato bo\'lsa, hisobdan chiqasiz} other{Yana {n} marta xato kiritilsa, hisobdan chiqasiz}}'**
  String securityLockWarnSignOut(int n);

  /// No description provided for @securityLockCooldown.
  ///
  /// In uz, this message translates to:
  /// **'Urinishlar juda ko\'p. Biroz kuting'**
  String get securityLockCooldown;

  /// No description provided for @securityLockCooldownA11y.
  ///
  /// In uz, this message translates to:
  /// **'{time} dan keyin qayta urining'**
  String securityLockCooldownA11y(String time);

  /// No description provided for @securityVerifyFailed.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirib bo\'lmadi. Qaytadan kiriting'**
  String get securityVerifyFailed;

  /// No description provided for @securityLockForgot.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni unutdingizmi?'**
  String get securityLockForgot;

  /// No description provided for @securityForgotTitle.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni tiklash'**
  String get securityForgotTitle;

  /// No description provided for @securityForgotText.
  ///
  /// In uz, this message translates to:
  /// **'Hisobdan chiqib, telefon raqamingiz va parolingiz bilan qayta kirasiz. Ilova qulfi o\'chadi. Uni «Xavfsizlik» bo\'limida qayta yoqishingiz mumkin.'**
  String get securityForgotText;

  /// No description provided for @securityForgotConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Chiqish va qayta kirish'**
  String get securityForgotConfirm;

  /// No description provided for @securitySignedOutTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobdan chiqildi'**
  String get securitySignedOutTitle;

  /// No description provided for @securitySignedOutText.
  ///
  /// In uz, this message translates to:
  /// **'{n, plural, other{PIN-kod {n} marta noto\'g\'ri kiritildi}}. Ma\'lumotlaringiz himoyasi uchun hisobdan chiqildi. Telefon raqamingiz va parolingiz bilan qayta kiring.'**
  String securitySignedOutText(int n);

  /// No description provided for @securityGotIt.
  ///
  /// In uz, this message translates to:
  /// **'Tushunarli'**
  String get securityGotIt;

  /// No description provided for @securityReadErrorTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qulfni tekshirib bo\'lmadi'**
  String get securityReadErrorTitle;

  /// No description provided for @securityReadErrorText.
  ///
  /// In uz, this message translates to:
  /// **'Xavfsizlik uchun hisobdan chiqib, qayta kiring.'**
  String get securityReadErrorText;

  /// No description provided for @securityBioFailed.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlanmadi. PIN-kodni kiriting'**
  String get securityBioFailed;

  /// No description provided for @securityBioLocked.
  ///
  /// In uz, this message translates to:
  /// **'{method} vaqtincha bloklangan. PIN-kodni kiriting'**
  String securityBioLocked(String method);

  /// No description provided for @securityBioGone.
  ///
  /// In uz, this message translates to:
  /// **'{method} mavjud emas. PIN-kodni kiriting'**
  String securityBioGone(String method);

  /// No description provided for @securityBioChanged.
  ///
  /// In uz, this message translates to:
  /// **'Telefondagi biometrik ma\'lumotlar o\'zgargan. Xavfsizlik uchun {method} o\'chirildi. PIN-kodni kiriting.'**
  String securityBioChanged(String method);

  /// No description provided for @securityBioReasonUnlock.
  ///
  /// In uz, this message translates to:
  /// **'Ilovaga kirish uchun tasdiqlang'**
  String get securityBioReasonUnlock;

  /// No description provided for @securityBioReasonEnable.
  ///
  /// In uz, this message translates to:
  /// **'Biometrik kirishni yoqish uchun tasdiqlang'**
  String get securityBioReasonEnable;

  /// No description provided for @securityBioUsePin.
  ///
  /// In uz, this message translates to:
  /// **'PIN-kodni kiritish'**
  String get securityBioUsePin;

  /// No description provided for @securityLockIncomingCall.
  ///
  /// In uz, this message translates to:
  /// **'Kiruvchi qo\'ng\'iroq. Javob berish uchun qulfni oching'**
  String get securityLockIncomingCall;

  /// No description provided for @sellerCabinetRoleAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get sellerCabinetRoleAdvocate;

  /// No description provided for @sellerCabinetRoleLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Yurist'**
  String get sellerCabinetRoleLawyer;

  /// No description provided for @sellerCabinetPendingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Akkaunt admin tasdig\'ini kutmoqda'**
  String get sellerCabinetPendingTitle;

  /// No description provided for @sellerCabinetLimitedReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab: {reason}'**
  String sellerCabinetLimitedReason(String reason);

  /// No description provided for @sellerCabinetStatusTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisob holati'**
  String get sellerCabinetStatusTitle;

  /// No description provided for @sellerCabinetStatusApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get sellerCabinetStatusApproved;

  /// No description provided for @sellerCabinetStatusUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Holati noma\'lum'**
  String get sellerCabinetStatusUnknown;

  /// No description provided for @sellerCabinetRegion.
  ///
  /// In uz, this message translates to:
  /// **'Hudud'**
  String get sellerCabinetRegion;

  /// No description provided for @sellerCabinetOnboardingDoneLead.
  ///
  /// In uz, this message translates to:
  /// **'Barcha qadamlar to\'ldirildi. Profilingiz tekshiruvda.'**
  String get sellerCabinetOnboardingDoneLead;

  /// No description provided for @sellerCabinetOnboardingEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bajariladigan qadamlar hozircha yo\'q.'**
  String get sellerCabinetOnboardingEmpty;

  /// No description provided for @sellerCabinetStepProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get sellerCabinetStepProfile;

  /// No description provided for @sellerCabinetStepDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get sellerCabinetStepDocuments;

  /// No description provided for @sellerCabinetStepServices.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get sellerCabinetStepServices;

  /// No description provided for @sellerCabinetStepN.
  ///
  /// In uz, this message translates to:
  /// **'{n}-qadam'**
  String sellerCabinetStepN(int n);

  /// No description provided for @sellerCabinetStepDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get sellerCabinetStepDone;

  /// No description provided for @sellerCabinetStepRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy'**
  String get sellerCabinetStepRequired;

  /// No description provided for @sellerCabinetStepOptional.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get sellerCabinetStepOptional;

  /// No description provided for @sellerCabinetStepFill.
  ///
  /// In uz, this message translates to:
  /// **'To\'ldirish'**
  String get sellerCabinetStepFill;

  /// No description provided for @sellerCabinetDocUpload.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yuklash'**
  String get sellerCabinetDocUpload;

  /// No description provided for @sellerCabinetDocUploading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda…'**
  String get sellerCabinetDocUploading;

  /// No description provided for @sellerCabinetDocUploaded.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yuklandi.'**
  String get sellerCabinetDocUploaded;

  /// No description provided for @sellerCabinetDocTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl 15 MB dan katta.'**
  String get sellerCabinetDocTooBig;

  /// No description provided for @sellerCabinetDocType.
  ///
  /// In uz, this message translates to:
  /// **'Faqat PDF, JPG yoki PNG, 15 MB gacha.'**
  String get sellerCabinetDocType;

  /// No description provided for @sellerCabinetSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvga yuborish'**
  String get sellerCabinetSubmit;

  /// No description provided for @sellerCabinetSubmitted.
  ///
  /// In uz, this message translates to:
  /// **'Ariza moderatorga yuborildi. 24 soat ichida ko\'rib chiqiladi.'**
  String get sellerCabinetSubmitted;

  /// No description provided for @sellerCabinetSubmitProcess.
  ///
  /// In uz, this message translates to:
  /// **'Arizangizni moderatorga yuboryapmiz.'**
  String get sellerCabinetSubmitProcess;

  /// No description provided for @sellerCabinetSubmitDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ariza yuborildi'**
  String get sellerCabinetSubmitDoneTitle;

  /// No description provided for @sellerCabinetSubmitDoneText.
  ///
  /// In uz, this message translates to:
  /// **'24 soat ichida ko\'rib chiqiladi. Tasdiqlangach, buyurtmalar ochiladi.'**
  String get sellerCabinetSubmitDoneText;

  /// No description provided for @sellerCabinetReviewDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Operator tekshiradi. Natijasini shu sahifada ko\'rasiz.'**
  String get sellerCabinetReviewDoneText;

  /// No description provided for @sellerCabinetLicDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma yuborildi'**
  String get sellerCabinetLicDoneTitle;

  /// No description provided for @sellerCabinetAchDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yutuq yuborildi'**
  String get sellerCabinetAchDoneTitle;

  /// No description provided for @sellerCabinetSubmitIncomplete.
  ///
  /// In uz, this message translates to:
  /// **'Avval barcha majburiy qadamlarni yakunlang.'**
  String get sellerCabinetSubmitIncomplete;

  /// No description provided for @sellerCabinetIdentityWebOnly.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsni tasdiqlash (OneID/MyID) hozircha faqat veb-saytda bajariladi.'**
  String get sellerCabinetIdentityWebOnly;

  /// No description provided for @sellerCabinetMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daq'**
  String sellerCabinetMinutes(int n);

  /// No description provided for @sellerCabinetNewOrders.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtmalar'**
  String get sellerCabinetNewOrders;

  /// No description provided for @sellerCabinetNewOrdersEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha javob kutayotgan buyurtma yo\'q'**
  String get sellerCabinetNewOrdersEmpty;

  /// No description provided for @sellerCabinetNewOrdersEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma kelishi bilan shu yerda ko\'rinadi. Javob berish vaqti uning kartasida yoziladi.'**
  String get sellerCabinetNewOrdersEmptyText;

  /// No description provided for @sellerCabinetProfessionalTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kasbiy ma\'lumotlar'**
  String get sellerCabinetProfessionalTitle;

  /// No description provided for @sellerCabinetVerifyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash'**
  String get sellerCabinetVerifyTitle;

  /// No description provided for @sellerCabinetVerifyLead.
  ///
  /// In uz, this message translates to:
  /// **'Profilingiz uchun tasdiqlangan belgi so\'rang.'**
  String get sellerCabinetVerifyLead;

  /// No description provided for @sellerCabinetVerifyCta.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash so\'rash'**
  String get sellerCabinetVerifyCta;

  /// No description provided for @sellerCabinetVerifyRequested.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash so\'raldi. Profilingizni ko\'rib chiqamiz.'**
  String get sellerCabinetVerifyRequested;

  /// No description provided for @sellerCabinetLanguages.
  ///
  /// In uz, this message translates to:
  /// **'Tillar'**
  String get sellerCabinetLanguages;

  /// No description provided for @sellerCabinetLawyerYears.
  ///
  /// In uz, this message translates to:
  /// **'Yurist sifatida tajriba (yil)'**
  String get sellerCabinetLawyerYears;

  /// No description provided for @sellerCabinetStatsError.
  ///
  /// In uz, this message translates to:
  /// **'Jami ishlar soni to\'liq va qisman yutuqlar yig\'indisidan kam bo\'lmasligi kerak.'**
  String get sellerCabinetStatsError;

  /// No description provided for @sellerCabinetAreasTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kasbiy yo\'nalishlar'**
  String get sellerCabinetAreasTitle;

  /// No description provided for @sellerCabinetRegionHint.
  ///
  /// In uz, this message translates to:
  /// **'Viloyatni tanlang'**
  String get sellerCabinetRegionHint;

  /// No description provided for @sellerCabinetDistrict.
  ///
  /// In uz, this message translates to:
  /// **'Tuman / shahar'**
  String get sellerCabinetDistrict;

  /// No description provided for @sellerCabinetDistrictHint.
  ///
  /// In uz, this message translates to:
  /// **'masalan, Yunusobod'**
  String get sellerCabinetDistrictHint;

  /// No description provided for @sellerCabinetStructure.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik tuzilmasi'**
  String get sellerCabinetStructure;

  /// No description provided for @sellerCabinetStructureHint.
  ///
  /// In uz, this message translates to:
  /// **'Tuzilmani tanlang'**
  String get sellerCabinetStructureHint;

  /// No description provided for @sellerCabinetStructureByuro.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik byurosi'**
  String get sellerCabinetStructureByuro;

  /// No description provided for @sellerCabinetStructureFirma.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik firmasi'**
  String get sellerCabinetStructureFirma;

  /// No description provided for @sellerCabinetStructureHayat.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlar hay\'ati'**
  String get sellerCabinetStructureHayat;

  /// No description provided for @sellerCabinetOrgName.
  ///
  /// In uz, this message translates to:
  /// **'Tuzilma nomi'**
  String get sellerCabinetOrgName;

  /// No description provided for @sellerCabinetOrgNameHint.
  ///
  /// In uz, this message translates to:
  /// **'Byuro / firma nomi yoki manzil'**
  String get sellerCabinetOrgNameHint;

  /// No description provided for @sellerCabinetPreAdvocateYears.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlikdan oldingi tajriba (yil)'**
  String get sellerCabinetPreAdvocateYears;

  /// No description provided for @sellerCabinetPracticeStartedAt.
  ///
  /// In uz, this message translates to:
  /// **'Advokat maqomi sanasi'**
  String get sellerCabinetPracticeStartedAt;

  /// No description provided for @sellerCabinetEducationHint.
  ///
  /// In uz, this message translates to:
  /// **'Universitet, daraja'**
  String get sellerCabinetEducationHint;

  /// No description provided for @sellerCabinetBioHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Toshkent shahar advokatlar hay\'ati a\'zosi, 9 yillik tajriba. Fuqarolik va oilaviy nizolar, meros va mulk ishlariga ixtisoslashganman; 200 dan ortiq ishda sudda vakillik qilganman.'**
  String get sellerCabinetBioHint;

  /// No description provided for @sellerCabinetFixErrors.
  ///
  /// In uz, this message translates to:
  /// **'Belgilangan maydonlarni tuzating.'**
  String get sellerCabinetFixErrors;

  /// No description provided for @sellerCabinetSaved.
  ///
  /// In uz, this message translates to:
  /// **'Profil saqlandi.'**
  String get sellerCabinetSaved;

  /// No description provided for @sellerCabinetRegionTashkent.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent shahri'**
  String get sellerCabinetRegionTashkent;

  /// No description provided for @sellerCabinetRegionSamarkand.
  ///
  /// In uz, this message translates to:
  /// **'Samarqand'**
  String get sellerCabinetRegionSamarkand;

  /// No description provided for @sellerCabinetRegionFergana.
  ///
  /// In uz, this message translates to:
  /// **'Farg\'ona'**
  String get sellerCabinetRegionFergana;

  /// No description provided for @sellerCabinetRegionBukhara.
  ///
  /// In uz, this message translates to:
  /// **'Buxoro'**
  String get sellerCabinetRegionBukhara;

  /// No description provided for @sellerCabinetRegionNamangan.
  ///
  /// In uz, this message translates to:
  /// **'Namangan'**
  String get sellerCabinetRegionNamangan;

  /// No description provided for @sellerCabinetRegionAndijan.
  ///
  /// In uz, this message translates to:
  /// **'Andijon'**
  String get sellerCabinetRegionAndijan;

  /// No description provided for @sellerCabinetRegionKashkadarya.
  ///
  /// In uz, this message translates to:
  /// **'Qashqadaryo'**
  String get sellerCabinetRegionKashkadarya;

  /// No description provided for @sellerCabinetRegionKhorezm.
  ///
  /// In uz, this message translates to:
  /// **'Xorazm'**
  String get sellerCabinetRegionKhorezm;

  /// No description provided for @sellerCabinetRegionJizzakh.
  ///
  /// In uz, this message translates to:
  /// **'Jizzax'**
  String get sellerCabinetRegionJizzakh;

  /// No description provided for @sellerCabinetRegionNavoi.
  ///
  /// In uz, this message translates to:
  /// **'Navoiy'**
  String get sellerCabinetRegionNavoi;

  /// No description provided for @sellerCabinetRegionKarakalpakstan.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpog\'iston Respublikasi'**
  String get sellerCabinetRegionKarakalpakstan;

  /// No description provided for @sellerCabinetRegionSyrdarya.
  ///
  /// In uz, this message translates to:
  /// **'Sirdaryo'**
  String get sellerCabinetRegionSyrdarya;

  /// No description provided for @sellerCabinetRegionSurkhandarya.
  ///
  /// In uz, this message translates to:
  /// **'Surxondaryo'**
  String get sellerCabinetRegionSurkhandarya;

  /// No description provided for @sellerCabinetRegionTashkentRegion.
  ///
  /// In uz, this message translates to:
  /// **'Toshkent viloyati'**
  String get sellerCabinetRegionTashkentRegion;

  /// No description provided for @sellerCabinetLangUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get sellerCabinetLangUz;

  /// No description provided for @sellerCabinetLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get sellerCabinetLangRu;

  /// No description provided for @sellerCabinetLangEn.
  ///
  /// In uz, this message translates to:
  /// **'Inglizcha'**
  String get sellerCabinetLangEn;

  /// No description provided for @sellerCabinetLangKaa.
  ///
  /// In uz, this message translates to:
  /// **'Qoraqalpoqcha'**
  String get sellerCabinetLangKaa;

  /// No description provided for @sellerCabinetLangTr.
  ///
  /// In uz, this message translates to:
  /// **'Turkcha'**
  String get sellerCabinetLangTr;

  /// No description provided for @sellerCabinetLangAr.
  ///
  /// In uz, this message translates to:
  /// **'Arabcha'**
  String get sellerCabinetLangAr;

  /// No description provided for @sellerCabinetAreasSearch.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalishlarni qidirish'**
  String get sellerCabinetAreasSearch;

  /// No description provided for @sellerCabinetAreasSelected.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta tanlandi'**
  String sellerCabinetAreasSelected(int n);

  /// No description provided for @sellerCabinetAreasAdvocateOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat advokatlar'**
  String get sellerCabinetAreasAdvocateOnly;

  /// No description provided for @sellerCabinetServicesAdd.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat qo\'shish'**
  String get sellerCabinetServicesAdd;

  /// No description provided for @sellerCabinetServiceActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get sellerCabinetServiceActive;

  /// No description provided for @sellerCabinetServicePaused.
  ///
  /// In uz, this message translates to:
  /// **'Pauzada'**
  String get sellerCabinetServicePaused;

  /// No description provided for @sellerCabinetServiceInactive.
  ///
  /// In uz, this message translates to:
  /// **'Nofaol'**
  String get sellerCabinetServiceInactive;

  /// No description provided for @sellerCabinetServiceStatusLabel.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat holati'**
  String get sellerCabinetServiceStatusLabel;

  /// No description provided for @sellerCabinetStatusSavedActive.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat faollashtirildi'**
  String get sellerCabinetStatusSavedActive;

  /// No description provided for @sellerCabinetStatusSavedPaused.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat pauzaga qo\'yildi'**
  String get sellerCabinetStatusSavedPaused;

  /// No description provided for @sellerCabinetStatusSavedInactive.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat nofaol qilindi'**
  String get sellerCabinetStatusSavedInactive;

  /// No description provided for @sellerCabinetServiceRemoved.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat olib tashlandi'**
  String get sellerCabinetServiceRemoved;

  /// No description provided for @sellerCabinetRemoveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatni o\'chirish'**
  String get sellerCabinetRemoveTitle;

  /// No description provided for @sellerCabinetRemoveText.
  ///
  /// In uz, this message translates to:
  /// **'«{title}» ro\'yxatdan olib tashlanadi. Katalogdagi xizmat o\'chmaydi, uni istalgan vaqtda qayta qo\'shish mumkin.'**
  String sellerCabinetRemoveText(String title);

  /// No description provided for @sellerCabinetErrAdvocateOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu xizmatni faqat advokatlar qo\'sha oladi.'**
  String get sellerCabinetErrAdvocateOnly;

  /// No description provided for @sellerCabinetErrPendingAccount.
  ///
  /// In uz, this message translates to:
  /// **'Profil admin tasdig\'idan o\'tgach xizmatlarni boshqarish ochiladi.'**
  String get sellerCabinetErrPendingAccount;

  /// No description provided for @sellerCabinetErrNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat yoki mutaxassis topilmadi. Ro\'yxat yangilandi.'**
  String get sellerCabinetErrNotFound;

  /// No description provided for @sellerCabinetServicesPendingAction.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get sellerCabinetServicesPendingAction;

  /// No description provided for @sellerCabinetWorkDays.
  ///
  /// In uz, this message translates to:
  /// **'Ish kunlari va vaqti'**
  String get sellerCabinetWorkDays;

  /// No description provided for @sellerCabinetDayMon.
  ///
  /// In uz, this message translates to:
  /// **'Dushanba'**
  String get sellerCabinetDayMon;

  /// No description provided for @sellerCabinetDayTue.
  ///
  /// In uz, this message translates to:
  /// **'Seshanba'**
  String get sellerCabinetDayTue;

  /// No description provided for @sellerCabinetDayWed.
  ///
  /// In uz, this message translates to:
  /// **'Chorshanba'**
  String get sellerCabinetDayWed;

  /// No description provided for @sellerCabinetDayThu.
  ///
  /// In uz, this message translates to:
  /// **'Payshanba'**
  String get sellerCabinetDayThu;

  /// No description provided for @sellerCabinetDayFri.
  ///
  /// In uz, this message translates to:
  /// **'Juma'**
  String get sellerCabinetDayFri;

  /// No description provided for @sellerCabinetDaySat.
  ///
  /// In uz, this message translates to:
  /// **'Shanba'**
  String get sellerCabinetDaySat;

  /// No description provided for @sellerCabinetDaySun.
  ///
  /// In uz, this message translates to:
  /// **'Yakshanba'**
  String get sellerCabinetDaySun;

  /// No description provided for @sellerCabinetDayOff.
  ///
  /// In uz, this message translates to:
  /// **'Dam olish'**
  String get sellerCabinetDayOff;

  /// No description provided for @sellerCabinetDeadlinesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddatlari'**
  String get sellerCabinetDeadlinesTitle;

  /// No description provided for @sellerCabinetDeadlineRange.
  ///
  /// In uz, this message translates to:
  /// **'1 dan 1440 gacha daqiqa kiriting.'**
  String get sellerCabinetDeadlineRange;

  /// No description provided for @sellerCabinetAvailabilitySaved.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqti saqlandi.'**
  String get sellerCabinetAvailabilitySaved;

  /// No description provided for @sellerCabinetPracticeLead.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik stajingiz guvohnomadagi maqom sanasidan, to\'xtatilgan davrlarsiz hisoblanadi. Hisobni faqat Tezkor Himoya tizimi yuritadi.'**
  String get sellerCabinetPracticeLead;

  /// No description provided for @sellerCabinetPracticeNotSubmitted.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma yuborilmagan'**
  String get sellerCabinetPracticeNotSubmitted;

  /// No description provided for @sellerCabinetPracticePending.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tekshiruvida'**
  String get sellerCabinetPracticePending;

  /// No description provided for @sellerCabinetPracticeApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get sellerCabinetPracticeApproved;

  /// No description provided for @sellerCabinetPracticeRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get sellerCabinetPracticeRejected;

  /// No description provided for @sellerCabinetPracticeChanges.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ishlash kerak'**
  String get sellerCabinetPracticeChanges;

  /// No description provided for @sellerCabinetVerifiedAt.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan sana'**
  String get sellerCabinetVerifiedAt;

  /// No description provided for @sellerCabinetLicCertificateNumber.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma raqami'**
  String get sellerCabinetLicCertificateNumber;

  /// No description provided for @sellerCabinetLicIssuingAuthority.
  ///
  /// In uz, this message translates to:
  /// **'Bergan organ'**
  String get sellerCabinetLicIssuingAuthority;

  /// No description provided for @sellerCabinetLicHolderName.
  ///
  /// In uz, this message translates to:
  /// **'Egasining F.I.Sh.'**
  String get sellerCabinetLicHolderName;

  /// No description provided for @sellerCabinetLicLicenseNumber.
  ///
  /// In uz, this message translates to:
  /// **'Litsenziya raqami'**
  String get sellerCabinetLicLicenseNumber;

  /// No description provided for @sellerCabinetPracticeReupload.
  ///
  /// In uz, this message translates to:
  /// **'Yangi guvohnoma yuborish'**
  String get sellerCabinetPracticeReupload;

  /// No description provided for @sellerCabinetPracticeUpload.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnomani yuklash'**
  String get sellerCabinetPracticeUpload;

  /// No description provided for @sellerCabinetPracticeResubmit.
  ///
  /// In uz, this message translates to:
  /// **'Qayta yuborish'**
  String get sellerCabinetPracticeResubmit;

  /// No description provided for @sellerCabinetPracticeOnlyBackend.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba va sanalarni profil sozlamalarida o\'zgartirib bo\'lmaydi. Ular faqat tasdiqlangan guvohnoma asosida o\'zgaradi.'**
  String get sellerCabinetPracticeOnlyBackend;

  /// No description provided for @sellerCabinetSuspensions.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatilish davrlari'**
  String get sellerCabinetSuspensions;

  /// No description provided for @sellerCabinetSuspOpen.
  ///
  /// In uz, this message translates to:
  /// **'hozirgacha'**
  String get sellerCabinetSuspOpen;

  /// No description provided for @sellerCabinetDaysN.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun'**
  String sellerCabinetDaysN(int n);

  /// No description provided for @sellerCabinetLegalBasis.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy asos'**
  String get sellerCabinetLegalBasis;

  /// No description provided for @sellerCabinetSuspExcluded.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatilgan davrlar stajga kirmaydi.'**
  String get sellerCabinetSuspExcluded;

  /// No description provided for @sellerCabinetAdvocateOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'lim faqat advokat hisobi uchun.'**
  String get sellerCabinetAdvocateOnly;

  /// No description provided for @sellerCabinetLicFlowTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat guvohnomasi'**
  String get sellerCabinetLicFlowTitle;

  /// No description provided for @sellerCabinetLicFlowNote.
  ///
  /// In uz, this message translates to:
  /// **'Dastur hujjatni o\'qib, qiymatlarni taklif qiladi. Ularni tekshirib, kerak bo\'lsa tuzating.'**
  String get sellerCabinetLicFlowNote;

  /// No description provided for @sellerCabinetLicSecFile.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma fayli'**
  String get sellerCabinetLicSecFile;

  /// No description provided for @sellerCabinetLicSecFileHint.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnomaning aniq skani yoki surati.'**
  String get sellerCabinetLicSecFileHint;

  /// No description provided for @sellerCabinetLicSecData.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma ma\'lumotlari'**
  String get sellerCabinetLicSecData;

  /// No description provided for @sellerCabinetLicSecDataWait.
  ///
  /// In uz, this message translates to:
  /// **'Dastur o\'qishini kuting…'**
  String get sellerCabinetLicSecDataWait;

  /// No description provided for @sellerCabinetLicSecDataHint.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnomadagidek kiriting.'**
  String get sellerCabinetLicSecDataHint;

  /// No description provided for @sellerCabinetPickFile.
  ///
  /// In uz, this message translates to:
  /// **'Faylni tanlang'**
  String get sellerCabinetPickFile;

  /// No description provided for @sellerCabinetReplaceFile.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa fayl tanlash'**
  String get sellerCabinetReplaceFile;

  /// No description provided for @sellerCabinetUploadingPct.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda… {n}%'**
  String sellerCabinetUploadingPct(int n);

  /// No description provided for @sellerCabinetEvProcessing.
  ///
  /// In uz, this message translates to:
  /// **'Dastur o\'qimoqda…'**
  String get sellerCabinetEvProcessing;

  /// No description provided for @sellerCabinetEvAnalyzed.
  ///
  /// In uz, this message translates to:
  /// **'O\'qildi. Qiymatlarni tekshiring'**
  String get sellerCabinetEvAnalyzed;

  /// No description provided for @sellerCabinetEvManual.
  ///
  /// In uz, this message translates to:
  /// **'Dastur o\'qiy olmadi. Qiymatlarni o\'zingiz kiriting'**
  String get sellerCabinetEvManual;

  /// No description provided for @sellerCabinetEvUploaded.
  ///
  /// In uz, this message translates to:
  /// **'Yuklandi'**
  String get sellerCabinetEvUploaded;

  /// No description provided for @sellerCabinetAiSuggestion.
  ///
  /// In uz, this message translates to:
  /// **'AI taklifi, tekshirib ko\'ring'**
  String get sellerCabinetAiSuggestion;

  /// No description provided for @sellerCabinetOptional.
  ///
  /// In uz, this message translates to:
  /// **'ixtiyoriy'**
  String get sellerCabinetOptional;

  /// No description provided for @sellerCabinetLicIssueEvidence.
  ///
  /// In uz, this message translates to:
  /// **'Avval guvohnoma faylini yuklang.'**
  String get sellerCabinetLicIssueEvidence;

  /// No description provided for @sellerCabinetLicIssueProcessing.
  ///
  /// In uz, this message translates to:
  /// **'Dastur guvohnomani o\'qishini kuting.'**
  String get sellerCabinetLicIssueProcessing;

  /// No description provided for @sellerCabinetLicIssueHolder.
  ///
  /// In uz, this message translates to:
  /// **'Egasining F.I.Sh.ni kiriting.'**
  String get sellerCabinetLicIssueHolder;

  /// No description provided for @sellerCabinetLicIssueCertificate.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma raqamini kiriting.'**
  String get sellerCabinetLicIssueCertificate;

  /// No description provided for @sellerCabinetLicIssueAuthority.
  ///
  /// In uz, this message translates to:
  /// **'Bergan organni kiriting.'**
  String get sellerCabinetLicIssueAuthority;

  /// No description provided for @sellerCabinetLicIssueDate.
  ///
  /// In uz, this message translates to:
  /// **'Maqom sanasini tanlang (kelajakda bo\'lmasin).'**
  String get sellerCabinetLicIssueDate;

  /// No description provided for @sellerCabinetLicErrFutureDate.
  ///
  /// In uz, this message translates to:
  /// **'Maqom sanasi kelajakda bo\'lishi mumkin emas.'**
  String get sellerCabinetLicErrFutureDate;

  /// No description provided for @sellerCabinetLicErrEvidenceInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma fayli yaroqsiz. Boshqasini yuklang.'**
  String get sellerCabinetLicErrEvidenceInvalid;

  /// No description provided for @sellerCabinetLicErrAiPending.
  ///
  /// In uz, this message translates to:
  /// **'Dastur hali o\'qiyapti. Biroz kuting.'**
  String get sellerCabinetLicErrAiPending;

  /// No description provided for @sellerCabinetLicErrVerificationPending.
  ///
  /// In uz, this message translates to:
  /// **'Bitta guvohnomangiz tekshiruvda. Natijasini kuting.'**
  String get sellerCabinetLicErrVerificationPending;

  /// No description provided for @sellerCabinetLicSent.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma tekshiruvga yuborildi.'**
  String get sellerCabinetLicSent;

  /// No description provided for @sellerCabinetSendToReview.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvga yuborish'**
  String get sellerCabinetSendToReview;

  /// No description provided for @sellerCabinetFileTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl juda katta.'**
  String get sellerCabinetFileTooBig;

  /// No description provided for @sellerCabinetFileTooBigMb.
  ///
  /// In uz, this message translates to:
  /// **'Fayl juda katta. U {mb} MB gacha bo\'lishi kerak.'**
  String sellerCabinetFileTooBigMb(String mb);

  /// No description provided for @sellerCabinetFileTypeBad.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi fayl qabul qilinmaydi.'**
  String get sellerCabinetFileTypeBad;

  /// No description provided for @sellerCabinetAchLead.
  ///
  /// In uz, this message translates to:
  /// **'Ish bosqichida erishgan ijobiy natijangizni asos hujjat bilan qo\'shing.'**
  String get sellerCabinetAchLead;

  /// No description provided for @sellerCabinetAchAdd.
  ///
  /// In uz, this message translates to:
  /// **'Yutuq qo\'shish'**
  String get sellerCabinetAchAdd;

  /// No description provided for @sellerCabinetAchAddTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi yutuq'**
  String get sellerCabinetAchAddTitle;

  /// No description provided for @sellerCabinetAchEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yutuqning yangi versiyasi'**
  String get sellerCabinetAchEditTitle;

  /// No description provided for @sellerCabinetAchSent.
  ///
  /// In uz, this message translates to:
  /// **'Yutuq tekshiruvga yuborildi.'**
  String get sellerCabinetAchSent;

  /// No description provided for @sellerCabinetAchAdvocateOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'lim faqat advokat hisobi uchun. Advokat sifatida kirsangiz, yutuqlaringizni shu yerda qo\'shasiz.'**
  String get sellerCabinetAchAdvocateOnly;

  /// No description provided for @sellerCabinetAchEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali yutuq qo\'shilmagan'**
  String get sellerCabinetAchEmptyTitle;

  /// No description provided for @sellerCabinetAchEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Tergovgacha tekshiruv, surishtiruv, dastlabki tergov yoki sud bosqichida erishgan natijangizni qo\'shing. Tasdiqlangach u profilingizda chiqadi.'**
  String get sellerCabinetAchEmptyText;

  /// No description provided for @sellerCabinetAchEmptyFiltered.
  ///
  /// In uz, this message translates to:
  /// **'Bu holatda yutuq yo\'q'**
  String get sellerCabinetAchEmptyFiltered;

  /// No description provided for @sellerCabinetSumApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get sellerCabinetSumApproved;

  /// No description provided for @sellerCabinetSumPending.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvda'**
  String get sellerCabinetSumPending;

  /// No description provided for @sellerCabinetSumTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami'**
  String get sellerCabinetSumTotal;

  /// No description provided for @sellerCabinetAchStatusAi.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar dasturiy tekshirilmoqda'**
  String get sellerCabinetAchStatusAi;

  /// No description provided for @sellerCabinetAchStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tekshiruvida'**
  String get sellerCabinetAchStatusPending;

  /// No description provided for @sellerCabinetAchStatusApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get sellerCabinetAchStatusApproved;

  /// No description provided for @sellerCabinetAchStatusChanges.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ishlash kerak'**
  String get sellerCabinetAchStatusChanges;

  /// No description provided for @sellerCabinetAchStatusRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get sellerCabinetAchStatusRejected;

  /// No description provided for @sellerCabinetAchStatusSuperseded.
  ///
  /// In uz, this message translates to:
  /// **'Yangi versiya bilan almashtirilgan'**
  String get sellerCabinetAchStatusSuperseded;

  /// No description provided for @sellerCabinetAchPendingKeeps.
  ///
  /// In uz, this message translates to:
  /// **'Yangi versiya tekshirilguncha oldingi tasdiqlangani ko\'rinib turadi.'**
  String get sellerCabinetAchPendingKeeps;

  /// No description provided for @sellerCabinetAchRevise.
  ///
  /// In uz, this message translates to:
  /// **'Yangi versiya yaratish'**
  String get sellerCabinetAchRevise;

  /// No description provided for @sellerCabinetAchNoCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya ko\'rsatilmagan'**
  String get sellerCabinetAchNoCategory;

  /// No description provided for @sellerCabinetAchAiManual.
  ///
  /// In uz, this message translates to:
  /// **'Dasturiy tahlil o\'tkazilmadi. Operator qo\'lda tekshiradi.'**
  String get sellerCabinetAchAiManual;

  /// No description provided for @sellerCabinetAchIntroTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qanday yutuq qo\'shiladi?'**
  String get sellerCabinetAchIntroTitle;

  /// No description provided for @sellerCabinetAchIntroText.
  ///
  /// In uz, this message translates to:
  /// **'Tergovga qadar tekshiruv, surishtiruv, dastlabki tergov yoki sudda to\'liq yoki qisman erishilgan ijobiy natija: da\'vo qanoatlantirilgan, ayblov yoki jazo yengillashtirilgan, oqlov hukmiga erishilgan va h.k.'**
  String get sellerCabinetAchIntroText;

  /// No description provided for @sellerCabinetAchStage.
  ///
  /// In uz, this message translates to:
  /// **'Ish bosqichi'**
  String get sellerCabinetAchStage;

  /// No description provided for @sellerCabinetAchResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get sellerCabinetAchResult;

  /// No description provided for @sellerCabinetAchCategory.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat kategoriyasi'**
  String get sellerCabinetAchCategory;

  /// No description provided for @sellerCabinetPickCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriyani tanlang'**
  String get sellerCabinetPickCategory;

  /// No description provided for @sellerCabinetAchDate.
  ///
  /// In uz, this message translates to:
  /// **'Natija sanasi'**
  String get sellerCabinetAchDate;

  /// No description provided for @sellerCabinetAchDescription.
  ///
  /// In uz, this message translates to:
  /// **'Aynan qaysi jihatda, nimada va qanday holatda yutuqqa erishganingizni yozing'**
  String get sellerCabinetAchDescription;

  /// No description provided for @sellerCabinetAchDescriptionHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: apellyatsiyada ayblov yengilroq moddaga o\'zgartirildi, jazo shartli qilib belgilandi.'**
  String get sellerCabinetAchDescriptionHint;

  /// No description provided for @sellerCabinetAchNoPii.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz ismi, telefoni, manzili va ish raqamini yozmang.'**
  String get sellerCabinetAchNoPii;

  /// No description provided for @sellerCabinetAchProof.
  ///
  /// In uz, this message translates to:
  /// **'Asos hujjat'**
  String get sellerCabinetAchProof;

  /// No description provided for @sellerCabinetAchProofRule.
  ///
  /// In uz, this message translates to:
  /// **'Natija davlat organining qarori yoki sud hujjatida aks etgan bo\'lishi shart. Aks holda yutuq hisobga olinmaydi.'**
  String get sellerCabinetAchProofRule;

  /// No description provided for @sellerCabinetAchPrivateNote.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar maxfiy: ularni faqat siz va Tezkor Himoya tekshiruvchisi ko\'radi.'**
  String get sellerCabinetAchPrivateNote;

  /// No description provided for @sellerCabinetAchOwnerWarning.
  ///
  /// In uz, this message translates to:
  /// **'Soxta yoki sun\'iy yaratilgan hujjatlarni yuklash salbiy oqibatlarga olib kelishi mumkin. Tezkor Himoya hujjatlarning haqiqiyligini va sun\'iy intellekt vositalarida yaratilmaganini kuchli dasturiy vositalar bilan chuqur tekshiradi.'**
  String get sellerCabinetAchOwnerWarning;

  /// No description provided for @sellerCabinetAchIssueStage.
  ///
  /// In uz, this message translates to:
  /// **'Ish bosqichini tanlang.'**
  String get sellerCabinetAchIssueStage;

  /// No description provided for @sellerCabinetAchIssueResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija darajasini tanlang.'**
  String get sellerCabinetAchIssueResult;

  /// No description provided for @sellerCabinetAchIssueCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriyani tanlang.'**
  String get sellerCabinetAchIssueCategory;

  /// No description provided for @sellerCabinetAchIssueDate.
  ///
  /// In uz, this message translates to:
  /// **'Sanani tanlang (kelajakda bo\'lmasin).'**
  String get sellerCabinetAchIssueDate;

  /// No description provided for @sellerCabinetAchIssueDescription.
  ///
  /// In uz, this message translates to:
  /// **'Tavsif {min}–{max} belgi bo\'lsin.'**
  String sellerCabinetAchIssueDescription(int max, int min);

  /// No description provided for @sellerCabinetAchIssueUploading.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar yuklanishini kuting.'**
  String get sellerCabinetAchIssueUploading;

  /// No description provided for @sellerCabinetAchIssueFileErrors.
  ///
  /// In uz, this message translates to:
  /// **'Xato bergan fayllarni qayta yuklang yoki olib tashlang.'**
  String get sellerCabinetAchIssueFileErrors;

  /// No description provided for @sellerCabinetAchIssueFiles.
  ///
  /// In uz, this message translates to:
  /// **'Kamida {n} ta dalil fayl yuklang.'**
  String sellerCabinetAchIssueFiles(int n);

  /// No description provided for @sellerCabinetAchIssueTooMany.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pi bilan {max} ta fayl bo\'lishi mumkin.'**
  String sellerCabinetAchIssueTooMany(int max);

  /// No description provided for @sellerCabinetAchErrFutureDate.
  ///
  /// In uz, this message translates to:
  /// **'Sana kelajakda bo\'lishi mumkin emas.'**
  String get sellerCabinetAchErrFutureDate;

  /// No description provided for @sellerCabinetAchErrCategory.
  ///
  /// In uz, this message translates to:
  /// **'Bu kategoriya faol emas. Boshqasini tanlang.'**
  String get sellerCabinetAchErrCategory;

  /// No description provided for @sellerCabinetAchErrEvidenceRequired.
  ///
  /// In uz, this message translates to:
  /// **'Kamida bitta dalil fayl kerak.'**
  String get sellerCabinetAchErrEvidenceRequired;

  /// No description provided for @sellerCabinetAchErrEvidenceInvalid.
  ///
  /// In uz, this message translates to:
  /// **'Fayllardan biri yaroqsiz. Uni olib tashlab, qayta yuklang.'**
  String get sellerCabinetAchErrEvidenceInvalid;

  /// No description provided for @sellerCabinetAchErrRevisionPending.
  ///
  /// In uz, this message translates to:
  /// **'Bu yutuqning boshqa versiyasi allaqachon tekshiruvda.'**
  String get sellerCabinetAchErrRevisionPending;

  /// No description provided for @sellerCabinetAchErrNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu yutuq topilmadi. Ro\'yxat yangilandi.'**
  String get sellerCabinetAchErrNotFound;

  /// No description provided for @sellerCabinetAchTooManyFiles.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pi bilan {n} ta fayl yuklash mumkin.'**
  String sellerCabinetAchTooManyFiles(int n);

  /// No description provided for @sellerCabinetUpToMb.
  ///
  /// In uz, this message translates to:
  /// **'har biri {mb} MB gacha'**
  String sellerCabinetUpToMb(String mb);

  /// No description provided for @sellerCabinetFlowEvidence.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get sellerCabinetFlowEvidence;

  /// No description provided for @sellerCabinetFlowSubmission.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi'**
  String get sellerCabinetFlowSubmission;

  /// No description provided for @sellerCabinetFlowAi.
  ///
  /// In uz, this message translates to:
  /// **'Dasturiy tahlil'**
  String get sellerCabinetFlowAi;

  /// No description provided for @sellerCabinetFlowOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator'**
  String get sellerCabinetFlowOperator;

  /// No description provided for @sellerCabinetFlowPublic.
  ///
  /// In uz, this message translates to:
  /// **'Profilda'**
  String get sellerCabinetFlowPublic;

  /// No description provided for @sellerCabinetExpLead.
  ///
  /// In uz, this message translates to:
  /// **'Har bir ish joyini alohida qo\'shing. Har bir o\'zgarishni Tezkor Himoya tekshiradi.'**
  String get sellerCabinetExpLead;

  /// No description provided for @sellerCabinetExpAdd.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba qo\'shish'**
  String get sellerCabinetExpAdd;

  /// No description provided for @sellerCabinetExpAddTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi tajriba'**
  String get sellerCabinetExpAddTitle;

  /// No description provided for @sellerCabinetExpEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tajribani o\'zgartirish'**
  String get sellerCabinetExpEditTitle;

  /// No description provided for @sellerCabinetExpEditNote.
  ///
  /// In uz, this message translates to:
  /// **'Tahrir yangi tekshiruvga yuboriladi.'**
  String get sellerCabinetExpEditNote;

  /// No description provided for @sellerCabinetExpVerifyNote.
  ///
  /// In uz, this message translates to:
  /// **'Tajribangiz Tezkor Himoya tomonidan tekshiriladi.'**
  String get sellerCabinetExpVerifyNote;

  /// No description provided for @sellerCabinetExpEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba hali qo\'shilmagan'**
  String get sellerCabinetExpEmptyTitle;

  /// No description provided for @sellerCabinetExpEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Har bir yo\'nalish bo\'yicha ish tajribangizni qo\'shing. Tasdiqlangan tajriba reytingingizni oshiradi.'**
  String get sellerCabinetExpEmptyText;

  /// No description provided for @sellerCabinetExpStatusApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan'**
  String get sellerCabinetExpStatusApproved;

  /// No description provided for @sellerCabinetExpStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvda'**
  String get sellerCabinetExpStatusPending;

  /// No description provided for @sellerCabinetExpStatusRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan'**
  String get sellerCabinetExpStatusRejected;

  /// No description provided for @sellerCabinetExpStatusChanges.
  ///
  /// In uz, this message translates to:
  /// **'Tuzatish so\'raldi'**
  String get sellerCabinetExpStatusChanges;

  /// No description provided for @sellerCabinetExpStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get sellerCabinetExpStatusCancelled;

  /// No description provided for @sellerCabinetExpStatusSuperseded.
  ///
  /// In uz, this message translates to:
  /// **'Almashtirilgan'**
  String get sellerCabinetExpStatusSuperseded;

  /// No description provided for @sellerCabinetExpApprovedYears.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan · {n} yil'**
  String sellerCabinetExpApprovedYears(String n);

  /// No description provided for @sellerCabinetHistoryOpen.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get sellerCabinetHistoryOpen;

  /// No description provided for @sellerCabinetHistoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv tarixi'**
  String get sellerCabinetHistoryTitle;

  /// No description provided for @sellerCabinetHistoryVersions.
  ///
  /// In uz, this message translates to:
  /// **'Versiyalar'**
  String get sellerCabinetHistoryVersions;

  /// No description provided for @sellerCabinetHistoryDecisions.
  ///
  /// In uz, this message translates to:
  /// **'Operator qarorlari'**
  String get sellerCabinetHistoryDecisions;

  /// No description provided for @sellerCabinetHistoryNoVersions.
  ///
  /// In uz, this message translates to:
  /// **'Versiyalar hali yo\'q.'**
  String get sellerCabinetHistoryNoVersions;

  /// No description provided for @sellerCabinetHistoryNoDecisions.
  ///
  /// In uz, this message translates to:
  /// **'Hali qaror chiqmagan.'**
  String get sellerCabinetHistoryNoDecisions;

  /// No description provided for @sellerCabinetHistoryApproved.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlandi'**
  String get sellerCabinetHistoryApproved;

  /// No description provided for @sellerCabinetHistoryRejected.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get sellerCabinetHistoryRejected;

  /// No description provided for @sellerCabinetHistoryChanges.
  ///
  /// In uz, this message translates to:
  /// **'Tuzatish so\'raldi'**
  String get sellerCabinetHistoryChanges;

  /// No description provided for @sellerCabinetHistoryDecision.
  ///
  /// In uz, this message translates to:
  /// **'Qaror'**
  String get sellerCabinetHistoryDecision;

  /// No description provided for @sellerCabinetVersionN.
  ///
  /// In uz, this message translates to:
  /// **'{n}-versiya'**
  String sellerCabinetVersionN(String n);

  /// No description provided for @sellerCabinetExpNow.
  ///
  /// In uz, this message translates to:
  /// **'hozirgacha'**
  String get sellerCabinetExpNow;

  /// No description provided for @sellerCabinetExpPendingKeeps.
  ///
  /// In uz, this message translates to:
  /// **'Yangi tahrir tekshiruvda; tasdiqlanguncha avvalgi tasdiqlangan ma\'lumot amal qiladi.'**
  String get sellerCabinetExpPendingKeeps;

  /// No description provided for @sellerCabinetExpCancelPending.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvni bekor qilish'**
  String get sellerCabinetExpCancelPending;

  /// No description provided for @sellerCabinetExpCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvdagi tahrir bekor qilindi.'**
  String get sellerCabinetExpCancelled;

  /// No description provided for @sellerCabinetExpFixAndResend.
  ///
  /// In uz, this message translates to:
  /// **'Tuzatib qayta yuborish'**
  String get sellerCabinetExpFixAndResend;

  /// No description provided for @sellerCabinetExpCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya'**
  String get sellerCabinetExpCategory;

  /// No description provided for @sellerCabinetCategoryLocked.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirda kategoriyani o\'zgartirib bo\'lmaydi.'**
  String get sellerCabinetCategoryLocked;

  /// No description provided for @sellerCabinetSubcategory.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish (ixtiyoriy)'**
  String get sellerCabinetSubcategory;

  /// No description provided for @sellerCabinetAnySubcategory.
  ///
  /// In uz, this message translates to:
  /// **'Butun kategoriya'**
  String get sellerCabinetAnySubcategory;

  /// No description provided for @sellerCabinetWorkplace.
  ///
  /// In uz, this message translates to:
  /// **'Ish joyi'**
  String get sellerCabinetWorkplace;

  /// No description provided for @sellerCabinetWorkplaceHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: «Adolat» advokatlik byurosi'**
  String get sellerCabinetWorkplaceHint;

  /// No description provided for @sellerCabinetPositionN.
  ///
  /// In uz, this message translates to:
  /// **'{n}-lavozim'**
  String sellerCabinetPositionN(int n);

  /// No description provided for @sellerCabinetPosition.
  ///
  /// In uz, this message translates to:
  /// **'Lavozim'**
  String get sellerCabinetPosition;

  /// No description provided for @sellerCabinetPositionHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Advokat'**
  String get sellerCabinetPositionHint;

  /// No description provided for @sellerCabinetStartedAt.
  ///
  /// In uz, this message translates to:
  /// **'Boshlangan sana'**
  String get sellerCabinetStartedAt;

  /// No description provided for @sellerCabinetEndedAt.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan sana'**
  String get sellerCabinetEndedAt;

  /// No description provided for @sellerCabinetIsCurrent.
  ///
  /// In uz, this message translates to:
  /// **'Hozir ham shu yerda ishlayman'**
  String get sellerCabinetIsCurrent;

  /// No description provided for @sellerCabinetDuties.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get sellerCabinetDuties;

  /// No description provided for @sellerCabinetDutiesHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu lavozimda nimalar bilan shug\'ullangansiz'**
  String get sellerCabinetDutiesHint;

  /// No description provided for @sellerCabinetAddPosition.
  ///
  /// In uz, this message translates to:
  /// **'Yana lavozim qo\'shish'**
  String get sellerCabinetAddPosition;

  /// No description provided for @sellerCabinetExpDescription.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba tavsifi'**
  String get sellerCabinetExpDescription;

  /// No description provided for @sellerCabinetExpDescriptionHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: 2018 yildan «Adolat» advokatlik byurosida oilaviy nizolar bo\'yicha ishlayman. Ajrashish, aliment undirish va mol-mulk taqsimoti ishlarida birinchi instansiya va apellyatsiya sudlarida mijozlar vakili bo\'lganman.'**
  String get sellerCabinetExpDescriptionHint;

  /// No description provided for @sellerCabinetEvidenceTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlovchi fayllar'**
  String get sellerCabinetEvidenceTitle;

  /// No description provided for @sellerCabinetEvidenceHint.
  ///
  /// In uz, this message translates to:
  /// **'PDF, JPG, PNG, WEBP, DOC, DOCX · 20 MB gacha'**
  String get sellerCabinetEvidenceHint;

  /// No description provided for @sellerCabinetExpFileType.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» fayli qabul qilinmaydi. PDF, DOC, DOCX, JPG, PNG yoki WEBP yuklang.'**
  String sellerCabinetExpFileType(String name);

  /// No description provided for @sellerCabinetExpFileBig.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» 20 MB dan katta.'**
  String sellerCabinetExpFileBig(String name);

  /// No description provided for @sellerCabinetExpIssueWorkplace.
  ///
  /// In uz, this message translates to:
  /// **'Ish joyini kiriting'**
  String get sellerCabinetExpIssueWorkplace;

  /// No description provided for @sellerCabinetExpIssuePosition.
  ///
  /// In uz, this message translates to:
  /// **'Lavozimni kiriting'**
  String get sellerCabinetExpIssuePosition;

  /// No description provided for @sellerCabinetExpIssueStarted.
  ///
  /// In uz, this message translates to:
  /// **'Boshlangan sanani kiriting (kelajakdagi sana bo\'lmasin)'**
  String get sellerCabinetExpIssueStarted;

  /// No description provided for @sellerCabinetExpIssueEnded.
  ///
  /// In uz, this message translates to:
  /// **'Tugagan sana boshlanishdan keyin va bugundan oldin bo\'lsin'**
  String get sellerCabinetExpIssueEnded;

  /// No description provided for @sellerCabinetExpIssueDescription.
  ///
  /// In uz, this message translates to:
  /// **'Tavsif kamida {n} ta belgi bo\'lsin'**
  String sellerCabinetExpIssueDescription(int n);

  /// No description provided for @sellerCabinetExpErrCategory.
  ///
  /// In uz, this message translates to:
  /// **'Bu kategoriyani tanlab bo\'lmaydi. Boshqasini tanlang.'**
  String get sellerCabinetExpErrCategory;

  /// No description provided for @sellerCabinetExpErrSubcategory.
  ///
  /// In uz, this message translates to:
  /// **'Bu subkategoriyani tanlab bo\'lmaydi. Subkategoriyani qaytadan tanlang.'**
  String get sellerCabinetExpErrSubcategory;

  /// No description provided for @sellerCabinetExpErrRevisionPending.
  ///
  /// In uz, this message translates to:
  /// **'Bu tajribaning tahriri allaqachon tekshiruvda'**
  String get sellerCabinetExpErrRevisionPending;

  /// No description provided for @sellerCabinetExpErrPositions.
  ///
  /// In uz, this message translates to:
  /// **'Kamida bitta lavozim kiriting.'**
  String get sellerCabinetExpErrPositions;

  /// No description provided for @sellerCabinetExpErrKindMismatch.
  ///
  /// In uz, this message translates to:
  /// **'Bu tahrir tajriba yozuvining turiga mos kelmaydi. Sahifani yangilab, qaytadan urinib ko\'ring.'**
  String get sellerCabinetExpErrKindMismatch;

  /// No description provided for @sellerCabinetExpErrEvidenceNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Fayl topilmadi. Uni qayta yuklang.'**
  String get sellerCabinetExpErrEvidenceNotFound;

  /// No description provided for @sellerCabinetExpErrCategoryRequired.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriyani tanlang.'**
  String get sellerCabinetExpErrCategoryRequired;

  /// No description provided for @sellerCabinetExpSent.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvga yuborildi.'**
  String get sellerCabinetExpSent;

  /// No description provided for @sellerCabinetExpNoCategory.
  ///
  /// In uz, this message translates to:
  /// **'Kategoriya'**
  String get sellerCabinetExpNoCategory;

  /// No description provided for @sellerCabinetExpTabCategory.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlikda'**
  String get sellerCabinetExpTabCategory;

  /// No description provided for @sellerCabinetExpTabPre.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi faoliyat'**
  String get sellerCabinetExpTabPre;

  /// No description provided for @sellerCabinetPreLead.
  ///
  /// In uz, this message translates to:
  /// **'Advokat maqomini olishdan oldingi ish joylaringiz: har bir tashkilot alohida yozuv, unda bir nechta lavozim. Bu advokatlik stajiga qo\'shilmaydi va kategoriya tajribasidan alohida.'**
  String get sellerCabinetPreLead;

  /// No description provided for @sellerCabinetPreAdd.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot qo\'shish'**
  String get sellerCabinetPreAdd;

  /// No description provided for @sellerCabinetPreAddTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlikdan oldingi ish joyi'**
  String get sellerCabinetPreAddTitle;

  /// No description provided for @sellerCabinetPreEditTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish joyini tahrirlash'**
  String get sellerCabinetPreEditTitle;

  /// No description provided for @sellerCabinetPreEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali ish joyi qo\'shilmagan'**
  String get sellerCabinetPreEmptyTitle;

  /// No description provided for @sellerCabinetPreEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Davlat idorasi yoki xususiy kompaniyadagi lavozimlaringizni qo\'shing. Ikkalasi ham qabul qilinadi, Tezkor Himoya ularni tekshiradi.'**
  String get sellerCabinetPreEmptyText;

  /// No description provided for @sellerCabinetPreVerifyNote.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv Tezkor Himoya tomonidan tekshiriladi; hujjatlar ommaga chiqmaydi.'**
  String get sellerCabinetPreVerifyNote;

  /// No description provided for @sellerCabinetPreWorkplace.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot nomi'**
  String get sellerCabinetPreWorkplace;

  /// No description provided for @sellerCabinetPreWorkplaceHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Toshkent shahar prokuraturasi yoki «Artel» MChJ'**
  String get sellerCabinetPreWorkplaceHint;

  /// No description provided for @sellerCabinetPreOrg.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot'**
  String get sellerCabinetPreOrg;

  /// No description provided for @sellerCabinetPaFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila va nikoh'**
  String get sellerCabinetPaFamily;

  /// No description provided for @sellerCabinetPaFamilyDivorce.
  ///
  /// In uz, this message translates to:
  /// **'Nikohni bekor qilish'**
  String get sellerCabinetPaFamilyDivorce;

  /// No description provided for @sellerCabinetPaFamilyAlimony.
  ///
  /// In uz, this message translates to:
  /// **'Aliment undirish'**
  String get sellerCabinetPaFamilyAlimony;

  /// No description provided for @sellerCabinetPaFamilyAlimonyChange.
  ///
  /// In uz, this message translates to:
  /// **'Aliment miqdorini o\'zgartirish'**
  String get sellerCabinetPaFamilyAlimonyChange;

  /// No description provided for @sellerCabinetPaFamilyChildResidence.
  ///
  /// In uz, this message translates to:
  /// **'Bolaning yashash joyini belgilash'**
  String get sellerCabinetPaFamilyChildResidence;

  /// No description provided for @sellerCabinetPaFamilyParentalRights.
  ///
  /// In uz, this message translates to:
  /// **'Ota-onalik huquqini belgilash'**
  String get sellerCabinetPaFamilyParentalRights;

  /// No description provided for @sellerCabinetPaFamilyParentalRightsDeprivation.
  ///
  /// In uz, this message translates to:
  /// **'Ota-onalik huquqidan mahrum qilish'**
  String get sellerCabinetPaFamilyParentalRightsDeprivation;

  /// No description provided for @sellerCabinetPaFamilyParentalRightsRestoration.
  ///
  /// In uz, this message translates to:
  /// **'Ota-onalik huquqini tiklash'**
  String get sellerCabinetPaFamilyParentalRightsRestoration;

  /// No description provided for @sellerCabinetPaFamilyChildVisitation.
  ///
  /// In uz, this message translates to:
  /// **'Bolani ko\'rish tartibini belgilash'**
  String get sellerCabinetPaFamilyChildVisitation;

  /// No description provided for @sellerCabinetPaFamilyMarriageContract.
  ///
  /// In uz, this message translates to:
  /// **'Nikoh shartnomasi'**
  String get sellerCabinetPaFamilyMarriageContract;

  /// No description provided for @sellerCabinetPaFamilyPropertyDivision.
  ///
  /// In uz, this message translates to:
  /// **'Er-xotin mol-mulkini bo\'lish'**
  String get sellerCabinetPaFamilyPropertyDivision;

  /// No description provided for @sellerCabinetPaFamilyPaternity.
  ///
  /// In uz, this message translates to:
  /// **'Otalikni belgilash'**
  String get sellerCabinetPaFamilyPaternity;

  /// No description provided for @sellerCabinetPaRealestate.
  ///
  /// In uz, this message translates to:
  /// **'Uy-joy va ko\'chmas mulk'**
  String get sellerCabinetPaRealestate;

  /// No description provided for @sellerCabinetPaRealestatePurchaseDueDiligence.
  ///
  /// In uz, this message translates to:
  /// **'Uy sotib olish/sotish bo\'yicha huquqiy tekshiruv'**
  String get sellerCabinetPaRealestatePurchaseDueDiligence;

  /// No description provided for @sellerCabinetPaRealestateDocumentReview.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulk hujjatlarini tekshirish'**
  String get sellerCabinetPaRealestateDocumentReview;

  /// No description provided for @sellerCabinetPaRealestateOwnershipRecognition.
  ///
  /// In uz, this message translates to:
  /// **'Uyga mulk huquqini tan olish'**
  String get sellerCabinetPaRealestateOwnershipRecognition;

  /// No description provided for @sellerCabinetPaRealestateHousingDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Uy-joy nizolari'**
  String get sellerCabinetPaRealestateHousingDisputes;

  /// No description provided for @sellerCabinetPaRealestateEviction.
  ///
  /// In uz, this message translates to:
  /// **'Uydan chiqarish'**
  String get sellerCabinetPaRealestateEviction;

  /// No description provided for @sellerCabinetPaRealestateMoveIn.
  ///
  /// In uz, this message translates to:
  /// **'Uyga kiritish'**
  String get sellerCabinetPaRealestateMoveIn;

  /// No description provided for @sellerCabinetPaRealestateLeaseContract.
  ///
  /// In uz, this message translates to:
  /// **'Ijara shartnomasi'**
  String get sellerCabinetPaRealestateLeaseContract;

  /// No description provided for @sellerCabinetPaRealestateLeaseDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Ijara nizolari'**
  String get sellerCabinetPaRealestateLeaseDisputes;

  /// No description provided for @sellerCabinetPaRealestateLandPlot.
  ///
  /// In uz, this message translates to:
  /// **'Yer uchastkasi bilan bog\'liq masalalar'**
  String get sellerCabinetPaRealestateLandPlot;

  /// No description provided for @sellerCabinetPaRealestateConstruction.
  ///
  /// In uz, this message translates to:
  /// **'Qurilishga oid huquqiy masalalar'**
  String get sellerCabinetPaRealestateConstruction;

  /// No description provided for @sellerCabinetPaRealestateInherited.
  ///
  /// In uz, this message translates to:
  /// **'Merosdagi ko\'chmas mulk'**
  String get sellerCabinetPaRealestateInherited;

  /// No description provided for @sellerCabinetPaRealestateDivision.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chmas mulkni bo\'lish'**
  String get sellerCabinetPaRealestateDivision;

  /// No description provided for @sellerCabinetPaDebt.
  ///
  /// In uz, this message translates to:
  /// **'Qarz, pul va undirish'**
  String get sellerCabinetPaDebt;

  /// No description provided for @sellerCabinetPaDebtRepayment.
  ///
  /// In uz, this message translates to:
  /// **'Qarzni qaytarish'**
  String get sellerCabinetPaDebtRepayment;

  /// No description provided for @sellerCabinetPaDebtReceiptRecovery.
  ///
  /// In uz, this message translates to:
  /// **'Tilxat bo\'yicha pul undirish'**
  String get sellerCabinetPaDebtReceiptRecovery;

  /// No description provided for @sellerCabinetPaDebtLoanContract.
  ///
  /// In uz, this message translates to:
  /// **'Qarz shartnomasi'**
  String get sellerCabinetPaDebtLoanContract;

  /// No description provided for @sellerCabinetPaDebtCourtRecovery.
  ///
  /// In uz, this message translates to:
  /// **'Sud orqali pul undirish'**
  String get sellerCabinetPaDebtCourtRecovery;

  /// No description provided for @sellerCabinetPaDebtDamageCompensation.
  ///
  /// In uz, this message translates to:
  /// **'Zararni qoplash'**
  String get sellerCabinetPaDebtDamageCompensation;

  /// No description provided for @sellerCabinetPaDebtPenaltyRecovery.
  ///
  /// In uz, this message translates to:
  /// **'Penya va jarima undirish'**
  String get sellerCabinetPaDebtPenaltyRecovery;

  /// No description provided for @sellerCabinetPaDebtUnjustEnrichment.
  ///
  /// In uz, this message translates to:
  /// **'Asossiz boyish'**
  String get sellerCabinetPaDebtUnjustEnrichment;

  /// No description provided for @sellerCabinetPaDebtCreditDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Kredit nizolari'**
  String get sellerCabinetPaDebtCreditDisputes;

  /// No description provided for @sellerCabinetPaDebtBankDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Bank bilan nizolar'**
  String get sellerCabinetPaDebtBankDisputes;

  /// No description provided for @sellerCabinetPaDebtJudgmentEnforcement.
  ///
  /// In uz, this message translates to:
  /// **'Sud hujjatini ijro ettirish'**
  String get sellerCabinetPaDebtJudgmentEnforcement;

  /// No description provided for @sellerCabinetPaCourt.
  ///
  /// In uz, this message translates to:
  /// **'Sud va nizolar'**
  String get sellerCabinetPaCourt;

  /// No description provided for @sellerCabinetPaCourtClaimDrafting.
  ///
  /// In uz, this message translates to:
  /// **'Da\'vo arizasi tayyorlash'**
  String get sellerCabinetPaCourtClaimDrafting;

  /// No description provided for @sellerCabinetPaCourtRepresentation.
  ///
  /// In uz, this message translates to:
  /// **'Sudda vakillik'**
  String get sellerCabinetPaCourtRepresentation;

  /// No description provided for @sellerCabinetPaCourtComplaint.
  ///
  /// In uz, this message translates to:
  /// **'Sudga shikoyat'**
  String get sellerCabinetPaCourtComplaint;

  /// No description provided for @sellerCabinetPaCourtAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya'**
  String get sellerCabinetPaCourtAppeal;

  /// No description provided for @sellerCabinetPaCourtCassation.
  ///
  /// In uz, this message translates to:
  /// **'Kassatsiya'**
  String get sellerCabinetPaCourtCassation;

  /// No description provided for @sellerCabinetPaCourtJudgmentReview.
  ///
  /// In uz, this message translates to:
  /// **'Sud hujjatini qayta ko\'rib chiqish'**
  String get sellerCabinetPaCourtJudgmentReview;

  /// No description provided for @sellerCabinetPaCourtEvidencePreparation.
  ///
  /// In uz, this message translates to:
  /// **'Dalillarni tayyorlash'**
  String get sellerCabinetPaCourtEvidencePreparation;

  /// No description provided for @sellerCabinetPaCourtDocumentFiling.
  ///
  /// In uz, this message translates to:
  /// **'Sudga hujjat topshirish'**
  String get sellerCabinetPaCourtDocumentFiling;

  /// No description provided for @sellerCabinetPaCourtLawyerParticipation.
  ///
  /// In uz, this message translates to:
  /// **'Sudda advokat ishtirokini ta\'minlash'**
  String get sellerCabinetPaCourtLawyerParticipation;

  /// No description provided for @sellerCabinetPaCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get sellerCabinetPaCriminal;

  /// No description provided for @sellerCabinetPaCriminalLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishi bo\'yicha advokat'**
  String get sellerCabinetPaCriminalLawyer;

  /// No description provided for @sellerCabinetPaCriminalDefenseCounsel.
  ///
  /// In uz, this message translates to:
  /// **'Himoyachi jalb qilish'**
  String get sellerCabinetPaCriminalDefenseCounsel;

  /// No description provided for @sellerCabinetPaCriminalInvestigationLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Tergovda advokat ishtirokini ta\'minlash'**
  String get sellerCabinetPaCriminalInvestigationLawyer;

  /// No description provided for @sellerCabinetPaCriminalInterrogationLawyer.
  ///
  /// In uz, this message translates to:
  /// **'So\'roqda advokat'**
  String get sellerCabinetPaCriminalInterrogationLawyer;

  /// No description provided for @sellerCabinetPaCriminalDetention.
  ///
  /// In uz, this message translates to:
  /// **'Qamoqqa olish bilan bog\'liq masalalar'**
  String get sellerCabinetPaCriminalDetention;

  /// No description provided for @sellerCabinetPaCriminalComplaint.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishi bo\'yicha shikoyat'**
  String get sellerCabinetPaCriminalComplaint;

  /// No description provided for @sellerCabinetPaCriminalVictimProtection.
  ///
  /// In uz, this message translates to:
  /// **'Jabrlanuvchi manfaatlarini himoya qilish'**
  String get sellerCabinetPaCriminalVictimProtection;

  /// No description provided for @sellerCabinetPaCriminalAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya'**
  String get sellerCabinetPaCriminalAppeal;

  /// No description provided for @sellerCabinetPaCriminalCassation.
  ///
  /// In uz, this message translates to:
  /// **'Kassatsiya'**
  String get sellerCabinetPaCriminalCassation;

  /// No description provided for @sellerCabinetPaCriminalDocumentAnalysis.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishi bo\'yicha hujjatlarni tahlil qilish'**
  String get sellerCabinetPaCriminalDocumentAnalysis;

  /// No description provided for @sellerCabinetPaAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get sellerCabinetPaAdministrative;

  /// No description provided for @sellerCabinetPaAdministrativeReportAssistance.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy bayonnoma bo\'yicha yordam'**
  String get sellerCabinetPaAdministrativeReportAssistance;

  /// No description provided for @sellerCabinetPaAdministrativeFine.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy jarima'**
  String get sellerCabinetPaAdministrativeFine;

  /// No description provided for @sellerCabinetPaAdministrativeLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ish bo\'yicha advokat'**
  String get sellerCabinetPaAdministrativeLawyer;

  /// No description provided for @sellerCabinetPaAdministrativeDecisionAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organi qarori ustidan shikoyat'**
  String get sellerCabinetPaAdministrativeDecisionAppeal;

  /// No description provided for @sellerCabinetPaAdministrativeTraffic.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'l harakati qoidalari bilan bog\'liq ishlar'**
  String get sellerCabinetPaAdministrativeTraffic;

  /// No description provided for @sellerCabinetPaAdministrativeCourtApplication.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy sudga murojaat'**
  String get sellerCabinetPaAdministrativeCourtApplication;

  /// No description provided for @sellerCabinetPaAdministrativeAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ish bo\'yicha apellyatsiya'**
  String get sellerCabinetPaAdministrativeAppeal;

  /// No description provided for @sellerCabinetPaLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat qonunchiligi'**
  String get sellerCabinetPaLabor;

  /// No description provided for @sellerCabinetPaLaborOnboardingDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Ishga qabul qilish hujjatlari'**
  String get sellerCabinetPaLaborOnboardingDocuments;

  /// No description provided for @sellerCabinetPaLaborEmploymentContract.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat shartnomasi'**
  String get sellerCabinetPaLaborEmploymentContract;

  /// No description provided for @sellerCabinetPaLaborDismissalDispute.
  ///
  /// In uz, this message translates to:
  /// **'Ishdan bo\'shatish bo\'yicha nizo'**
  String get sellerCabinetPaLaborDismissalDispute;

  /// No description provided for @sellerCabinetPaLaborWageRecovery.
  ///
  /// In uz, this message translates to:
  /// **'Ish haqini undirish'**
  String get sellerCabinetPaLaborWageRecovery;

  /// No description provided for @sellerCabinetPaLaborReinstatement.
  ///
  /// In uz, this message translates to:
  /// **'Ishga tiklash'**
  String get sellerCabinetPaLaborReinstatement;

  /// No description provided for @sellerCabinetPaLaborLeave.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat ta\'tili'**
  String get sellerCabinetPaLaborLeave;

  /// No description provided for @sellerCabinetPaLaborDispute.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat nizosi'**
  String get sellerCabinetPaLaborDispute;

  /// No description provided for @sellerCabinetPaLaborMaterialDamage.
  ///
  /// In uz, this message translates to:
  /// **'Moddiy zarar'**
  String get sellerCabinetPaLaborMaterialDamage;

  /// No description provided for @sellerCabinetPaLaborEmployeeDispute.
  ///
  /// In uz, this message translates to:
  /// **'Xodim bilan nizo'**
  String get sellerCabinetPaLaborEmployeeDispute;

  /// No description provided for @sellerCabinetPaLaborEmployerProtection.
  ///
  /// In uz, this message translates to:
  /// **'Ish beruvchi huquqlarini himoya qilish'**
  String get sellerCabinetPaLaborEmployerProtection;

  /// No description provided for @sellerCabinetPaCompany.
  ///
  /// In uz, this message translates to:
  /// **'Biznes ochish va kompaniya'**
  String get sellerCabinetPaCompany;

  /// No description provided for @sellerCabinetPaCompanyFormation.
  ///
  /// In uz, this message translates to:
  /// **'Kompaniya tashkil qilish'**
  String get sellerCabinetPaCompanyFormation;

  /// No description provided for @sellerCabinetPaCompanyFoundingDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Ta\'sis hujjatlari'**
  String get sellerCabinetPaCompanyFoundingDocuments;

  /// No description provided for @sellerCabinetPaCompanyCharterDrafting.
  ///
  /// In uz, this message translates to:
  /// **'Ustav tayyorlash'**
  String get sellerCabinetPaCompanyCharterDrafting;

  /// No description provided for @sellerCabinetPaCompanyReorganization.
  ///
  /// In uz, this message translates to:
  /// **'Kompaniyani qayta tashkil etish'**
  String get sellerCabinetPaCompanyReorganization;

  /// No description provided for @sellerCabinetPaCompanyLiquidation.
  ///
  /// In uz, this message translates to:
  /// **'Kompaniyani tugatish'**
  String get sellerCabinetPaCompanyLiquidation;

  /// No description provided for @sellerCabinetPaCompanyFoundersAgreement.
  ///
  /// In uz, this message translates to:
  /// **'Ta\'sischilar o\'rtasidagi kelishuv'**
  String get sellerCabinetPaCompanyFoundersAgreement;

  /// No description provided for @sellerCabinetPaCompanyShareTransfer.
  ///
  /// In uz, this message translates to:
  /// **'Ulushni sotish/o\'tkazish'**
  String get sellerCabinetPaCompanyShareTransfer;

  /// No description provided for @sellerCabinetPaContracts.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomalar'**
  String get sellerCabinetPaContracts;

  /// No description provided for @sellerCabinetPaContractsDrafting.
  ///
  /// In uz, this message translates to:
  /// **'Shartnoma tuzish'**
  String get sellerCabinetPaContractsDrafting;

  /// No description provided for @sellerCabinetPaContractsReview.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomani tekshirish'**
  String get sellerCabinetPaContractsReview;

  /// No description provided for @sellerCabinetPaContractsAmendment.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomaga o\'zgartirish kiritish'**
  String get sellerCabinetPaContractsAmendment;

  /// No description provided for @sellerCabinetPaContractsTermination.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomani bekor qilish'**
  String get sellerCabinetPaContractsTermination;

  /// No description provided for @sellerCabinetPaContractsService.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat ko\'rsatish shartnomasi'**
  String get sellerCabinetPaContractsService;

  /// No description provided for @sellerCabinetPaContractsLease.
  ///
  /// In uz, this message translates to:
  /// **'Ijara shartnomasi'**
  String get sellerCabinetPaContractsLease;

  /// No description provided for @sellerCabinetPaContractsSalePurchase.
  ///
  /// In uz, this message translates to:
  /// **'Oldi-sotdi shartnomasi'**
  String get sellerCabinetPaContractsSalePurchase;

  /// No description provided for @sellerCabinetPaContractsSupply.
  ///
  /// In uz, this message translates to:
  /// **'Ta\'minot shartnomasi'**
  String get sellerCabinetPaContractsSupply;

  /// No description provided for @sellerCabinetPaContractsLoan.
  ///
  /// In uz, this message translates to:
  /// **'Qarz shartnomasi'**
  String get sellerCabinetPaContractsLoan;

  /// No description provided for @sellerCabinetPaContractsEmployment.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat shartnomasi'**
  String get sellerCabinetPaContractsEmployment;

  /// No description provided for @sellerCabinetPaContractsPartnership.
  ///
  /// In uz, this message translates to:
  /// **'Hamkorlik shartnomasi'**
  String get sellerCabinetPaContractsPartnership;

  /// No description provided for @sellerCabinetPaContractsNda.
  ///
  /// In uz, this message translates to:
  /// **'NDA / maxfiylik kelishuvi'**
  String get sellerCabinetPaContractsNda;

  /// No description provided for @sellerCabinetPaContractsPublicOffer.
  ///
  /// In uz, this message translates to:
  /// **'Ommaviy oferta'**
  String get sellerCabinetPaContractsPublicOffer;

  /// No description provided for @sellerCabinetPaTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq va bojxona'**
  String get sellerCabinetPaTax;

  /// No description provided for @sellerCabinetPaTaxConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Soliq bo\'yicha maslahat'**
  String get sellerCabinetPaTaxConsultation;

  /// No description provided for @sellerCabinetPaTaxDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Soliq nizolari'**
  String get sellerCabinetPaTaxDisputes;

  /// No description provided for @sellerCabinetPaTaxAuditAssistance.
  ///
  /// In uz, this message translates to:
  /// **'Soliq tekshiruvi bo\'yicha huquqiy yordam'**
  String get sellerCabinetPaTaxAuditAssistance;

  /// No description provided for @sellerCabinetPaTaxDebt.
  ///
  /// In uz, this message translates to:
  /// **'Soliq qarzdorligi'**
  String get sellerCabinetPaTaxDebt;

  /// No description provided for @sellerCabinetPaTaxDecisionAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Soliq organi qaroridan shikoyat'**
  String get sellerCabinetPaTaxDecisionAppeal;

  /// No description provided for @sellerCabinetPaTaxCustoms.
  ///
  /// In uz, this message translates to:
  /// **'Bojxona masalalari'**
  String get sellerCabinetPaTaxCustoms;

  /// No description provided for @sellerCabinetPaTaxCustomsDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Bojxona nizolari'**
  String get sellerCabinetPaTaxCustomsDisputes;

  /// No description provided for @sellerCabinetPaTaxImportExport.
  ///
  /// In uz, this message translates to:
  /// **'Import/eksportda huquqiy yordam'**
  String get sellerCabinetPaTaxImportExport;

  /// No description provided for @sellerCabinetPaDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat va arizalar'**
  String get sellerCabinetPaDocuments;

  /// No description provided for @sellerCabinetPaDocumentsApplication.
  ///
  /// In uz, this message translates to:
  /// **'Ariza tayyorlash'**
  String get sellerCabinetPaDocumentsApplication;

  /// No description provided for @sellerCabinetPaDocumentsComplaint.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat tayyorlash'**
  String get sellerCabinetPaDocumentsComplaint;

  /// No description provided for @sellerCabinetPaDocumentsStatementOfClaim.
  ///
  /// In uz, this message translates to:
  /// **'Da\'vo arizasi'**
  String get sellerCabinetPaDocumentsStatementOfClaim;

  /// No description provided for @sellerCabinetPaDocumentsPowerOfAttorney.
  ///
  /// In uz, this message translates to:
  /// **'Ishonchnoma'**
  String get sellerCabinetPaDocumentsPowerOfAttorney;

  /// No description provided for @sellerCabinetPaDocumentsDemandLetter.
  ///
  /// In uz, this message translates to:
  /// **'Talabnoma'**
  String get sellerCabinetPaDocumentsDemandLetter;

  /// No description provided for @sellerCabinetPaDocumentsExplanatoryNote.
  ///
  /// In uz, this message translates to:
  /// **'Tushuntirish xati'**
  String get sellerCabinetPaDocumentsExplanatoryNote;

  /// No description provided for @sellerCabinetPaDocumentsOfficialLetter.
  ///
  /// In uz, this message translates to:
  /// **'Rasmiy xat'**
  String get sellerCabinetPaDocumentsOfficialLetter;

  /// No description provided for @sellerCabinetPaDocumentsContract.
  ///
  /// In uz, this message translates to:
  /// **'Shartnoma'**
  String get sellerCabinetPaDocumentsContract;

  /// No description provided for @sellerCabinetPaDocumentsLegalOpinion.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy xulosa'**
  String get sellerCabinetPaDocumentsLegalOpinion;

  /// No description provided for @sellerCabinetPaDocumentsLegalReview.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni huquqiy tekshirish'**
  String get sellerCabinetPaDocumentsLegalReview;

  /// No description provided for @sellerCabinetPaGovDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organlari bilan nizolar'**
  String get sellerCabinetPaGovDisputes;

  /// No description provided for @sellerCabinetPaGovDisputesApplication.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organiga ariza'**
  String get sellerCabinetPaGovDisputesApplication;

  /// No description provided for @sellerCabinetPaGovDisputesDecisionAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organi qaroridan shikoyat'**
  String get sellerCabinetPaGovDisputesDecisionAppeal;

  /// No description provided for @sellerCabinetPaGovDisputesRefusalAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Rad javobi ustidan shikoyat'**
  String get sellerCabinetPaGovDisputesRefusalAppeal;

  /// No description provided for @sellerCabinetPaGovDisputesAdministrativeMatters.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy masalalar'**
  String get sellerCabinetPaGovDisputesAdministrativeMatters;

  /// No description provided for @sellerCabinetPaGovDisputesPublicServices.
  ///
  /// In uz, this message translates to:
  /// **'Davlat xizmatlaridan foydalanishda huquqiy yordam'**
  String get sellerCabinetPaGovDisputesPublicServices;

  /// No description provided for @sellerCabinetPaGovDisputesOfficialActionAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Mansabdor shaxs harakati/harakatsizligi ustidan shikoyat'**
  String get sellerCabinetPaGovDisputesOfficialActionAppeal;

  /// No description provided for @sellerCabinetPaInheritance.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get sellerCabinetPaInheritance;

  /// No description provided for @sellerCabinetPaInheritanceAcceptance.
  ///
  /// In uz, this message translates to:
  /// **'Merosni qabul qilish'**
  String get sellerCabinetPaInheritanceAcceptance;

  /// No description provided for @sellerCabinetPaInheritanceRightsFormalization.
  ///
  /// In uz, this message translates to:
  /// **'Meros huquqini rasmiylashtirish'**
  String get sellerCabinetPaInheritanceRightsFormalization;

  /// No description provided for @sellerCabinetPaInheritanceDeadlineRestoration.
  ///
  /// In uz, this message translates to:
  /// **'Meros muddatini tiklash'**
  String get sellerCabinetPaInheritanceDeadlineRestoration;

  /// No description provided for @sellerCabinetPaInheritanceDivision.
  ///
  /// In uz, this message translates to:
  /// **'Merosni bo\'lish'**
  String get sellerCabinetPaInheritanceDivision;

  /// No description provided for @sellerCabinetPaInheritanceHousing.
  ///
  /// In uz, this message translates to:
  /// **'Merosdagi uy-joy'**
  String get sellerCabinetPaInheritanceHousing;

  /// No description provided for @sellerCabinetPaInheritanceDispute.
  ///
  /// In uz, this message translates to:
  /// **'Meros nizosi'**
  String get sellerCabinetPaInheritanceDispute;

  /// No description provided for @sellerCabinetPaInheritanceWill.
  ///
  /// In uz, this message translates to:
  /// **'Vasiyatnoma'**
  String get sellerCabinetPaInheritanceWill;

  /// No description provided for @sellerCabinetPaInheritanceWillRevocation.
  ///
  /// In uz, this message translates to:
  /// **'Vasiyatnomani bekor qilish/o\'zgartirish'**
  String get sellerCabinetPaInheritanceWillRevocation;

  /// No description provided for @sellerCabinetPaInheritanceRenunciation.
  ///
  /// In uz, this message translates to:
  /// **'Merosdan voz kechish'**
  String get sellerCabinetPaInheritanceRenunciation;

  /// No description provided for @sellerCabinetPaConsumer.
  ///
  /// In uz, this message translates to:
  /// **'Zarar va iste\'molchi huquqlari'**
  String get sellerCabinetPaConsumer;

  /// No description provided for @sellerCabinetPaConsumerRightsProtection.
  ///
  /// In uz, this message translates to:
  /// **'Iste\'molchi huquqlarini himoya qilish'**
  String get sellerCabinetPaConsumerRightsProtection;

  /// No description provided for @sellerCabinetPaConsumerDefectiveGoods.
  ///
  /// In uz, this message translates to:
  /// **'Sifatsiz tovar'**
  String get sellerCabinetPaConsumerDefectiveGoods;

  /// No description provided for @sellerCabinetPaConsumerPoorService.
  ///
  /// In uz, this message translates to:
  /// **'Sifatsiz xizmat'**
  String get sellerCabinetPaConsumerPoorService;

  /// No description provided for @sellerCabinetPaConsumerRefund.
  ///
  /// In uz, this message translates to:
  /// **'Pulni qaytarish'**
  String get sellerCabinetPaConsumerRefund;

  /// No description provided for @sellerCabinetPaConsumerWarrantyDispute.
  ///
  /// In uz, this message translates to:
  /// **'Kafolat bo\'yicha nizo'**
  String get sellerCabinetPaConsumerWarrantyDispute;

  /// No description provided for @sellerCabinetPaConsumerMoralDamage.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'naviy zarar'**
  String get sellerCabinetPaConsumerMoralDamage;

  /// No description provided for @sellerCabinetPaConsumerMaterialDamage.
  ///
  /// In uz, this message translates to:
  /// **'Moddiy zarar'**
  String get sellerCabinetPaConsumerMaterialDamage;

  /// No description provided for @sellerCabinetPaConsumerTrafficAccidentDamage.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'l-transport hodisasidan zarar'**
  String get sellerCabinetPaConsumerTrafficAccidentDamage;

  /// No description provided for @sellerCabinetPaConsumerInsuranceDispute.
  ///
  /// In uz, this message translates to:
  /// **'Sug\'urta to\'lovi bo\'yicha nizo'**
  String get sellerCabinetPaConsumerInsuranceDispute;

  /// No description provided for @sellerCabinetPaBusinessProtection.
  ///
  /// In uz, this message translates to:
  /// **'Tadbirkorlik va biznes himoyasi'**
  String get sellerCabinetPaBusinessProtection;

  /// No description provided for @sellerCabinetPaBusinessProtectionDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Biznes nizolari'**
  String get sellerCabinetPaBusinessProtectionDisputes;

  /// No description provided for @sellerCabinetPaBusinessProtectionPartnerDispute.
  ///
  /// In uz, this message translates to:
  /// **'Hamkorlar o\'rtasidagi nizo'**
  String get sellerCabinetPaBusinessProtectionPartnerDispute;

  /// No description provided for @sellerCabinetPaBusinessProtectionReceivables.
  ///
  /// In uz, this message translates to:
  /// **'Debitor qarzdorlik'**
  String get sellerCabinetPaBusinessProtectionReceivables;

  /// No description provided for @sellerCabinetPaBusinessProtectionCreditors.
  ///
  /// In uz, this message translates to:
  /// **'Kreditorlar bilan munosabat'**
  String get sellerCabinetPaBusinessProtectionCreditors;

  /// No description provided for @sellerCabinetPaBusinessProtectionCourtDefense.
  ///
  /// In uz, this message translates to:
  /// **'Kompaniyani sudda himoya qilish'**
  String get sellerCabinetPaBusinessProtectionCourtDefense;

  /// No description provided for @sellerCabinetPaBusinessProtectionCounterpartyCheck.
  ///
  /// In uz, this message translates to:
  /// **'Kontragentni tekshirish'**
  String get sellerCabinetPaBusinessProtectionCounterpartyCheck;

  /// No description provided for @sellerCabinetPaBusinessProtectionRiskAssessment.
  ///
  /// In uz, this message translates to:
  /// **'Biznes xavflarini huquqiy baholash'**
  String get sellerCabinetPaBusinessProtectionRiskAssessment;

  /// No description provided for @sellerCabinetPaBusinessProtectionInspectionPreparation.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvlarga tayyorgarlik'**
  String get sellerCabinetPaBusinessProtectionInspectionPreparation;

  /// No description provided for @sellerCabinetPaBusinessProtectionOngoingLegalService.
  ///
  /// In uz, this message translates to:
  /// **'Korxonaga doimiy yuridik xizmat'**
  String get sellerCabinetPaBusinessProtectionOngoingLegalService;

  /// No description provided for @sellerCabinetPaIp.
  ///
  /// In uz, this message translates to:
  /// **'Brend, intellektual mulk va internet'**
  String get sellerCabinetPaIp;

  /// No description provided for @sellerCabinetPaIpTrademarkRegistration.
  ///
  /// In uz, this message translates to:
  /// **'Tovar belgisini ro\'yxatdan o\'tkazish'**
  String get sellerCabinetPaIpTrademarkRegistration;

  /// No description provided for @sellerCabinetPaIpBrandProtection.
  ///
  /// In uz, this message translates to:
  /// **'Brend himoyasi'**
  String get sellerCabinetPaIpBrandProtection;

  /// No description provided for @sellerCabinetPaIpCopyright.
  ///
  /// In uz, this message translates to:
  /// **'Mualliflik huquqi'**
  String get sellerCabinetPaIpCopyright;

  /// No description provided for @sellerCabinetPaIpDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Intellektual mulk nizolari'**
  String get sellerCabinetPaIpDisputes;

  /// No description provided for @sellerCabinetPaIpOnlineInfringement.
  ///
  /// In uz, this message translates to:
  /// **'Internetda huquqbuzarlik'**
  String get sellerCabinetPaIpOnlineInfringement;

  /// No description provided for @sellerCabinetPaIpContentRights.
  ///
  /// In uz, this message translates to:
  /// **'Kontent huquqlari'**
  String get sellerCabinetPaIpContentRights;

  /// No description provided for @sellerCabinetPaIpDomainName.
  ///
  /// In uz, this message translates to:
  /// **'Domen nomi bilan bog\'liq masalalar'**
  String get sellerCabinetPaIpDomainName;

  /// No description provided for @sellerCabinetPaIpLicensing.
  ///
  /// In uz, this message translates to:
  /// **'Litsenziyalash'**
  String get sellerCabinetPaIpLicensing;

  /// No description provided for @sellerCabinetPaMigration.
  ///
  /// In uz, this message translates to:
  /// **'Xorij, viza va migratsiya'**
  String get sellerCabinetPaMigration;

  /// No description provided for @sellerCabinetPaMigrationVisa.
  ///
  /// In uz, this message translates to:
  /// **'Viza masalalari'**
  String get sellerCabinetPaMigrationVisa;

  /// No description provided for @sellerCabinetPaMigrationMatters.
  ///
  /// In uz, this message translates to:
  /// **'Migratsiya masalalari'**
  String get sellerCabinetPaMigrationMatters;

  /// No description provided for @sellerCabinetPaMigrationWorkAbroad.
  ///
  /// In uz, this message translates to:
  /// **'Xorijda ishlash'**
  String get sellerCabinetPaMigrationWorkAbroad;

  /// No description provided for @sellerCabinetPaMigrationForeignCitizensRights.
  ///
  /// In uz, this message translates to:
  /// **'Xorijiy fuqarolarning O\'zbekistondagi huquqlari'**
  String get sellerCabinetPaMigrationForeignCitizensRights;

  /// No description provided for @sellerCabinetPaMigrationForeignCompanies.
  ///
  /// In uz, this message translates to:
  /// **'Xorijiy kompaniyalar'**
  String get sellerCabinetPaMigrationForeignCompanies;

  /// No description provided for @sellerCabinetPaMigrationInternationalContracts.
  ///
  /// In uz, this message translates to:
  /// **'Xalqaro shartnomalar'**
  String get sellerCabinetPaMigrationInternationalContracts;

  /// No description provided for @sellerCabinetPaMigrationDocumentsAbroad.
  ///
  /// In uz, this message translates to:
  /// **'Xorijdagi hujjatlar bo\'yicha huquqiy yordam'**
  String get sellerCabinetPaMigrationDocumentsAbroad;

  /// No description provided for @sellerCabinetCatFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila va nikoh'**
  String get sellerCabinetCatFamily;

  /// No description provided for @sellerCabinetCatHousing.
  ///
  /// In uz, this message translates to:
  /// **'Uy-joy va ko\'chmas mulk'**
  String get sellerCabinetCatHousing;

  /// No description provided for @sellerCabinetCatDebt.
  ///
  /// In uz, this message translates to:
  /// **'Qarz, pul va undirish'**
  String get sellerCabinetCatDebt;

  /// No description provided for @sellerCabinetCatCourts.
  ///
  /// In uz, this message translates to:
  /// **'Sud va nizolar'**
  String get sellerCabinetCatCourts;

  /// No description provided for @sellerCabinetCatCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get sellerCabinetCatCriminal;

  /// No description provided for @sellerCabinetCatAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get sellerCabinetCatAdministrative;

  /// No description provided for @sellerCabinetCatLabour.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat qonunchiligi'**
  String get sellerCabinetCatLabour;

  /// No description provided for @sellerCabinetCatBusinessStart.
  ///
  /// In uz, this message translates to:
  /// **'Biznes ochish va kompaniya'**
  String get sellerCabinetCatBusinessStart;

  /// No description provided for @sellerCabinetCatContracts.
  ///
  /// In uz, this message translates to:
  /// **'Shartnomalar'**
  String get sellerCabinetCatContracts;

  /// No description provided for @sellerCabinetCatTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq va bojxona'**
  String get sellerCabinetCatTax;

  /// No description provided for @sellerCabinetCatPapers.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat va arizalar'**
  String get sellerCabinetCatPapers;

  /// No description provided for @sellerCabinetCatStateDisputes.
  ///
  /// In uz, this message translates to:
  /// **'Davlat organlari bilan nizolar'**
  String get sellerCabinetCatStateDisputes;

  /// No description provided for @sellerCabinetCatInheritance.
  ///
  /// In uz, this message translates to:
  /// **'Meros'**
  String get sellerCabinetCatInheritance;

  /// No description provided for @sellerCabinetCatConsumer.
  ///
  /// In uz, this message translates to:
  /// **'Zarar va iste\'molchi huquqlari'**
  String get sellerCabinetCatConsumer;

  /// No description provided for @sellerCabinetCatBusinessProtection.
  ///
  /// In uz, this message translates to:
  /// **'Tadbirkorlik va biznes himoyasi'**
  String get sellerCabinetCatBusinessProtection;

  /// No description provided for @sellerCabinetCatIntellectual.
  ///
  /// In uz, this message translates to:
  /// **'Brend, intellektual mulk va internet'**
  String get sellerCabinetCatIntellectual;

  /// No description provided for @sellerCabinetCatMigration.
  ///
  /// In uz, this message translates to:
  /// **'Xorij, viza va migratsiya'**
  String get sellerCabinetCatMigration;

  /// No description provided for @sellerCabinetCatEconomy.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisod, biznes va qarzdorlikka oid ishlar'**
  String get sellerCabinetCatEconomy;

  /// No description provided for @sellerCabinetCatDocCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy'**
  String get sellerCabinetCatDocCriminal;

  /// No description provided for @sellerCabinetCatDocAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy'**
  String get sellerCabinetCatDocAdministrative;

  /// No description provided for @sellerCabinetOpenWebsite.
  ///
  /// In uz, this message translates to:
  /// **'Veb-saytni ochish'**
  String get sellerCabinetOpenWebsite;

  /// No description provided for @sellerCabinetRatingExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba'**
  String get sellerCabinetRatingExperience;

  /// No description provided for @sellerCabinetQuickSchedule.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqti'**
  String get sellerCabinetQuickSchedule;

  /// No description provided for @sellerCabinetQuickLicense.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma'**
  String get sellerCabinetQuickLicense;

  /// No description provided for @sellerCabinetQuickAchievements.
  ///
  /// In uz, this message translates to:
  /// **'Yutuqlar'**
  String get sellerCabinetQuickAchievements;

  /// No description provided for @sellerCabinetQuickExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba'**
  String get sellerCabinetQuickExperience;

  /// No description provided for @sellerCabinetStatAdvocacy.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik staji'**
  String get sellerCabinetStatAdvocacy;

  /// No description provided for @sellerCabinetServiceMore.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa amallar'**
  String get sellerCabinetServiceMore;

  /// No description provided for @sellerCabinetDayShortMon.
  ///
  /// In uz, this message translates to:
  /// **'Du'**
  String get sellerCabinetDayShortMon;

  /// No description provided for @sellerCabinetDayShortTue.
  ///
  /// In uz, this message translates to:
  /// **'Se'**
  String get sellerCabinetDayShortTue;

  /// No description provided for @sellerCabinetDayShortWed.
  ///
  /// In uz, this message translates to:
  /// **'Ch'**
  String get sellerCabinetDayShortWed;

  /// No description provided for @sellerCabinetDayShortThu.
  ///
  /// In uz, this message translates to:
  /// **'Pa'**
  String get sellerCabinetDayShortThu;

  /// No description provided for @sellerCabinetDayShortFri.
  ///
  /// In uz, this message translates to:
  /// **'Ju'**
  String get sellerCabinetDayShortFri;

  /// No description provided for @sellerCabinetDayShortSat.
  ///
  /// In uz, this message translates to:
  /// **'Sh'**
  String get sellerCabinetDayShortSat;

  /// No description provided for @sellerCabinetDayShortSun.
  ///
  /// In uz, this message translates to:
  /// **'Ya'**
  String get sellerCabinetDayShortSun;

  /// No description provided for @sellerCabinetWorkDaysCount.
  ///
  /// In uz, this message translates to:
  /// **'Haftada {n} ish kuni'**
  String sellerCabinetWorkDaysCount(int n);

  /// No description provided for @sellerCabinetDlManualTitle.
  ///
  /// In uz, this message translates to:
  /// **'Oddiy buyurtma'**
  String get sellerCabinetDlManualTitle;

  /// No description provided for @sellerCabinetDlAutoTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya yuborgan buyurtma'**
  String get sellerCabinetDlAutoTitle;

  /// No description provided for @sellerCabinetDlSosTitle.
  ///
  /// In uz, this message translates to:
  /// **'SOS'**
  String get sellerCabinetDlSosTitle;

  /// No description provided for @sellerCabinetAllDayTitle.
  ///
  /// In uz, this message translates to:
  /// **'24/7 bog\'lana olaman'**
  String get sellerCabinetAllDayTitle;

  /// No description provided for @sellerCabinetAllDayText.
  ///
  /// In uz, this message translates to:
  /// **'Har kuni, kecha-kunduz buyurtma qabul qilasiz'**
  String get sellerCabinetAllDayText;

  /// No description provided for @sellerCabinetBenefitsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqti nima beradi'**
  String get sellerCabinetBenefitsTitle;

  /// No description provided for @sellerCabinetBenefitSeeTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar ish vaqtingizni ko\'radi'**
  String get sellerCabinetBenefitSeeTitle;

  /// No description provided for @sellerCabinetBenefitSeeText.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqtidan tashqarida buyurtma bergan mijoz qachon javob berishingizni oldindan biladi.'**
  String get sellerCabinetBenefitSeeText;

  /// No description provided for @sellerCabinetBenefitClockTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muddat faqat ish vaqtida sanaladi'**
  String get sellerCabinetBenefitClockTitle;

  /// No description provided for @sellerCabinetBenefitClockText.
  ///
  /// In uz, this message translates to:
  /// **'Kechasi kelgan buyurtmada aloqaga chiqish muddati ish kuningiz boshlanganda sanala boshlaydi.'**
  String get sellerCabinetBenefitClockText;

  /// No description provided for @sellerCabinetBenefitClockAllDay.
  ///
  /// In uz, this message translates to:
  /// **'24/7 yoqilgan, shuning uchun muddat kunning istalgan vaqtida sanaladi.'**
  String get sellerCabinetBenefitClockAllDay;

  /// No description provided for @sellerCabinetBenefitOrdersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar vaqtingizga mos keladi'**
  String get sellerCabinetBenefitOrdersTitle;

  /// No description provided for @sellerCabinetBenefitOrdersText.
  ///
  /// In uz, this message translates to:
  /// **'Mos buyurtmalar ish vaqtingizni hisobga olib yuboriladi.'**
  String get sellerCabinetBenefitOrdersText;

  /// No description provided for @sellerCabinetAllDayShort.
  ///
  /// In uz, this message translates to:
  /// **'24/7, har kuni'**
  String get sellerCabinetAllDayShort;

  /// No description provided for @sellerCabinetContactTitle.
  ///
  /// In uz, this message translates to:
  /// **'Aloqaga chiqish vaqti'**
  String get sellerCabinetContactTitle;

  /// No description provided for @sellerCabinetContactQuestion.
  ///
  /// In uz, this message translates to:
  /// **'Sizga buyurtma rasmiylashtirilsa, qancha muddatda aloqaga chiqa olasiz?'**
  String get sellerCabinetContactQuestion;

  /// No description provided for @sellerCabinetContactLimit.
  ///
  /// In uz, this message translates to:
  /// **'Eng ko\'pi 30 daqiqa.'**
  String get sellerCabinetContactLimit;

  /// No description provided for @sellerClientsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlarim'**
  String get sellerClientsTitle;

  /// Qidiruv maydoni yo'riqnomasi: har qatorda bitta variant, uzunidan qisqasiga (HintFit).
  ///
  /// In uz, this message translates to:
  /// **'Ism yoki telefon bo\'yicha qidirish\nIsm yoki telefon\nQidirish'**
  String get sellerClientsSearchHints;

  /// No description provided for @sellerClientsFilterActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get sellerClientsFilterActive;

  /// No description provided for @sellerClientsFilterRecent.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi'**
  String get sellerClientsFilterRecent;

  /// No description provided for @sellerClientsFilterConflict.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyatli'**
  String get sellerClientsFilterConflict;

  /// No description provided for @sellerClientsCases.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta ish'**
  String sellerClientsCases(int n);

  /// No description provided for @sellerClientsOrders.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta buyurtma'**
  String sellerClientsOrders(int n);

  /// No description provided for @sellerClientsActive.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta faol ish'**
  String sellerClientsActive(int n);

  /// No description provided for @sellerClientsChats.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta chat'**
  String sellerClientsChats(int n);

  /// No description provided for @sellerClientsManualTag.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'lda qo\'shilgan'**
  String get sellerClientsManualTag;

  /// No description provided for @sellerClientsPhoneLocked.
  ///
  /// In uz, this message translates to:
  /// **'Telefon buyurtma tasdiqlangach ochiladi'**
  String get sellerClientsPhoneLocked;

  /// No description provided for @sellerClientsPhoneHidden.
  ///
  /// In uz, this message translates to:
  /// **'Telefon yashirilgan'**
  String get sellerClientsPhoneHidden;

  /// No description provided for @sellerClientsLastActive.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi faollik: {date}'**
  String sellerClientsLastActive(String date);

  /// No description provided for @sellerClientsConflictTag.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyat ehtimoli'**
  String get sellerClientsConflictTag;

  /// No description provided for @sellerClientsAdd.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz qo\'shish'**
  String get sellerClientsAdd;

  /// No description provided for @sellerClientsCheckCta.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyatni tekshirish'**
  String get sellerClientsCheckCta;

  /// No description provided for @sellerClientsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha mijoz yo\'q'**
  String get sellerClientsEmptyTitle;

  /// No description provided for @sellerClientsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Ish olganingizdan so\'ng mijozlar shu yerda ko\'rinadi. Tezkor Himoyadan tashqari mijozlarni o\'zingiz qo\'shishingiz mumkin.'**
  String get sellerClientsEmptyText;

  /// No description provided for @sellerClientsEmptyActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol ishi bor mijoz yo\'q'**
  String get sellerClientsEmptyActive;

  /// No description provided for @sellerClientsEmptyRecent.
  ///
  /// In uz, this message translates to:
  /// **'Yaqinda faollik bo\'lmagan'**
  String get sellerClientsEmptyRecent;

  /// No description provided for @sellerClientsEmptyConflict.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyat ehtimoli bor mijoz yo\'q'**
  String get sellerClientsEmptyConflict;

  /// No description provided for @sellerClientsNoResults.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rov bo\'yicha mijoz topilmadi'**
  String get sellerClientsNoResults;

  /// No description provided for @sellerClientsLead.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya buyurtmalari va o\'zingiz qo\'shgan mijozlar bitta bazada. Yangi ishda manfaatlar to\'qnashuvi shu baza bo\'yicha tekshiriladi.'**
  String get sellerClientsLead;

  /// No description provided for @sellerClientsLocked.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar bazasi hisobingiz tasdiqlangach ochiladi.'**
  String get sellerClientsLocked;

  /// No description provided for @sellerClientsVerify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get sellerClientsVerify;

  /// No description provided for @sellerClientsAdded.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz qo\'shildi'**
  String get sellerClientsAdded;

  /// No description provided for @sellerClientsNoName.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get sellerClientsNoName;

  /// No description provided for @sellerClientsDetailTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz kartasi'**
  String get sellerClientsDetailTitle;

  /// No description provided for @sellerClientsSince.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz: {date} dan'**
  String sellerClientsSince(String date);

  /// No description provided for @sellerClientsOwnBase.
  ///
  /// In uz, this message translates to:
  /// **'O\'z bazangizdan'**
  String get sellerClientsOwnBase;

  /// No description provided for @sellerClientsOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chatni ochish'**
  String get sellerClientsOpenChat;

  /// No description provided for @sellerClientsChatFor.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chat: {title}'**
  String sellerClientsChatFor(String title);

  /// No description provided for @sellerClientsChatNumber.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chat {n}'**
  String sellerClientsChatNumber(int n);

  /// No description provided for @sellerClientsChatsCaption.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chatlar'**
  String get sellerClientsChatsCaption;

  /// No description provided for @sellerClientsRequestDoc.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rash'**
  String get sellerClientsRequestDoc;

  /// No description provided for @sellerClientsTabHistory.
  ///
  /// In uz, this message translates to:
  /// **'Tarix'**
  String get sellerClientsTabHistory;

  /// No description provided for @sellerClientsTabCases.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar'**
  String get sellerClientsTabCases;

  /// No description provided for @sellerClientsTabOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get sellerClientsTabOrders;

  /// No description provided for @sellerClientsTabDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get sellerClientsTabDocuments;

  /// No description provided for @sellerClientsTabEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha yo\'q'**
  String get sellerClientsTabEmpty;

  /// No description provided for @sellerClientsDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String sellerClientsDeadline(String date);

  /// No description provided for @sellerClientsNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu mijoz bilan ish topilmadi.'**
  String get sellerClientsNotFound;

  /// No description provided for @sellerClientsNotes.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get sellerClientsNotes;

  /// No description provided for @sellerClientsConflictTitle.
  ///
  /// In uz, this message translates to:
  /// **'Manfaatlar to\'qnashuvi ehtimoli'**
  String get sellerClientsConflictTitle;

  /// No description provided for @sellerClientsConflictText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi ishni qabul qilishdan oldin tekshiring.'**
  String get sellerClientsConflictText;

  /// No description provided for @sellerClientsEventOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get sellerClientsEventOrder;

  /// No description provided for @sellerClientsEventCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get sellerClientsEventCase;

  /// No description provided for @sellerClientsEventChat.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiy chat'**
  String get sellerClientsEventChat;

  /// No description provided for @sellerClientsEventAdded.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz qo\'shildi'**
  String get sellerClientsEventAdded;

  /// No description provided for @sellerClientsEventOther.
  ///
  /// In uz, this message translates to:
  /// **'Voqea'**
  String get sellerClientsEventOther;

  /// No description provided for @sellerClientsFormTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi mijoz'**
  String get sellerClientsFormTitle;

  /// No description provided for @sellerClientsFormLead.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoyadan tashqari mijozni bazangizga qo\'shing. Telefon, JShShIR va nizo tomonlari keyingi ziddiyat tekshiruvlarida ishlatiladi.'**
  String get sellerClientsFormLead;

  /// No description provided for @sellerClientsFormClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get sellerClientsFormClient;

  /// No description provided for @sellerClientsFormParties.
  ///
  /// In uz, this message translates to:
  /// **'Nizo tomonlari'**
  String get sellerClientsFormParties;

  /// No description provided for @sellerClientsFormOptional.
  ///
  /// In uz, this message translates to:
  /// **'Faqat F.I.Sh. majburiy, qolgan maydonlar ixtiyoriy.'**
  String get sellerClientsFormOptional;

  /// No description provided for @sellerClientsName.
  ///
  /// In uz, this message translates to:
  /// **'F.I.Sh.'**
  String get sellerClientsName;

  /// No description provided for @sellerClientsNameHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, Karimov Aziz Anvarovich'**
  String get sellerClientsNameHint;

  /// No description provided for @sellerClientsNameShort.
  ///
  /// In uz, this message translates to:
  /// **'F.I.Sh. kamida 2 ta harfdan iborat bo\'lsin'**
  String get sellerClientsNameShort;

  /// No description provided for @sellerClientsPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon'**
  String get sellerClientsPhone;

  /// No description provided for @sellerClientsPinfl.
  ///
  /// In uz, this message translates to:
  /// **'JShShIR'**
  String get sellerClientsPinfl;

  /// No description provided for @sellerClientsPinflHint.
  ///
  /// In uz, this message translates to:
  /// **'14 ta raqam'**
  String get sellerClientsPinflHint;

  /// No description provided for @sellerClientsPinflInvalid.
  ///
  /// In uz, this message translates to:
  /// **'JShShIR 14 ta raqamdan iborat'**
  String get sellerClientsPinflInvalid;

  /// No description provided for @sellerClientsCompany.
  ///
  /// In uz, this message translates to:
  /// **'Kompaniya'**
  String get sellerClientsCompany;

  /// No description provided for @sellerClientsCompanyHint.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot nomi'**
  String get sellerClientsCompanyHint;

  /// No description provided for @sellerClientsOpponents.
  ///
  /// In uz, this message translates to:
  /// **'Qarshi tomon'**
  String get sellerClientsOpponents;

  /// No description provided for @sellerClientsRepresentatives.
  ///
  /// In uz, this message translates to:
  /// **'Vakillar'**
  String get sellerClientsRepresentatives;

  /// No description provided for @sellerClientsValueHint.
  ///
  /// In uz, this message translates to:
  /// **'Ism yoki tashkilot nomi'**
  String get sellerClientsValueHint;

  /// No description provided for @sellerClientsValuesNote.
  ///
  /// In uz, this message translates to:
  /// **'Bir nechta bo\'lsa, har birini alohida qo\'shing yoki vergul bilan ajrating.'**
  String get sellerClientsValuesNote;

  /// No description provided for @sellerClientsValueRemove.
  ///
  /// In uz, this message translates to:
  /// **'{value}: olib tashlash'**
  String sellerClientsValueRemove(String value);

  /// No description provided for @sellerClientsNotesHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz haqida qisqa eslatma'**
  String get sellerClientsNotesHint;

  /// No description provided for @sellerClientsSaveError.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz saqlanmadi'**
  String get sellerClientsSaveError;

  /// No description provided for @sellerClientsSaveAnyway.
  ///
  /// In uz, this message translates to:
  /// **'Baribir saqlash'**
  String get sellerClientsSaveAnyway;

  /// No description provided for @sellerClientsFix.
  ///
  /// In uz, this message translates to:
  /// **'Tuzatish'**
  String get sellerClientsFix;

  /// No description provided for @sellerClientsConflictLead.
  ///
  /// In uz, this message translates to:
  /// **'Kiritilgan ma\'lumotlar boshqa ishlaringiz yoki mijozlar bazangizda uchraydi. Saqlashdan oldin tekshiring.'**
  String get sellerClientsConflictLead;

  /// No description provided for @sellerClientsConflictMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana {n} ta moslik'**
  String sellerClientsConflictMore(int n);

  /// No description provided for @sellerClientsReasonCounterparty.
  ///
  /// In uz, this message translates to:
  /// **'Qarshi tomon boshqa ishingizda uchraydi'**
  String get sellerClientsReasonCounterparty;

  /// No description provided for @sellerClientsReasonRepresentative.
  ///
  /// In uz, this message translates to:
  /// **'Vakil boshqa ishingizda uchraydi'**
  String get sellerClientsReasonRepresentative;

  /// No description provided for @sellerClientsReasonPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon mijozlar bazangizda bor'**
  String get sellerClientsReasonPhone;

  /// No description provided for @sellerClientsReasonPinfl.
  ///
  /// In uz, this message translates to:
  /// **'JShShIR mijozlar bazangizda bor'**
  String get sellerClientsReasonPinfl;

  /// No description provided for @sellerClientsReasonOpponent.
  ///
  /// In uz, this message translates to:
  /// **'Qarshi tomon mijozlar bazangizda bor'**
  String get sellerClientsReasonOpponent;

  /// No description provided for @sellerClientsReasonOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa yozuv bilan mos keladi'**
  String get sellerClientsReasonOther;

  /// No description provided for @sellerClientsMatchClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar bazasidagi yozuv'**
  String get sellerClientsMatchClient;

  /// No description provided for @sellerClientsCheckTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ziddiyatni tekshirish'**
  String get sellerClientsCheckTitle;

  /// No description provided for @sellerClientsCheckLead.
  ///
  /// In uz, this message translates to:
  /// **'Yangi ishni olishdan oldin mijoz yoki qarshi tomon ma\'lumotini kiriting. U boshqa ishlaringiz va mijozlar bazangiz bilan solishtiriladi.'**
  String get sellerClientsCheckLead;

  /// No description provided for @sellerClientsOpponent.
  ///
  /// In uz, this message translates to:
  /// **'Qarshi tomon'**
  String get sellerClientsOpponent;

  /// No description provided for @sellerClientsCheckNeedOne.
  ///
  /// In uz, this message translates to:
  /// **'Kamida bitta maydonni to\'ldiring.'**
  String get sellerClientsCheckNeedOne;

  /// No description provided for @sellerClientsCheckRun.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirish'**
  String get sellerClientsCheckRun;

  /// No description provided for @sellerClientsCheckClearTitle.
  ///
  /// In uz, this message translates to:
  /// **'To\'qnashuv topilmadi'**
  String get sellerClientsCheckClearTitle;

  /// No description provided for @sellerClientsCheckClearText.
  ///
  /// In uz, this message translates to:
  /// **'Kiritilgan ma\'lumotlar boshqa ishlaringiz va mijozlar bazangizda uchramadi.'**
  String get sellerClientsCheckClearText;

  /// No description provided for @sellerClientsCheckFoundText.
  ///
  /// In uz, this message translates to:
  /// **'Ishni qabul qilishdan oldin quyidagi mosliklarni tekshiring.'**
  String get sellerClientsCheckFoundText;

  /// No description provided for @sellerClientsCheckError.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirib bo\'lmadi'**
  String get sellerClientsCheckError;

  /// No description provided for @sellerClientsCaseLabel.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get sellerClientsCaseLabel;

  /// No description provided for @sellerClientsActiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faol buyurtmalar'**
  String get sellerClientsActiveTitle;

  /// No description provided for @sellerClientsActiveCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta faol buyurtma'**
  String sellerClientsActiveCount(int n);

  /// No description provided for @sellerClientsServicesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlari'**
  String get sellerClientsServicesTitle;

  /// No description provided for @sellerClientsChecklistTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati'**
  String get sellerClientsChecklistTitle;

  /// No description provided for @sellerClientsChecklistProgress.
  ///
  /// In uz, this message translates to:
  /// **'{done} / {total} bajarildi'**
  String sellerClientsChecklistProgress(int done, int total);

  /// No description provided for @sellerClientsCheckRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy'**
  String get sellerClientsCheckRequired;

  /// No description provided for @sellerClientsCheckNeedComment.
  ///
  /// In uz, this message translates to:
  /// **'Izoh kerak'**
  String get sellerClientsCheckNeedComment;

  /// No description provided for @sellerClientsCheckNeedFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl kerak'**
  String get sellerClientsCheckNeedFile;

  /// No description provided for @sellerClientsCheckNeedImage.
  ///
  /// In uz, this message translates to:
  /// **'Rasm kerak'**
  String get sellerClientsCheckNeedImage;

  /// No description provided for @sellerClientsCheckSkipped.
  ///
  /// In uz, this message translates to:
  /// **'Sabab bilan o\'tkazildi'**
  String get sellerClientsCheckSkipped;

  /// No description provided for @sellerClientsCheckUploadHint.
  ///
  /// In uz, this message translates to:
  /// **'Fayl buyurtma sahifasida biriktiriladi.'**
  String get sellerClientsCheckUploadHint;

  /// No description provided for @sellerClientsCheckMarkDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi deb belgilash'**
  String get sellerClientsCheckMarkDone;

  /// No description provided for @sellerClientsCheckUnmark.
  ///
  /// In uz, this message translates to:
  /// **'Belgini olib tashlash'**
  String get sellerClientsCheckUnmark;

  /// No description provided for @sellerClientsCheckOpenOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma sahifasida ochish'**
  String get sellerClientsCheckOpenOrder;

  /// No description provided for @sellerClientsChecklistLater.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati ish boshlangach shu yerda chiqadi.'**
  String get sellerClientsChecklistLater;

  /// No description provided for @sellerClientsChecklistPaused.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilmoqda. Hozir bandlarni o\'zgartirib bo\'lmaydi.'**
  String get sellerClientsChecklistPaused;

  /// No description provided for @sellerClientsChecklistError.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati yuklanmadi'**
  String get sellerClientsChecklistError;

  /// No description provided for @sellerClientsCheckSaveError.
  ///
  /// In uz, this message translates to:
  /// **'Band saqlanmadi. Qayta urinib ko\'ring.'**
  String get sellerClientsCheckSaveError;

  /// No description provided for @sellerClientsCheckCommentLead.
  ///
  /// In uz, this message translates to:
  /// **'Bu band uchun izoh majburiy. Nima qilinganini qisqa yozing.'**
  String get sellerClientsCheckCommentLead;

  /// No description provided for @sellerClientsCheckCommentHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan, shartnoma tekshirildi'**
  String get sellerClientsCheckCommentHint;

  /// No description provided for @sellerClientsCheckCommentEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Izohni yozing'**
  String get sellerClientsCheckCommentEmpty;

  /// No description provided for @sellerClientsStateAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javobingiz kutilmoqda'**
  String get sellerClientsStateAnswer;

  /// No description provided for @sellerClientsStateStart.
  ///
  /// In uz, this message translates to:
  /// **'Ishni boshlash mumkin'**
  String get sellerClientsStateStart;

  /// No description provided for @sellerClientsStateWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerClientsStateWork;

  /// No description provided for @sellerClientsStatePaused.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqtincha to\'xtatilgan'**
  String get sellerClientsStatePaused;

  /// No description provided for @sellerClientsStateReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get sellerClientsStateReview;

  /// No description provided for @sellerClientsOrderOpen.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani ochish'**
  String get sellerClientsOrderOpen;

  /// No description provided for @sellerClientsOrderChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get sellerClientsOrderChat;

  /// No description provided for @sellerClientsOrdersError.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar yuklanmadi'**
  String get sellerClientsOrdersError;

  /// No description provided for @sellerClientsFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar'**
  String get sellerClientsFiles;

  /// No description provided for @sellerClientsFilesLater.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz papkasi hali tayyor emas. Fayllarim ochildi.'**
  String get sellerClientsFilesLater;

  /// No description provided for @sellerClientsCheckCtaLead.
  ///
  /// In uz, this message translates to:
  /// **'Yangi ishdan oldin mijoz va qarshi tomonni bazangiz bilan solishtiring.'**
  String get sellerClientsCheckCtaLead;

  /// No description provided for @sellerClientsFormHeroLead.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoyadan tashqari mijozni bazangizga qo\'shing.'**
  String get sellerClientsFormHeroLead;

  /// No description provided for @sellerClientsFormHeroNote.
  ///
  /// In uz, this message translates to:
  /// **'Telefon, JShShIR va nizo tomonlari keyingi ziddiyat tekshiruvlarida ishlatiladi.'**
  String get sellerClientsFormHeroNote;

  /// No description provided for @sellerClientsCheckHeroLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz yoki qarshi tomon ma\'lumotini bazangiz bilan solishtiring.'**
  String get sellerClientsCheckHeroLead;

  /// No description provided for @sellerClientsOrderedOn.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berilgan: {date}'**
  String sellerClientsOrderedOn(String date);

  /// No description provided for @sellerClientsDocumentsCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta hujjat'**
  String sellerClientsDocumentsCount(int n);

  /// No description provided for @sellerClientsEventsCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta yozuv'**
  String sellerClientsEventsCount(int n);

  /// No description provided for @sellerClientsGoChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatga o\'tish'**
  String get sellerClientsGoChat;

  /// No description provided for @sellerClientsGoFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarga o\'tish'**
  String get sellerClientsGoFiles;

  /// No description provided for @sellerClientsHubWorks.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz ishlari'**
  String get sellerClientsHubWorks;

  /// No description provided for @sellerClientsHubChecklist.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati'**
  String get sellerClientsHubChecklist;

  /// No description provided for @sellerClientsHubEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha yo\'q'**
  String get sellerClientsHubEmpty;

  /// No description provided for @sellerClientsHubActive.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta faol ish'**
  String sellerClientsHubActive(int count);

  /// No description provided for @sellerClientsPickChat.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi chatni ochamiz?'**
  String get sellerClientsPickChat;

  /// No description provided for @sellerClientsHubEmptyWorks.
  ///
  /// In uz, this message translates to:
  /// **'Bu mijoz bilan hali ish yo\'q.'**
  String get sellerClientsHubEmptyWorks;

  /// No description provided for @sellerClientsHubEmptyChecklist.
  ///
  /// In uz, this message translates to:
  /// **'Faol ish yo\'q. Nazorat ro\'yxati faol buyurtmada chiqadi.'**
  String get sellerClientsHubEmptyChecklist;

  /// No description provided for @sellerClientsPassportFill.
  ///
  /// In uz, this message translates to:
  /// **'Pasportdan to\'ldirish'**
  String get sellerClientsPassportFill;

  /// No description provided for @sellerClientsPassportFillLead.
  ///
  /// In uz, this message translates to:
  /// **'Pasport yoki ID-kartani kameraga tuting. F.I.Sh. va JShShIR o\'zi yoziladi.'**
  String get sellerClientsPassportFillLead;

  /// No description provided for @sellerClientsPassportFilled.
  ///
  /// In uz, this message translates to:
  /// **'F.I.Sh. va JShShIR hujjatdan yozildi'**
  String get sellerClientsPassportFilled;

  /// No description provided for @sellerClientsPassportAgain.
  ///
  /// In uz, this message translates to:
  /// **'Qayta o\'qish'**
  String get sellerClientsPassportAgain;

  /// No description provided for @sellerClientsPassportTitle.
  ///
  /// In uz, this message translates to:
  /// **'Pasport yoki ID-karta'**
  String get sellerClientsPassportTitle;

  /// No description provided for @sellerClientsPassportHint.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni ramkaga joylang. Pastdagi «<<<» qatorlar chiziq ichida bo\'lsin.'**
  String get sellerClientsPassportHint;

  /// No description provided for @sellerClientsPassportReading.
  ///
  /// In uz, this message translates to:
  /// **'O\'qilmoqda… Telefonni qimirlatmang'**
  String get sellerClientsPassportReading;

  /// No description provided for @sellerClientsPassportDone.
  ///
  /// In uz, this message translates to:
  /// **'O\'qildi'**
  String get sellerClientsPassportDone;

  /// No description provided for @sellerClientsPassportTorch.
  ///
  /// In uz, this message translates to:
  /// **'Chiroq'**
  String get sellerClientsPassportTorch;

  /// No description provided for @sellerClientsPassportSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatdan o\'qildi'**
  String get sellerClientsPassportSheetTitle;

  /// No description provided for @sellerClientsPassportSheetLead.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiring. To\'g\'ri bo\'lsa, formaga qo\'ying.'**
  String get sellerClientsPassportSheetLead;

  /// No description provided for @sellerClientsPassportApply.
  ///
  /// In uz, this message translates to:
  /// **'Formaga qo\'yish'**
  String get sellerClientsPassportApply;

  /// No description provided for @sellerClientsPassportReplace.
  ///
  /// In uz, this message translates to:
  /// **'Formada yozilgan F.I.Sh. va JShShIR almashtiriladi.'**
  String get sellerClientsPassportReplace;

  /// No description provided for @sellerClientsPassportBirth.
  ///
  /// In uz, this message translates to:
  /// **'Tug\'ilgan sana'**
  String get sellerClientsPassportBirth;

  /// No description provided for @sellerClientsPassportDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get sellerClientsPassportDocument;

  /// No description provided for @sellerClientsPassportKindPassport.
  ///
  /// In uz, this message translates to:
  /// **'Pasport'**
  String get sellerClientsPassportKindPassport;

  /// No description provided for @sellerClientsPassportKindId.
  ///
  /// In uz, this message translates to:
  /// **'ID-karta'**
  String get sellerClientsPassportKindId;

  /// No description provided for @sellerClientsPassportNoPinfl.
  ///
  /// In uz, this message translates to:
  /// **'JShShIR hujjatda topilmadi. Uni qo\'lda yozing.'**
  String get sellerClientsPassportNoPinfl;

  /// No description provided for @sellerClientsPassportExpired.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat muddati o\'tgan.'**
  String get sellerClientsPassportExpired;

  /// No description provided for @sellerClientsPassportNotSaved.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat raqami va tug\'ilgan sana saqlanmaydi. Ular faqat tekshirish uchun.'**
  String get sellerClientsPassportNotSaved;

  /// No description provided for @sellerClientsPassportCameraTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kameraga ruxsat yo\'q'**
  String get sellerClientsPassportCameraTitle;

  /// No description provided for @sellerClientsPassportCameraLead.
  ///
  /// In uz, this message translates to:
  /// **'Pasportni o\'qish uchun sozlamalarda Tezkor Himoya\'ga kamera ruxsatini bering.'**
  String get sellerClientsPassportCameraLead;

  /// No description provided for @sellerClientsPassportOpenSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get sellerClientsPassportOpenSettings;

  /// No description provided for @sellerClientsPassportFailed.
  ///
  /// In uz, this message translates to:
  /// **'Kamerani ochib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerClientsPassportFailed;

  /// No description provided for @sellerClientsHubFilesLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz papkasi'**
  String get sellerClientsHubFilesLead;

  /// No description provided for @sellerClientsHubTasks.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get sellerClientsHubTasks;

  /// No description provided for @sellerClientsHubTasksLead.
  ///
  /// In uz, this message translates to:
  /// **'Shu mijoz bo\'yicha vazifalar'**
  String get sellerClientsHubTasksLead;

  /// No description provided for @sellerClientsSituation.
  ///
  /// In uz, this message translates to:
  /// **'Holat tafsilotlari'**
  String get sellerClientsSituation;

  /// No description provided for @sellerClientsSituationHint.
  ///
  /// In uz, this message translates to:
  /// **'Nima bo\'lgan, qachon va mijozga nima kerak'**
  String get sellerClientsSituationHint;

  /// No description provided for @sellerClientsDocsAdd.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat biriktirish'**
  String get sellerClientsDocsAdd;

  /// No description provided for @sellerClientsDocsAddMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana hujjat biriktirish'**
  String get sellerClientsDocsAddMore;

  /// No description provided for @sellerClientsDocsNote.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy. Skan, rasm yoki fayl mijoz papkasiga saqlanadi.'**
  String get sellerClientsDocsNote;

  /// No description provided for @sellerClientsDocsSheet.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni qayerdan olamiz?'**
  String get sellerClientsDocsSheet;

  /// No description provided for @sellerClientsDocsLimit.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'pi bilan {n} ta hujjat biriktiriladi.'**
  String sellerClientsDocsLimit(int n);

  /// No description provided for @sellerClientsDocName.
  ///
  /// In uz, this message translates to:
  /// **'Holat hujjati {n}'**
  String sellerClientsDocName(int n);

  /// No description provided for @sellerClientsDocRemove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get sellerClientsDocRemove;

  /// No description provided for @sellerClientsDocsUploading.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar yuklanmoqda · {done}/{total}'**
  String sellerClientsDocsUploading(int done, int total);

  /// No description provided for @sellerClientsDocsFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz saqlandi, {n} ta hujjat yuklanmadi'**
  String sellerClientsDocsFailedTitle(int n);

  /// No description provided for @sellerClientsDocsFailedLead.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar «Fayllarim»da kutib turadi. Mijoz papkasini oching va «Shu yerga yuklash»ni bosing.'**
  String get sellerClientsDocsFailedLead;

  /// No description provided for @sellerClientsDocsOpenFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarimni ochish'**
  String get sellerClientsDocsOpenFiles;

  /// No description provided for @sellerClientsDocsLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get sellerClientsDocsLater;

  /// No description provided for @sellerClientsTileChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get sellerClientsTileChat;

  /// No description provided for @sellerClientsTileCheck.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirish'**
  String get sellerClientsTileCheck;

  /// No description provided for @sellerClientsStatePreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get sellerClientsStatePreparing;

  /// No description provided for @sellerClientsDocPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get sellerClientsDocPreparing;

  /// No description provided for @sellerClientsHubEmptyHistory.
  ///
  /// In uz, this message translates to:
  /// **'Hali voqealar yo\'q.'**
  String get sellerClientsHubEmptyHistory;

  /// No description provided for @sellerHomeCalls.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqlarim'**
  String get sellerHomeCalls;

  /// No description provided for @sellerHomeCalendarEvents.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta voqea'**
  String sellerHomeCalendarEvents(int n);

  /// No description provided for @sellerHomeSections.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'limlar'**
  String get sellerHomeSections;

  /// No description provided for @sellerHomeInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayondagi ishlar'**
  String get sellerHomeInProgress;

  /// No description provided for @sellerHomeSeeAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get sellerHomeSeeAll;

  /// No description provided for @sellerHomeActiveOrders.
  ///
  /// In uz, this message translates to:
  /// **'Faol buyurtmalar'**
  String get sellerHomeActiveOrders;

  /// No description provided for @sellerHomeMyProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profilim'**
  String get sellerHomeMyProfile;

  /// No description provided for @sellerHomeEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha ish yo\'q'**
  String get sellerHomeEmptyTitle;

  /// No description provided for @sellerHomeEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz buyurtma bersa, shu yerda ko\'rinadi. Xizmatlaringiz ko\'rinib turganini tekshiring.'**
  String get sellerHomeEmptyText;

  /// No description provided for @sellerHomeEmptyWaitingText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilgan buyurtmalaringiz shu yerda ko\'rinadi.'**
  String get sellerHomeEmptyWaitingText;

  /// No description provided for @sellerHomeEmptyCta.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarimni ochish'**
  String get sellerHomeEmptyCta;

  /// No description provided for @sellerHomeVerifyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get sellerHomeVerifyTitle;

  /// No description provided for @sellerHomeVerifyLead.
  ///
  /// In uz, this message translates to:
  /// **'{total} ta qadamdan {done} tasi bajarildi. Tasdiqlangach, mijozlar sizga buyurtma bera oladi.'**
  String sellerHomeVerifyLead(int done, int total);

  /// No description provided for @sellerHomeVerifyLeadPlain.
  ///
  /// In uz, this message translates to:
  /// **'Profilingizni to\'ldiring. Tasdiqlangach, mijozlar sizga buyurtma bera oladi.'**
  String get sellerHomeVerifyLeadPlain;

  /// No description provided for @sellerHomeVerifyReadyLead.
  ///
  /// In uz, this message translates to:
  /// **'Hamma qadamlar bajarildi. Tekshiruvga yuboring. Tasdiqlangach, mijozlar sizga buyurtma bera oladi.'**
  String get sellerHomeVerifyReadyLead;

  /// No description provided for @sellerHomeVerifySubmittedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz tekshiruvda'**
  String get sellerHomeVerifySubmittedTitle;

  /// No description provided for @sellerHomeVerifySubmittedLead.
  ///
  /// In uz, this message translates to:
  /// **'Arizangiz yuborildi, 24 soat ichida ko\'rib chiqiladi. Tasdiqlangach, buyurtmalar ochiladi.'**
  String get sellerHomeVerifySubmittedLead;

  /// No description provided for @sellerHomeVerifyChangesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tuzatish kerak'**
  String get sellerHomeVerifyChangesTitle;

  /// No description provided for @sellerHomeVerifyChangesLead.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvchi ba\'zi ma\'lumotlarni tuzatishni so\'radi. Tuzating va qayta yuboring.'**
  String get sellerHomeVerifyChangesLead;

  /// No description provided for @sellerHomeStepProfileText.
  ///
  /// In uz, this message translates to:
  /// **'Ism, hudud va o\'zingiz haqingizda yozing'**
  String get sellerHomeStepProfileText;

  /// No description provided for @sellerHomeStepIdentityText.
  ///
  /// In uz, this message translates to:
  /// **'Veb-saytda tasdiqlanadi'**
  String get sellerHomeStepIdentityText;

  /// No description provided for @sellerHomeStepDocumentsAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik guvohnomasini yuklang'**
  String get sellerHomeStepDocumentsAdvocate;

  /// No description provided for @sellerHomeStepDocumentsLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Diplomni yuklang'**
  String get sellerHomeStepDocumentsLawyer;

  /// No description provided for @sellerHomeStepServicesText.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rsatadigan xizmatlaringizni tanlang'**
  String get sellerHomeStepServicesText;

  /// No description provided for @sellerHomeStepSetup.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat sozlamalari'**
  String get sellerHomeStepSetup;

  /// No description provided for @sellerHomeStepSetupText.
  ///
  /// In uz, this message translates to:
  /// **'Veb-kabinetda yakunlanadi'**
  String get sellerHomeStepSetupText;

  /// No description provided for @sellerHomeCalendarMonth.
  ///
  /// In uz, this message translates to:
  /// **'Butun oyni ko\'rsatish'**
  String get sellerHomeCalendarMonth;

  /// No description provided for @sellerHomeCalendarWeek.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu haftani ko\'rsatish'**
  String get sellerHomeCalendarWeek;

  /// No description provided for @sellerKitMenuUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor so\'rovlar'**
  String get sellerKitMenuUrgent;

  /// No description provided for @sellerKitMenuDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovlari'**
  String get sellerKitMenuDocuments;

  /// No description provided for @sellerKitMenuVerify.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get sellerKitMenuVerify;

  /// No description provided for @sellerKitSourceAssignment.
  ///
  /// In uz, this message translates to:
  /// **'Sizga yuborildi'**
  String get sellerKitSourceAssignment;

  /// No description provided for @sellerKitSourceOffer.
  ///
  /// In uz, this message translates to:
  /// **'Taklif'**
  String get sellerKitSourceOffer;

  /// No description provided for @sellerKitSourceDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi'**
  String get sellerKitSourceDocument;

  /// No description provided for @sellerKitAnswerNow.
  ///
  /// In uz, this message translates to:
  /// **'Javob bering'**
  String get sellerKitAnswerNow;

  /// No description provided for @sellerKitAnswerOverText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani endi operator boshqaradi'**
  String get sellerKitAnswerOverText;

  /// No description provided for @sellerKitReadOnlyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qabul hozir yopiq'**
  String get sellerKitReadOnlyTitle;

  /// No description provided for @sellerKitReadOnlyText.
  ///
  /// In uz, this message translates to:
  /// **'Javob berib bo\'lmaydi. Muddat tugasa, buyurtma operatorga o\'tadi'**
  String get sellerKitReadOnlyText;

  /// No description provided for @sellerKitDeclineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nega rad etasiz?'**
  String get sellerKitDeclineTitle;

  /// No description provided for @sellerKitDeclineNoteNeeded.
  ///
  /// In uz, this message translates to:
  /// **'«Boshqa» sababi uchun izoh yozing'**
  String get sellerKitDeclineNoteNeeded;

  /// No description provided for @sellerKitDocHint.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi olgan advokat bajaradi'**
  String get sellerKitDocHint;

  /// No description provided for @sellerKitLiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv ketyapti'**
  String get sellerKitLiveTitle;

  /// No description provided for @sellerKitLiveLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz xonada sizni kutmoqda'**
  String get sellerKitLiveLead;

  /// No description provided for @sellerMeritsAchTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kasbiy yutuqlar'**
  String get sellerMeritsAchTitle;

  /// No description provided for @sellerMeritsAchFilterLabel.
  ///
  /// In uz, this message translates to:
  /// **'Yutuqlar holati bo\'yicha'**
  String get sellerMeritsAchFilterLabel;

  /// No description provided for @sellerMeritsAchLiveAi.
  ///
  /// In uz, this message translates to:
  /// **'Yutuq hujjatlarini dastur tekshirib bo\'ldi.'**
  String get sellerMeritsAchLiveAi;

  /// No description provided for @sellerMeritsAchLiveReviewed.
  ///
  /// In uz, this message translates to:
  /// **'Yutuqingiz bo\'yicha qaror chiqdi.'**
  String get sellerMeritsAchLiveReviewed;

  /// No description provided for @sellerMeritsAchLiveChat.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvchi yutuq bo\'yicha chat ochdi.'**
  String get sellerMeritsAchLiveChat;

  /// No description provided for @sellerMeritsPublicText.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar ko\'radigan matn'**
  String get sellerMeritsPublicText;

  /// No description provided for @sellerMeritsYourText.
  ///
  /// In uz, this message translates to:
  /// **'Sizning izohingiz'**
  String get sellerMeritsYourText;

  /// No description provided for @sellerMeritsFilesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yuklangan hujjatlar'**
  String get sellerMeritsFilesTitle;

  /// No description provided for @sellerMeritsSentOn.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi: {date}'**
  String sellerMeritsSentOn(String date);

  /// No description provided for @sellerMeritsDecidedOn.
  ///
  /// In uz, this message translates to:
  /// **'Qaror: {date}'**
  String sellerMeritsDecidedOn(String date);

  /// No description provided for @sellerMeritsAchFormLead.
  ///
  /// In uz, this message translates to:
  /// **'Tergov yoki sud bosqichida erishgan natijangizni qo\'shing.'**
  String get sellerMeritsAchFormLead;

  /// No description provided for @sellerMeritsAchEditLead.
  ///
  /// In uz, this message translates to:
  /// **'Yangi versiya tekshiruvga yuboriladi. Qaror chiqquncha oldingisi ko\'rinib turadi.'**
  String get sellerMeritsAchEditLead;

  /// No description provided for @sellerMeritsAchPromise.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan yutuq profilingizda shaxsiy ma\'lumotlarsiz chiqadi va reytingingizni oshiradi.'**
  String get sellerMeritsAchPromise;

  /// No description provided for @sellerMeritsAchCheck.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni avval dastur tekshiradi, keyin Tezkor Himoya operatori qaror qiladi.'**
  String get sellerMeritsAchCheck;

  /// No description provided for @sellerMeritsAchWhereWhen.
  ///
  /// In uz, this message translates to:
  /// **'Soha va sana'**
  String get sellerMeritsAchWhereWhen;

  /// No description provided for @sellerMeritsAchStory.
  ///
  /// In uz, this message translates to:
  /// **'Natija haqida'**
  String get sellerMeritsAchStory;

  /// No description provided for @sellerMeritsDescLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get sellerMeritsDescLabel;

  /// No description provided for @sellerMeritsDescLeft.
  ///
  /// In uz, this message translates to:
  /// **'Yana kamida {n} ta belgi'**
  String sellerMeritsDescLeft(int n);

  /// No description provided for @sellerMeritsDescCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} / {max}'**
  String sellerMeritsDescCount(int n, int max);

  /// No description provided for @sellerMeritsCategoryLoading.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxat yuklanmoqda'**
  String get sellerMeritsCategoryLoading;

  /// No description provided for @sellerMeritsCategoryFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatni yuklab bo\'lmadi.'**
  String get sellerMeritsCategoryFailed;

  /// No description provided for @sellerMeritsAddFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl qo\'shish'**
  String get sellerMeritsAddFile;

  /// No description provided for @sellerMeritsFilesRange.
  ///
  /// In uz, this message translates to:
  /// **'{min}–{max} ta fayl'**
  String sellerMeritsFilesRange(int min, int max);

  /// No description provided for @sellerMeritsFileUploading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda · {percent}%'**
  String sellerMeritsFileUploading(int percent);

  /// No description provided for @sellerMeritsFileDone.
  ///
  /// In uz, this message translates to:
  /// **'Yuklandi'**
  String get sellerMeritsFileDone;

  /// No description provided for @sellerMeritsRemoveFile.
  ///
  /// In uz, this message translates to:
  /// **'Faylni olib tashlash'**
  String get sellerMeritsRemoveFile;

  /// No description provided for @sellerMeritsSectionDone.
  ///
  /// In uz, this message translates to:
  /// **'Bu qism tayyor'**
  String get sellerMeritsSectionDone;

  /// No description provided for @sellerMeritsExpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish tajribasi'**
  String get sellerMeritsExpTitle;

  /// No description provided for @sellerMeritsExpLead.
  ///
  /// In uz, this message translates to:
  /// **'Har bir ish joyini alohida qo\'shing. Tezkor Himoya har bir yozuvni tekshiradi.'**
  String get sellerMeritsExpLead;

  /// No description provided for @sellerMeritsExpFilterLabel.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba turi bo\'yicha'**
  String get sellerMeritsExpFilterLabel;

  /// No description provided for @sellerMeritsExpCategorySection.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik faoliyati'**
  String get sellerMeritsExpCategorySection;

  /// No description provided for @sellerMeritsExpCategoryNote.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat sohasi bo\'yicha tajriba. Tasdiqlangani reytingga ta\'sir qiladi.'**
  String get sellerMeritsExpCategoryNote;

  /// No description provided for @sellerMeritsExpPreSection.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlikdan oldingi faoliyat'**
  String get sellerMeritsExpPreSection;

  /// No description provided for @sellerMeritsExpPreNote.
  ///
  /// In uz, this message translates to:
  /// **'Davlat idorasi yoki kompaniyadagi ish joylaringiz. Ular advokatlik tajribasiga qo\'shilmaydi.'**
  String get sellerMeritsExpPreNote;

  /// No description provided for @sellerMeritsExpLiveReviewed.
  ///
  /// In uz, this message translates to:
  /// **'Tajribangiz bo\'yicha qaror chiqdi.'**
  String get sellerMeritsExpLiveReviewed;

  /// No description provided for @sellerMeritsExpLiveChat.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvchi tajriba bo\'yicha chat ochdi.'**
  String get sellerMeritsExpLiveChat;

  /// No description provided for @sellerMeritsRevisions.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta tahrir'**
  String sellerMeritsRevisions(int n);

  /// No description provided for @sellerMeritsExpPendingKeeps.
  ///
  /// In uz, this message translates to:
  /// **'Yangi tahrir tekshirilguncha avvalgi tasdiqlangan ma\'lumot amal qiladi.'**
  String get sellerMeritsExpPendingKeeps;

  /// No description provided for @sellerMeritsKindTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi tajribani qo\'shasiz?'**
  String get sellerMeritsKindTitle;

  /// No description provided for @sellerMeritsKindLead.
  ///
  /// In uz, this message translates to:
  /// **'Ikkala turni ham Tezkor Himoya tekshiradi.'**
  String get sellerMeritsKindLead;

  /// No description provided for @sellerMeritsKindCategoryText.
  ///
  /// In uz, this message translates to:
  /// **'Advokat sifatidagi ish joyingiz va lavozimlaringiz.'**
  String get sellerMeritsKindCategoryText;

  /// No description provided for @sellerMeritsKindPreText.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bo\'lishdan oldingi tashkilot va lavozimlar.'**
  String get sellerMeritsKindPreText;

  /// No description provided for @sellerMeritsPreFormLead.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvni Tezkor Himoya tekshiradi. Hujjatlar ommaga chiqmaydi.'**
  String get sellerMeritsPreFormLead;

  /// No description provided for @sellerMeritsExpArea.
  ///
  /// In uz, this message translates to:
  /// **'Soha'**
  String get sellerMeritsExpArea;

  /// No description provided for @sellerMeritsSubsN.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta yo\'nalish'**
  String sellerMeritsSubsN(int n);

  /// No description provided for @sellerMeritsExpWork.
  ///
  /// In uz, this message translates to:
  /// **'Ish joyi va lavozimlar'**
  String get sellerMeritsExpWork;

  /// No description provided for @sellerMeritsPreWork.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot va lavozimlar'**
  String get sellerMeritsPreWork;

  /// No description provided for @sellerMeritsPeriodNow.
  ///
  /// In uz, this message translates to:
  /// **'Hozir ishlayman'**
  String get sellerMeritsPeriodNow;

  /// No description provided for @sellerMeritsPeriodEnded.
  ///
  /// In uz, this message translates to:
  /// **'Ish tugagan'**
  String get sellerMeritsPeriodEnded;

  /// No description provided for @sellerMeritsStillHere.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgacha davom etmoqda'**
  String get sellerMeritsStillHere;

  /// No description provided for @sellerMeritsDutiesOptional.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar (ixtiyoriy)'**
  String get sellerMeritsDutiesOptional;

  /// No description provided for @sellerMeritsRemovePosition.
  ///
  /// In uz, this message translates to:
  /// **'{n}-lavozimni olib tashlash'**
  String sellerMeritsRemovePosition(int n);

  /// No description provided for @sellerMeritsDurLess.
  ///
  /// In uz, this message translates to:
  /// **'1 oydan kam'**
  String get sellerMeritsDurLess;

  /// No description provided for @sellerMeritsParallelNote.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa joyda bir vaqtda ishlagan bo\'lsangiz, uni alohida yozuv qilib qo\'shing. Ustma-ust davrlar ikki marta hisoblanmaydi.'**
  String get sellerMeritsParallelNote;

  /// No description provided for @sellerMeritsPreParallelNote.
  ///
  /// In uz, this message translates to:
  /// **'Har bir tashkilot uchun alohida yozuv qo\'shing. Ustma-ust davrlarni tizim o\'zi birlashtiradi.'**
  String get sellerMeritsPreParallelNote;

  /// No description provided for @sellerMeritsExpStory.
  ///
  /// In uz, this message translates to:
  /// **'Tajriba mazmuni'**
  String get sellerMeritsExpStory;

  /// No description provided for @sellerMeritsExpStoryHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu ish joyida nima qilganingizni qisqa yozing.'**
  String get sellerMeritsExpStoryHint;

  /// No description provided for @sellerMeritsPreStoryHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu tashkilotdagi faoliyatingiz haqida qisqa yozing.'**
  String get sellerMeritsPreStoryHint;

  /// No description provided for @sellerMeritsExpFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy emas. Mehnat daftarchasi, buyruq yoki ma\'lumotnoma bo\'lsa, yuklang.'**
  String get sellerMeritsExpFilesHint;

  /// No description provided for @sellerMeritsWhyCheck.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya hujjatni ish joyi va sanalar bilan solishtiradi.'**
  String get sellerMeritsWhyCheck;

  /// No description provided for @sellerMeritsWhyPrivate.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarni faqat siz va tekshiruvchi ko\'radi.'**
  String get sellerMeritsWhyPrivate;

  /// No description provided for @sellerMeritsWhyGain.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba profilingizga ishonchni oshiradi.'**
  String get sellerMeritsWhyGain;

  /// No description provided for @sellerMeritsEmptyHint.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish uchun pastdagi tugmani bosing.'**
  String get sellerMeritsEmptyHint;

  /// No description provided for @sellerMeritsExpWorkHint.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilotni va undagi har bir lavozimingizni sanalari bilan yozing.'**
  String get sellerMeritsExpWorkHint;

  /// No description provided for @sellerMeritsPreWorkHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir tashkilotda bir nechta lavozim bo\'lsa, hammasini qo\'shing.'**
  String get sellerMeritsPreWorkHint;

  /// No description provided for @sellerMeritsExpDescHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: 2018 yildan oilaviy nizolar bo\'yicha sudlarda mijozlar vakili bo\'lganman.'**
  String get sellerMeritsExpDescHint;

  /// No description provided for @sellerMeritsAchDescHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: apellyatsiyada ayblov yengillashdi, jazo shartli bo\'ldi.'**
  String get sellerMeritsAchDescHint;

  /// No description provided for @sellerMeritsPreDescHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: prokuraturada fuqarolik ishlari bo\'yicha nazorat bilan shug\'ullanganman.'**
  String get sellerMeritsPreDescHint;

  /// No description provided for @sellerOrdersCase.
  ///
  /// In uz, this message translates to:
  /// **'ISH'**
  String get sellerOrdersCase;

  /// No description provided for @sellerOrdersStepAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul'**
  String get sellerOrdersStepAccept;

  /// No description provided for @sellerOrdersStepStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get sellerOrdersStepStart;

  /// No description provided for @sellerOrdersStepWork.
  ///
  /// In uz, this message translates to:
  /// **'Bajarish'**
  String get sellerOrdersStepWork;

  /// No description provided for @sellerOrdersStepDeliver.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish'**
  String get sellerOrdersStepDeliver;

  /// No description provided for @sellerOrdersStepOf.
  ///
  /// In uz, this message translates to:
  /// **'{step}/4 · {label}'**
  String sellerOrdersStepOf(int step, String label);

  /// No description provided for @sellerOrdersNewEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma yo\'q'**
  String get sellerOrdersNewEmptyTitle;

  /// No description provided for @sellerOrdersNewEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz buyurtma bersa, shu yerda ko\'rinadi. Xizmatlaringiz mijozlarga ko\'rinib turganini tekshiring.'**
  String get sellerOrdersNewEmptyText;

  /// No description provided for @sellerOrdersNewEmptyCta.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarimni ochish'**
  String get sellerOrdersNewEmptyCta;

  /// No description provided for @sellerOrdersActiveEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozir faol buyurtma yo\'q'**
  String get sellerOrdersActiveEmpty;

  /// No description provided for @sellerOrdersDoneEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtma hali yo\'q'**
  String get sellerOrdersDoneEmpty;

  /// No description provided for @sellerOrdersStartTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni boshlang'**
  String get sellerOrdersStartTitle;

  /// No description provided for @sellerOrdersStartText.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish muddati boshlaganingizdan hisoblanadi'**
  String get sellerOrdersStartText;

  /// No description provided for @sellerOrdersPausedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish to\'xtatilgan'**
  String get sellerOrdersPausedTitle;

  /// No description provided for @sellerOrdersPausedText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz javobi kutilmoqda'**
  String get sellerOrdersPausedText;

  /// No description provided for @sellerOrdersDeliveredTitle.
  ///
  /// In uz, this message translates to:
  /// **'Natija topshirildi'**
  String get sellerOrdersDeliveredTitle;

  /// No description provided for @sellerOrdersCreatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berildi: {date}'**
  String sellerOrdersCreatedAt(String date);

  /// No description provided for @sellerOrdersRowDetails.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma tafsilotlari'**
  String get sellerOrdersRowDetails;

  /// No description provided for @sellerOrdersRowQuestion.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz savoli'**
  String get sellerOrdersRowQuestion;

  /// No description provided for @sellerOrdersRowHistory.
  ///
  /// In uz, this message translates to:
  /// **'Jarayon tarixi'**
  String get sellerOrdersRowHistory;

  /// No description provided for @sellerOrdersDeliverAction.
  ///
  /// In uz, this message translates to:
  /// **'Natijani topshirish'**
  String get sellerOrdersDeliverAction;

  /// No description provided for @sellerOrdersHistoryCreated.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berildi'**
  String get sellerOrdersHistoryCreated;

  /// No description provided for @sellerOrdersHistoryStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get sellerOrdersHistoryStarted;

  /// No description provided for @sellerOrdersHistoryLater.
  ///
  /// In uz, this message translates to:
  /// **'Natijani topshirgach yakunlanadi'**
  String get sellerOrdersHistoryLater;

  /// No description provided for @sellerOrdersDeclinedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Siz bu buyurtmani rad etdingiz'**
  String get sellerOrdersDeclinedTitle;

  /// No description provided for @sellerOrdersDeclinedText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa mutaxassisga beriladi.'**
  String get sellerOrdersDeclinedText;

  /// No description provided for @sellerOrdersChatReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yopilgan. Chatni faqat o\'qish mumkin'**
  String get sellerOrdersChatReadOnly;

  /// No description provided for @sellerOrdersReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get sellerOrdersReason;

  /// No description provided for @sellerOrdersOptional.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get sellerOrdersOptional;

  /// No description provided for @sellerOrdersAnswerAssignHint.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt tugasa, buyurtma boshqa mutaxassisga o\'tadi'**
  String get sellerOrdersAnswerAssignHint;

  /// No description provided for @sellerOrdersAnswerOfferHint.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassis ham qabul qilishi mumkin'**
  String get sellerOrdersAnswerOfferHint;

  /// No description provided for @sellerOrdersReassignedHint.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassisdan o\'tkazildi. Avvalgi chat ko\'rinmaydi, qabul qilsangiz yangi chat ochiladi'**
  String get sellerOrdersReassignedHint;

  /// No description provided for @sellerOrdersBusinessDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} ish kuni'**
  String sellerOrdersBusinessDays(int n);

  /// No description provided for @sellerOrdersWeekendNote.
  ///
  /// In uz, this message translates to:
  /// **'Shanba va yakshanba hisoblanmaydi'**
  String get sellerOrdersWeekendNote;

  /// No description provided for @sellerOrdersPausedLeft.
  ///
  /// In uz, this message translates to:
  /// **'Qolgan vaqt: {time}. Bekor qilish so\'rovi ko\'rib chiqilguncha vaqt hisoblanmaydi.'**
  String sellerOrdersPausedLeft(String time);

  /// No description provided for @sellerOrdersOverdueTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muddat o\'tib ketdi'**
  String get sellerOrdersOverdueTitle;

  /// No description provided for @sellerOrdersOverdueDays.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun kechikmoqda'**
  String sellerOrdersOverdueDays(int n);

  /// No description provided for @sellerOrdersOverdueHours.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat kechikmoqda'**
  String sellerOrdersOverdueHours(int n);

  /// No description provided for @sellerOrdersReworkTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish qayta ochildi'**
  String get sellerOrdersReworkTitle;

  /// No description provided for @sellerOrdersReworkTitleN.
  ///
  /// In uz, this message translates to:
  /// **'Ish qayta ochildi · {n}-marta'**
  String sellerOrdersReworkTitleN(int n);

  /// No description provided for @sellerOrdersReworkDue.
  ///
  /// In uz, this message translates to:
  /// **'Qayta bajarish muddati: {date}'**
  String sellerOrdersReworkDue(String date);

  /// No description provided for @sellerOrdersReworkOver.
  ///
  /// In uz, this message translates to:
  /// **'Qayta bajarish muddati o\'tdi'**
  String get sellerOrdersReworkOver;

  /// No description provided for @sellerOrdersReworkText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz shikoyati asosli deb topildi. Ish «Bajarilgan»dan «Jarayonda»ga qaytdi. Kamchiliklarni tuzatib, natijani qayta topshiring.'**
  String get sellerOrdersReworkText;

  /// No description provided for @sellerOrdersReworkNote.
  ///
  /// In uz, this message translates to:
  /// **'Call-markaz izohi'**
  String get sellerOrdersReworkNote;

  /// No description provided for @sellerOrdersReworkDecided.
  ///
  /// In uz, this message translates to:
  /// **'Qaror: {date}'**
  String sellerOrdersReworkDecided(String date);

  /// No description provided for @sellerOrdersRatingWindowText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz baholashi uchun qolgan vaqt.'**
  String get sellerOrdersRatingWindowText;

  /// No description provided for @sellerOrdersSlaTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bilan bog\'laning'**
  String get sellerOrdersSlaTitle;

  /// No description provided for @sellerOrdersSlaLeftClock.
  ///
  /// In uz, this message translates to:
  /// **'{time} qoldi'**
  String sellerOrdersSlaLeftClock(String time);

  /// No description provided for @sellerOrdersSlaLeftHours.
  ///
  /// In uz, this message translates to:
  /// **'{h} soat {m} daqiqa qoldi'**
  String sellerOrdersSlaLeftHours(int h, int m);

  /// No description provided for @sellerOrdersSlaLate.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish muddati o\'tdi'**
  String get sellerOrdersSlaLate;

  /// No description provided for @sellerOrdersSlaHint.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish bu buyurtma chatidagi birinchi xabar, fayl yoki qo\'ng\'iroq'**
  String get sellerOrdersSlaHint;

  /// No description provided for @sellerOrdersSlaDone.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'landingiz: {time} · {channel}'**
  String sellerOrdersSlaDone(String time, String channel);

  /// No description provided for @sellerOrdersSlaDoneAt.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'landingiz: {time}'**
  String sellerOrdersSlaDoneAt(String time);

  /// No description provided for @sellerOrdersSlaChannelChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get sellerOrdersSlaChannelChat;

  /// No description provided for @sellerOrdersSlaChannelFile.
  ///
  /// In uz, this message translates to:
  /// **'Chatda fayl'**
  String get sellerOrdersSlaChannelFile;

  /// No description provided for @sellerOrdersSlaChannelAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get sellerOrdersSlaChannelAudio;

  /// No description provided for @sellerOrdersSlaChannelVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video qo\'ng\'iroq'**
  String get sellerOrdersSlaChannelVideo;

  /// No description provided for @sellerOrdersCallAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio'**
  String get sellerOrdersCallAudio;

  /// No description provided for @sellerOrdersCallVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get sellerOrdersCallVideo;

  /// No description provided for @sellerOrdersCallAudioHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga audio qo\'ng\'iroq'**
  String get sellerOrdersCallAudioHint;

  /// No description provided for @sellerOrdersCallVideoHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga video qo\'ng\'iroq'**
  String get sellerOrdersCallVideoHint;

  /// No description provided for @sellerOrdersCallFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni boshlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerOrdersCallFailed;

  /// No description provided for @sellerOrdersCallRefused.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmada qo\'ng\'iroq qilib bo\'lmaydi. Chatga yozing.'**
  String get sellerOrdersCallRefused;

  /// No description provided for @sellerOrdersCallEndTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi qo\'ng\'iroq tugaydi'**
  String get sellerOrdersCallEndTitle;

  /// No description provided for @sellerOrdersCallEndText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa qo\'ng\'iroq davom etmoqda. Yangisini boshlasangiz, u tugatiladi.'**
  String get sellerOrdersCallEndText;

  /// No description provided for @sellerOrdersCallEndConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qo\'ng\'iroq'**
  String get sellerOrdersCallEndConfirm;

  /// No description provided for @sellerOrdersReassignTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qayta biriktirish tarixi'**
  String get sellerOrdersReassignTitle;

  /// No description provided for @sellerOrdersReassignCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} marta'**
  String sellerOrdersReassignCount(int n);

  /// No description provided for @sellerOrdersReassignBy.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassisni {who} almashtirdi'**
  String sellerOrdersReassignBy(String who);

  /// No description provided for @sellerOrdersReassignCallCenter.
  ///
  /// In uz, this message translates to:
  /// **'call-markaz'**
  String get sellerOrdersReassignCallCenter;

  /// No description provided for @sellerOrdersReassignReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab: {text}'**
  String sellerOrdersReassignReason(String text);

  /// No description provided for @sellerOrdersReassignFrom.
  ///
  /// In uz, this message translates to:
  /// **'Avvalgi: {name}'**
  String sellerOrdersReassignFrom(String name);

  /// No description provided for @sellerOrdersReassignTo.
  ///
  /// In uz, this message translates to:
  /// **'Yangi: {name}'**
  String sellerOrdersReassignTo(String name);

  /// No description provided for @sellerOrdersReassignAcceptedAt.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi: {date}'**
  String sellerOrdersReassignAcceptedAt(String date);

  /// No description provided for @sellerOrdersReassignDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati: {date}'**
  String sellerOrdersReassignDeadline(String date);

  /// No description provided for @sellerOrdersReassignAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get sellerOrdersReassignAccepted;

  /// No description provided for @sellerOrdersReassignWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Javob kutilmoqda'**
  String get sellerOrdersReassignWaiting;

  /// No description provided for @sellerOrdersReassignDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get sellerOrdersReassignDeclined;

  /// No description provided for @sellerOrdersReassignExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati tugadi'**
  String get sellerOrdersReassignExpired;

  /// No description provided for @sellerOrdersReassignCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get sellerOrdersReassignCancelled;

  /// No description provided for @sellerOrdersReassignOther.
  ///
  /// In uz, this message translates to:
  /// **'Holat yangilandi'**
  String get sellerOrdersReassignOther;

  /// No description provided for @sellerOrdersRulesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi qoidalari'**
  String get sellerOrdersRulesTitle;

  /// No description provided for @sellerOrdersRulesLead.
  ///
  /// In uz, this message translates to:
  /// **'Siz xizmatni shu qoidalar asosida bajarasiz.'**
  String get sellerOrdersRulesLead;

  /// No description provided for @sellerOrdersRulesCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta qoida'**
  String sellerOrdersRulesCount(int n);

  /// No description provided for @sellerOrdersRuleUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Qoida'**
  String get sellerOrdersRuleUntitled;

  /// No description provided for @sellerOrdersRuleAcceptedAt.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilingan: {date}'**
  String sellerOrdersRuleAcceptedAt(String date);

  /// No description provided for @sellerOrdersRulesMore.
  ///
  /// In uz, this message translates to:
  /// **'Yana {n} ta qoidani ko\'rsatish'**
  String sellerOrdersRulesMore(int n);

  /// No description provided for @sellerOrdersRulesLess.
  ///
  /// In uz, this message translates to:
  /// **'Qisqartirish'**
  String get sellerOrdersRulesLess;

  /// No description provided for @sellerOrdersDocTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma hujjati'**
  String get sellerOrdersDocTitle;

  /// No description provided for @sellerOrdersDocRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy'**
  String get sellerOrdersDocRequired;

  /// No description provided for @sellerOrdersDocOptional.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get sellerOrdersDocOptional;

  /// No description provided for @sellerOrdersDocLeadCatalog.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat Tezkor Himoya shabloni asosida tayyorlanadi. Tayyor hujjat chatda yoki natijada bo\'ladi.'**
  String get sellerOrdersDocLeadCatalog;

  /// No description provided for @sellerOrdersDocLeadEditor.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat Word (DOCX) shaklida muharrirda tayyorlanadi.'**
  String get sellerOrdersDocLeadEditor;

  /// No description provided for @sellerOrdersDocLeadChat.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat fayli buyurtma chatida almashinadi.'**
  String get sellerOrdersDocLeadChat;

  /// No description provided for @sellerOrdersDocOpen.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni ochish'**
  String get sellerOrdersDocOpen;

  /// No description provided for @sellerOrdersDocWeb.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat veb-saytda tayyorlanadi'**
  String get sellerOrdersDocWeb;

  /// No description provided for @sellerOrdersStartPreview.
  ///
  /// In uz, this message translates to:
  /// **'Hozir boshlasangiz, {date} gacha'**
  String sellerOrdersStartPreview(String date);

  /// No description provided for @sellerOrdersSeesClientTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga: «{title}»'**
  String sellerOrdersSeesClientTitle(String title);

  /// No description provided for @sellerOrdersSeesYes.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga ko\'rinadi'**
  String get sellerOrdersSeesYes;

  /// No description provided for @sellerOrdersSeesNo.
  ///
  /// In uz, this message translates to:
  /// **'Faqat siz ko\'rasiz'**
  String get sellerOrdersSeesNo;

  /// No description provided for @sellerOrdersCommChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get sellerOrdersCommChat;

  /// No description provided for @sellerOrdersPreparingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get sellerOrdersPreparingTitle;

  /// No description provided for @sellerOrdersPreparingText.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangach ishni boshlaysiz'**
  String get sellerOrdersPreparingText;

  /// No description provided for @sellerOrdersCallNotYet.
  ///
  /// In uz, this message translates to:
  /// **'Audio va video qo\'ng\'iroq buyurtma tasdiqlangach ochiladi'**
  String get sellerOrdersCallNotYet;

  /// No description provided for @sellerProfileV3PublicView.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar sizni qanday ko\'radi'**
  String get sellerProfileV3PublicView;

  /// No description provided for @sellerProfileV3VerifyProgress.
  ///
  /// In uz, this message translates to:
  /// **'{total} ta qadamdan {done} tasi bajarildi'**
  String sellerProfileV3VerifyProgress(int done, int total);

  /// No description provided for @sellerProfileV3VerifyRequestText.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya profilingizni tekshiradi va tasdiq belgisini beradi'**
  String get sellerProfileV3VerifyRequestText;

  /// No description provided for @sellerProfileV3VerifyAskTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlash so\'raysizmi?'**
  String get sellerProfileV3VerifyAskTitle;

  /// No description provided for @sellerProfileV3VerifyAskConfirm.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborish'**
  String get sellerProfileV3VerifyAskConfirm;

  /// No description provided for @sellerProfileV3ScheduleOff.
  ///
  /// In uz, this message translates to:
  /// **'Ish kunlari belgilanmagan'**
  String get sellerProfileV3ScheduleOff;

  /// No description provided for @sellerProfileV3EditMain.
  ///
  /// In uz, this message translates to:
  /// **'Asosiy'**
  String get sellerProfileV3EditMain;

  /// No description provided for @sellerProfileV3FieldName.
  ///
  /// In uz, this message translates to:
  /// **'Ism va familiya'**
  String get sellerProfileV3FieldName;

  /// No description provided for @sellerProfileV3FieldEducation.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumoti'**
  String get sellerProfileV3FieldEducation;

  /// No description provided for @sellerProfileV3NameRequired.
  ///
  /// In uz, this message translates to:
  /// **'Ism va familiyani kiriting'**
  String get sellerProfileV3NameRequired;

  /// No description provided for @sellerProfileV3AdvocacyFromLicense.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma bo\'yicha hisoblanadi'**
  String get sellerProfileV3AdvocacyFromLicense;

  /// No description provided for @sellerProfileV3StructureKind.
  ///
  /// In uz, this message translates to:
  /// **'Tuzilma turi'**
  String get sellerProfileV3StructureKind;

  /// No description provided for @sellerProfileV3EditBio.
  ///
  /// In uz, this message translates to:
  /// **'O\'zim haqimda'**
  String get sellerProfileV3EditBio;

  /// No description provided for @sellerProfileV3BioNoContacts.
  ///
  /// In uz, this message translates to:
  /// **'Telefon raqam, havola va manzil yozilmaydi.'**
  String get sellerProfileV3BioNoContacts;

  /// No description provided for @sellerProfileV3EditCases.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar soni'**
  String get sellerProfileV3EditCases;

  /// No description provided for @sellerProfileV3CasesTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami ishlar'**
  String get sellerProfileV3CasesTotal;

  /// No description provided for @sellerProfileV3CasesWon.
  ///
  /// In uz, this message translates to:
  /// **'To\'liq yutilgan'**
  String get sellerProfileV3CasesWon;

  /// No description provided for @sellerProfileV3CasesPartial.
  ///
  /// In uz, this message translates to:
  /// **'Qisman yutilgan'**
  String get sellerProfileV3CasesPartial;

  /// No description provided for @sellerProfileV3CasesHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar profilingizda ko\'radi.'**
  String get sellerProfileV3CasesHint;

  /// No description provided for @sellerProfileV3AreasAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get sellerProfileV3AreasAdd;

  /// No description provided for @sellerProfileV3AreasEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish tanlanmagan. Mijozlar mutaxassisni yo\'nalish bo\'yicha qidiradi.'**
  String get sellerProfileV3AreasEmpty;

  /// No description provided for @sellerProfileV3AreasAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini tanlash'**
  String get sellerProfileV3AreasAll;

  /// No description provided for @sellerProfileV3RegionField.
  ///
  /// In uz, this message translates to:
  /// **'Viloyat'**
  String get sellerProfileV3RegionField;

  /// No description provided for @sellerProfileV3AccountSaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Kasbiy ma\'lumotlar saqlandi, ism, email yoki rasm esa saqlanmadi. Qayta urinib ko\'ring.'**
  String get sellerProfileV3AccountSaveFailed;

  /// No description provided for @sellerProfileV3AvailDefault.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha standart jadval. O\'zgartirib saqlasangiz, mijozlarga va javob muddatlariga shu jadval qo\'llanadi.'**
  String get sellerProfileV3AvailDefault;

  /// No description provided for @sellerProfileV3DeadlinesHint.
  ///
  /// In uz, this message translates to:
  /// **'Muddatlar faqat ish vaqtingizda hisoblanadi.'**
  String get sellerProfileV3DeadlinesHint;

  /// No description provided for @sellerProfileV3TimeStart.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlanishi'**
  String get sellerProfileV3TimeStart;

  /// No description provided for @sellerProfileV3TimeEnd.
  ///
  /// In uz, this message translates to:
  /// **'Ish tugashi'**
  String get sellerProfileV3TimeEnd;

  /// No description provided for @sellerProfileV3TimeOrder.
  ///
  /// In uz, this message translates to:
  /// **'Tugash vaqti boshlanishdan keyin bo\'lsin'**
  String get sellerProfileV3TimeOrder;

  /// No description provided for @sellerProfileV3DlManualText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz sizni o\'zi tanlagan buyurtma'**
  String get sellerProfileV3DlManualText;

  /// No description provided for @sellerProfileV3DlSosText.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam so\'rovi'**
  String get sellerProfileV3DlSosText;

  /// No description provided for @sellerProfileV3DeadlineCustom.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa qiymat, daqiqa'**
  String get sellerProfileV3DeadlineCustom;

  /// No description provided for @sellerProfileV3LicApprovedText.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlik stajingiz profilingizda ko\'rinadi'**
  String get sellerProfileV3LicApprovedText;

  /// No description provided for @sellerProfileV3ReviewPendingText.
  ///
  /// In uz, this message translates to:
  /// **'Natija chiqqach xabar beramiz'**
  String get sellerProfileV3ReviewPendingText;

  /// No description provided for @sellerProfileV3LicChangesText.
  ///
  /// In uz, this message translates to:
  /// **'Izohni o\'qing va guvohnomani qayta yuboring'**
  String get sellerProfileV3LicChangesText;

  /// No description provided for @sellerProfileV3LicRejectedText.
  ///
  /// In uz, this message translates to:
  /// **'Sababni o\'qing va yangi guvohnoma yuboring'**
  String get sellerProfileV3LicRejectedText;

  /// No description provided for @sellerProfileV3LicNotSubmittedText.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnomani yuklang. Tasdiqlangach, tajribangiz profilingizda ko\'rinadi'**
  String get sellerProfileV3LicNotSubmittedText;

  /// No description provided for @sellerProfileV3OperatorNote.
  ///
  /// In uz, this message translates to:
  /// **'Operator izohi'**
  String get sellerProfileV3OperatorNote;

  /// No description provided for @sellerProfileV3YearsMonths.
  ///
  /// In uz, this message translates to:
  /// **'{years} yil {months} oy'**
  String sellerProfileV3YearsMonths(int years, int months);

  /// No description provided for @sellerProfileV3Years.
  ///
  /// In uz, this message translates to:
  /// **'{years} yil'**
  String sellerProfileV3Years(int years);

  /// No description provided for @sellerProfileV3Months.
  ///
  /// In uz, this message translates to:
  /// **'{months} oy'**
  String sellerProfileV3Months(int months);

  /// No description provided for @sellerProfileV3PeriodsN.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta davr'**
  String sellerProfileV3PeriodsN(int n);

  /// No description provided for @sellerProfileV3PickDate.
  ///
  /// In uz, this message translates to:
  /// **'Sanani tanlang'**
  String get sellerProfileV3PickDate;

  /// No description provided for @sellerProfileV3FilterReturned.
  ///
  /// In uz, this message translates to:
  /// **'Qaytarilgan'**
  String get sellerProfileV3FilterReturned;

  /// No description provided for @sellerProfileV3AchApprovedText.
  ///
  /// In uz, this message translates to:
  /// **'Profilingizda ko\'rinadi'**
  String get sellerProfileV3AchApprovedText;

  /// No description provided for @sellerProfileV3ReviewSteps.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruv bosqichlari'**
  String get sellerProfileV3ReviewSteps;

  /// No description provided for @sellerProfileV3ChangesText.
  ///
  /// In uz, this message translates to:
  /// **'Izohni o\'qing, tuzatib qayta yuboring'**
  String get sellerProfileV3ChangesText;

  /// No description provided for @sellerProfileV3RejectedText.
  ///
  /// In uz, this message translates to:
  /// **'Bu yozuv qabul qilinmadi'**
  String get sellerProfileV3RejectedText;

  /// No description provided for @sellerProfileV3ExpCancelTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvni bekor qilasizmi?'**
  String get sellerProfileV3ExpCancelTitle;

  /// No description provided for @sellerProfileV3ExpCancelText.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan tahrir o\'chadi. Avvalgi tasdiqlangan ma\'lumot o\'zgarmaydi.'**
  String get sellerProfileV3ExpCancelText;

  /// No description provided for @sellerProfileV3VerifyLead.
  ///
  /// In uz, this message translates to:
  /// **'{total} ta qadamdan {done} tasi bajarildi. Tasdiqlangach, mijozlar sizga buyurtma bera oladi.'**
  String sellerProfileV3VerifyLead(int done, int total);

  /// No description provided for @sellerProfileV3VerifyDoneLead.
  ///
  /// In uz, this message translates to:
  /// **'Hamma qadamlar bajarildi. Arizani tekshiruvga yuboring. Tezkor Himoya uni 24 soat ichida ko\'rib chiqadi.'**
  String get sellerProfileV3VerifyDoneLead;

  /// No description provided for @sellerProfileV3VerifySentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvga yuborildi'**
  String get sellerProfileV3VerifySentTitle;

  /// No description provided for @sellerProfileV3VerifySentText.
  ///
  /// In uz, this message translates to:
  /// **'24 soat ichida ko\'rib chiqamiz va xabar beramiz'**
  String get sellerProfileV3VerifySentText;

  /// No description provided for @sellerProfileV3StepIdentity.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsni tasdiqlash'**
  String get sellerProfileV3StepIdentity;

  /// No description provided for @sellerProfileV3PublicLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar profilingizni shunday ko\'radi'**
  String get sellerProfileV3PublicLead;

  /// No description provided for @sellerProfileV3PublicHiddenTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profilingiz hali mijozlarga ko\'rinmaydi'**
  String get sellerProfileV3PublicHiddenTitle;

  /// No description provided for @sellerProfileV3PublicHiddenText.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tgach u mutaxassislar ro\'yxatida chiqadi. Pastda qanday ko\'rinishini ko\'rasiz.'**
  String get sellerProfileV3PublicHiddenText;

  /// No description provided for @sellerProfileV3Minutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String sellerProfileV3Minutes(int n);

  /// No description provided for @sellerProfileV3EditPersonal.
  ///
  /// In uz, this message translates to:
  /// **'Shaxsiy ma\'lumotlar'**
  String get sellerProfileV3EditPersonal;

  /// No description provided for @sellerProfileV3FieldLastName.
  ///
  /// In uz, this message translates to:
  /// **'Familiya'**
  String get sellerProfileV3FieldLastName;

  /// No description provided for @sellerProfileV3FieldFirstName.
  ///
  /// In uz, this message translates to:
  /// **'Ism'**
  String get sellerProfileV3FieldFirstName;

  /// No description provided for @sellerProfileV3FieldMiddleName.
  ///
  /// In uz, this message translates to:
  /// **'Otasining ismi'**
  String get sellerProfileV3FieldMiddleName;

  /// No description provided for @sellerProfileV3OptionalHint.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get sellerProfileV3OptionalHint;

  /// No description provided for @sellerProfileV3LastNameRequired.
  ///
  /// In uz, this message translates to:
  /// **'Familiyani kiriting'**
  String get sellerProfileV3LastNameRequired;

  /// No description provided for @sellerProfileV3FirstNameRequired.
  ///
  /// In uz, this message translates to:
  /// **'Ismni kiriting'**
  String get sellerProfileV3FirstNameRequired;

  /// No description provided for @sellerProfileV3NameShown.
  ///
  /// In uz, this message translates to:
  /// **'Profilda: {name}'**
  String sellerProfileV3NameShown(String name);

  /// No description provided for @sellerProfileV3EmailHint.
  ///
  /// In uz, this message translates to:
  /// **'ism@mail.uz'**
  String get sellerProfileV3EmailHint;

  /// No description provided for @sellerProfileV3EmailNote.
  ///
  /// In uz, this message translates to:
  /// **'Email mijozlarga ko\'rinmaydi.'**
  String get sellerProfileV3EmailNote;

  /// No description provided for @sellerProfileV3Completeness.
  ///
  /// In uz, this message translates to:
  /// **'Profil {percent} to\'ldirilgan'**
  String sellerProfileV3Completeness(String percent);

  /// No description provided for @sellerProfileV3CompletenessDone.
  ///
  /// In uz, this message translates to:
  /// **'Profil to\'liq to\'ldirilgan'**
  String get sellerProfileV3CompletenessDone;

  /// No description provided for @sellerProfileV3CompletenessDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar sizni to\'liq ma\'lumot bilan ko\'radi.'**
  String get sellerProfileV3CompletenessDoneText;

  /// No description provided for @sellerProfileV3CompletenessMissing.
  ///
  /// In uz, this message translates to:
  /// **'To\'ldirilmagan'**
  String get sellerProfileV3CompletenessMissing;

  /// No description provided for @sellerProfileV3CompletenessGo.
  ///
  /// In uz, this message translates to:
  /// **'{item}: to\'ldirish'**
  String sellerProfileV3CompletenessGo(String item);

  /// No description provided for @sellerProfileV3ItemPhoto.
  ///
  /// In uz, this message translates to:
  /// **'Rasm'**
  String get sellerProfileV3ItemPhoto;

  /// No description provided for @sellerProfileV3ItemEmail.
  ///
  /// In uz, this message translates to:
  /// **'Email'**
  String get sellerProfileV3ItemEmail;

  /// No description provided for @sellerProfileV3ItemRegion.
  ///
  /// In uz, this message translates to:
  /// **'Viloyat'**
  String get sellerProfileV3ItemRegion;

  /// No description provided for @sellerProfileV3ItemLanguages.
  ///
  /// In uz, this message translates to:
  /// **'Tillar'**
  String get sellerProfileV3ItemLanguages;

  /// No description provided for @sellerProfileV3ItemLicense.
  ///
  /// In uz, this message translates to:
  /// **'Guvohnoma'**
  String get sellerProfileV3ItemLicense;

  /// No description provided for @sellerProfileV3ItemAreas.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalishlar'**
  String get sellerProfileV3ItemAreas;

  /// No description provided for @sellerProfileV3ItemBio.
  ///
  /// In uz, this message translates to:
  /// **'O\'zim haqimda'**
  String get sellerProfileV3ItemBio;

  /// No description provided for @sellerProfileV3Preview.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rish'**
  String get sellerProfileV3Preview;

  /// No description provided for @sellerProfileV3PreviewDraftTitle.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanmagan o\'zgarishlar bilan'**
  String get sellerProfileV3PreviewDraftTitle;

  /// No description provided for @sellerProfileV3PreviewDraftText.
  ///
  /// In uz, this message translates to:
  /// **'Saqlaganingizdan keyin mijozlar profilingizni shunday ko\'radi.'**
  String get sellerProfileV3PreviewDraftText;

  /// No description provided for @sellerProfileV3PreviewBack.
  ///
  /// In uz, this message translates to:
  /// **'Tahrirga qaytish'**
  String get sellerProfileV3PreviewBack;

  /// No description provided for @sellerProfileV3StatNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerProfileV3StatNew;

  /// No description provided for @sellerProfileV3StatReviews.
  ///
  /// In uz, this message translates to:
  /// **'Sharhlar'**
  String get sellerProfileV3StatReviews;

  /// No description provided for @sellerProfileV3StatExperience.
  ///
  /// In uz, this message translates to:
  /// **'Ish tajribasi'**
  String get sellerProfileV3StatExperience;

  /// No description provided for @sellerProfileV3StatYears.
  ///
  /// In uz, this message translates to:
  /// **'{n} yil'**
  String sellerProfileV3StatYears(int n);

  /// No description provided for @sellerProfileV3ShowcaseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar sizni shunday ko\'radi'**
  String get sellerProfileV3ShowcaseTitle;

  /// No description provided for @sellerProfileV3ShowcaseView.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rish'**
  String get sellerProfileV3ShowcaseView;

  /// No description provided for @sellerProfileV3VerifiedAdvocate.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tasdiqlagan advokat'**
  String get sellerProfileV3VerifiedAdvocate;

  /// No description provided for @sellerProfileV3VerifiedLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya tasdiqlagan yurist'**
  String get sellerProfileV3VerifiedLawyer;

  /// No description provided for @sellerProfileV3StatAchievements.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan yutuqlar'**
  String get sellerProfileV3StatAchievements;

  /// No description provided for @sellerProfileV3BioLabel.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar uchun qisqacha'**
  String get sellerProfileV3BioLabel;

  /// No description provided for @sellerProfileV3ShowcaseOrders.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta buyurtma bajarilgan'**
  String sellerProfileV3ShowcaseOrders(int count);

  /// No description provided for @sellerProfileV3ShowcaseNoOrders.
  ///
  /// In uz, this message translates to:
  /// **'Hali bajarilgan buyurtma yo\'q'**
  String get sellerProfileV3ShowcaseNoOrders;

  /// No description provided for @sellerProfileV3ShowcaseAchievements.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta yutuq tasdiqlangan'**
  String sellerProfileV3ShowcaseAchievements(int count);

  /// No description provided for @sellerServicesCfgGateTitle.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta qoida qabul qilinmagan}}'**
  String sellerServicesCfgGateTitle(int count);

  /// No description provided for @sellerServicesCfgGateText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilmaguningizcha xizmatni yoqib bo\'lmaydi.'**
  String get sellerServicesCfgGateText;

  /// No description provided for @sellerServicesCfgGateAction.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqish'**
  String get sellerServicesCfgGateAction;

  /// No description provided for @sellerServicesCfgGateError.
  ///
  /// In uz, this message translates to:
  /// **'Qoidalar holatini yuklab bo\'lmadi. Xizmatni yoqayotganda u yana tekshiriladi.'**
  String get sellerServicesCfgGateError;

  /// No description provided for @sellerServicesCfgReviewLead.
  ///
  /// In uz, this message translates to:
  /// **'Qoidalarni har bir sotuvchi o\'zi qabul qiladi. Yangi versiya chiqsa, uni qabul qilmaguningizcha xizmatlarni yoqib bo\'lmaydi.'**
  String get sellerServicesCfgReviewLead;

  /// No description provided for @sellerServicesCfgReviewDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Avval faol bo\'lgan xizmatlaringiz o\'zi tiklanadi.'**
  String get sellerServicesCfgReviewDoneText;

  /// No description provided for @sellerServicesCfgReviewDevice.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish shu qurilma nomi bilan yoziladi: {device}'**
  String sellerServicesCfgReviewDevice(String device);

  /// No description provided for @sellerServicesCfgOwnerRulesNote.
  ///
  /// In uz, this message translates to:
  /// **'A\'zo yangi xizmat qoidalarini o\'zi qabul qilishi kerak. U qabul qilmaguncha xizmatni yoqib bo\'lmaydi.'**
  String get sellerServicesCfgOwnerRulesNote;

  /// No description provided for @sellerServicesCfgSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarim ichidan qidirish'**
  String get sellerServicesCfgSearchHint;

  /// No description provided for @sellerServicesV3Title.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarim'**
  String get sellerServicesV3Title;

  /// No description provided for @sellerServicesV3Count.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta xizmat}}'**
  String sellerServicesV3Count(int count);

  /// No description provided for @sellerServicesV3VisibleCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{hech biri mijozlarga ko\'rinmaydi} other{{count} tasi mijozlarga ko\'rinadi}}'**
  String sellerServicesV3VisibleCount(int count);

  /// No description provided for @sellerServicesV3AllVisible.
  ///
  /// In uz, this message translates to:
  /// **'hammasi mijozlarga ko\'rinadi'**
  String get sellerServicesV3AllVisible;

  /// No description provided for @sellerServicesV3GroupHidden.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlarga ko\'rinmaydi'**
  String get sellerServicesV3GroupHidden;

  /// No description provided for @sellerServicesV3GroupVisible.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlarga ko\'rinadi'**
  String get sellerServicesV3GroupVisible;

  /// No description provided for @sellerServicesV3GroupPaused.
  ///
  /// In uz, this message translates to:
  /// **'Pauzada'**
  String get sellerServicesV3GroupPaused;

  /// No description provided for @sellerServicesV3EmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali xizmat qo\'shilmagan'**
  String get sellerServicesV3EmptyTitle;

  /// No description provided for @sellerServicesV3EmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar veb-kabinetda qo\'shiladi. Qo\'shilgan xizmatlaringiz shu yerda ko\'rinadi.'**
  String get sellerServicesV3EmptyText;

  /// No description provided for @sellerServicesV3SetupTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar yakunlanmagan'**
  String get sellerServicesV3SetupTitle;

  /// No description provided for @sellerServicesV3SetupText.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat sozlamalari veb-kabinetda yakunlanadi.'**
  String get sellerServicesV3SetupText;

  /// No description provided for @sellerServicesV3RulesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yangi qoidalar qabul qilinmagan'**
  String get sellerServicesV3RulesTitle;

  /// No description provided for @sellerServicesV3RulesText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilmaguningizcha xizmat mijozlarga ko\'rinmaydi.'**
  String get sellerServicesV3RulesText;

  /// No description provided for @sellerServicesV3RulesSoonText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilmasangiz, xizmat mijozlarga ko\'rinmay qolishi mumkin.'**
  String get sellerServicesV3RulesSoonText;

  /// No description provided for @sellerServicesV3RulesFix.
  ///
  /// In uz, this message translates to:
  /// **'Qoidalarni ko\'rish va qabul qilish'**
  String get sellerServicesV3RulesFix;

  /// No description provided for @sellerServicesV3InactiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nofaol'**
  String get sellerServicesV3InactiveTitle;

  /// No description provided for @sellerServicesV3Activate.
  ///
  /// In uz, this message translates to:
  /// **'Faollashtirish'**
  String get sellerServicesV3Activate;

  /// No description provided for @sellerServicesV3CatalogOffTitle.
  ///
  /// In uz, this message translates to:
  /// **'Katalogda to\'xtatilgan'**
  String get sellerServicesV3CatalogOffTitle;

  /// No description provided for @sellerServicesV3CatalogOffText.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya bu xizmatni vaqtincha to\'xtatgan. Uni tahrirlab bo\'lmaydi.'**
  String get sellerServicesV3CatalogOffText;

  /// No description provided for @sellerServicesV3UnverifiedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profil tasdiqlanmagan'**
  String get sellerServicesV3UnverifiedTitle;

  /// No description provided for @sellerServicesV3UnverifiedText.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangach, xizmat mijozlarga ko\'rinadi.'**
  String get sellerServicesV3UnverifiedText;

  /// No description provided for @sellerServicesV3OtherTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha mijozlarga ko\'rinmaydi'**
  String get sellerServicesV3OtherTitle;

  /// No description provided for @sellerServicesV3OtherText.
  ///
  /// In uz, this message translates to:
  /// **'Sababini bilish uchun yordamga yozing.'**
  String get sellerServicesV3OtherText;

  /// No description provided for @sellerServicesV3Support.
  ///
  /// In uz, this message translates to:
  /// **'Yordamga yozish'**
  String get sellerServicesV3Support;

  /// No description provided for @sellerServicesV3VerifyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Profilingiz hali tasdiqlanmagan'**
  String get sellerServicesV3VerifyTitle;

  /// No description provided for @sellerServicesV3VerifyText.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangach, xizmatlaringiz mijozlarga ko\'rinadi.'**
  String get sellerServicesV3VerifyText;

  /// No description provided for @sellerServicesV3VerifyAction.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqdan o\'tish'**
  String get sellerServicesV3VerifyAction;

  /// No description provided for @sellerServicesV3ActionPause.
  ///
  /// In uz, this message translates to:
  /// **'Pauzaga qo\'yish'**
  String get sellerServicesV3ActionPause;

  /// No description provided for @sellerServicesV3ActionHide.
  ///
  /// In uz, this message translates to:
  /// **'Nofaol qilish'**
  String get sellerServicesV3ActionHide;

  /// No description provided for @sellerServicesV3StatusActiveHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar ko\'radi va buyurtma bera oladi'**
  String get sellerServicesV3StatusActiveHint;

  /// No description provided for @sellerServicesV3StatusPausedHint.
  ///
  /// In uz, this message translates to:
  /// **'Vaqtincha yangi buyurtma kelmaydi'**
  String get sellerServicesV3StatusPausedHint;

  /// No description provided for @sellerServicesV3StatusInactiveHint.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlarga ko\'rinmaydi'**
  String get sellerServicesV3StatusInactiveHint;

  /// No description provided for @sellerServicesV3ErrRules.
  ///
  /// In uz, this message translates to:
  /// **'Avval xizmat qoidalarini qabul qiling.'**
  String get sellerServicesV3ErrRules;

  /// No description provided for @sellerServicesV3ConfigOffFailed.
  ///
  /// In uz, this message translates to:
  /// **'Holat saqlandi, lekin xizmat hali mijozlarga ko\'rinib turishi mumkin. Birozdan keyin qayta urinib ko\'ring.'**
  String get sellerServicesV3ConfigOffFailed;

  /// No description provided for @sellerServicesV3Close.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get sellerServicesV3Close;

  /// No description provided for @sellerServicesV3RulesSheetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat qoidalari'**
  String get sellerServicesV3RulesSheetTitle;

  /// No description provided for @sellerServicesV3RulesLead.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatni yoqish uchun har bir qoidani o\'qib, «Qabul qilaman» tugmasini bosing.'**
  String get sellerServicesV3RulesLead;

  /// No description provided for @sellerServicesV3RulesPending.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta qoidani qabul qilish kerak}}'**
  String sellerServicesV3RulesPending(int count);

  /// No description provided for @sellerServicesV3RulesPendingText.
  ///
  /// In uz, this message translates to:
  /// **'Har birini o\'qib chiqing. Qabul qilganingiz sana va qurilma bilan yoziladi.'**
  String get sellerServicesV3RulesPendingText;

  /// No description provided for @sellerServicesV3RulesDone.
  ///
  /// In uz, this message translates to:
  /// **'Hamma qoidalar qabul qilindi'**
  String get sellerServicesV3RulesDone;

  /// No description provided for @sellerServicesV3RulesDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Endi xizmatni yoqishingiz mumkin.'**
  String get sellerServicesV3RulesDoneText;

  /// No description provided for @sellerServicesV3RulesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha qabul qilinadigan qoida yo\'q.'**
  String get sellerServicesV3RulesEmpty;

  /// No description provided for @sellerServicesV3RuleVersion.
  ///
  /// In uz, this message translates to:
  /// **'Versiya {version}'**
  String sellerServicesV3RuleVersion(String version);

  /// No description provided for @sellerServicesV3RuleSince.
  ///
  /// In uz, this message translates to:
  /// **'{date} dan kuchda'**
  String sellerServicesV3RuleSince(String date);

  /// No description provided for @sellerServicesV3RuleFrom.
  ///
  /// In uz, this message translates to:
  /// **'{date} dan kuchga kiradi'**
  String sellerServicesV3RuleFrom(String date);

  /// No description provided for @sellerServicesV3RuleScopeService.
  ///
  /// In uz, this message translates to:
  /// **'Shu xizmat uchun'**
  String get sellerServicesV3RuleScopeService;

  /// No description provided for @sellerServicesV3RuleScopeCategory.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat toifasi uchun'**
  String get sellerServicesV3RuleScopeCategory;

  /// No description provided for @sellerServicesV3RuleScopeGlobal.
  ///
  /// In uz, this message translates to:
  /// **'Barcha xizmatlar uchun'**
  String get sellerServicesV3RuleScopeGlobal;

  /// No description provided for @sellerServicesV3RuleAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilingan'**
  String get sellerServicesV3RuleAccepted;

  /// No description provided for @sellerServicesV3RuleAcceptedAt.
  ///
  /// In uz, this message translates to:
  /// **'{date} da qabul qilingan'**
  String sellerServicesV3RuleAcceptedAt(String date);

  /// No description provided for @sellerServicesV3RuleAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilaman'**
  String get sellerServicesV3RuleAccept;

  /// No description provided for @sellerServicesV3RuleShow.
  ///
  /// In uz, this message translates to:
  /// **'Matnni ko\'rsatish'**
  String get sellerServicesV3RuleShow;

  /// No description provided for @sellerServicesV3RuleHide.
  ///
  /// In uz, this message translates to:
  /// **'Matnni yashirish'**
  String get sellerServicesV3RuleHide;

  /// No description provided for @sellerServicesV3RuleNoBody.
  ///
  /// In uz, this message translates to:
  /// **'Qoida matni berilmagan.'**
  String get sellerServicesV3RuleNoBody;

  /// No description provided for @sellerServicesV3RuleAcceptFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerServicesV3RuleAcceptFailed;

  /// No description provided for @sellerServicesV3RulesReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get sellerServicesV3RulesReady;

  /// No description provided for @sellerServicesV3SearchEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bunday xizmat topilmadi.'**
  String get sellerServicesV3SearchEmpty;

  /// No description provided for @sellerServicesV3LockTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar tasdiqdan keyin ochiladi'**
  String get sellerServicesV3LockTitle;

  /// No description provided for @sellerServicesV3LockText.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz tasdiqlangach, xizmatlaringiz shu yerda ko\'rinadi.'**
  String get sellerServicesV3LockText;

  /// No description provided for @sellerServicesV3AcceptAllTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilish'**
  String get sellerServicesV3AcceptAllTitle;

  /// No description provided for @sellerServicesV3AcceptAllOn.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtma va Tezkor so\'rovlar sizga keladi.'**
  String get sellerServicesV3AcceptAllOn;

  /// No description provided for @sellerServicesV3AcceptAllOff.
  ///
  /// In uz, this message translates to:
  /// **'Pauza yoqilgan. Yangi buyurtma va Tezkor so\'rovlar kelmaydi.'**
  String get sellerServicesV3AcceptAllOff;

  /// No description provided for @sellerServicesV3AcceptAllSavedOn.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qabul qilish yoqildi'**
  String get sellerServicesV3AcceptAllSavedOn;

  /// No description provided for @sellerServicesV3AcceptAllSavedOff.
  ///
  /// In uz, this message translates to:
  /// **'Pauza yoqildi. Yangi buyurtma kelmaydi.'**
  String get sellerServicesV3AcceptAllSavedOff;

  /// No description provided for @sellerServicesV3RulesRow.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat qoidalari'**
  String get sellerServicesV3RulesRow;

  /// No description provided for @sellerServicesV3RulesView.
  ///
  /// In uz, this message translates to:
  /// **'Qoidalarni ko\'rish'**
  String get sellerServicesV3RulesView;

  /// No description provided for @sellerServicesV3StateRules.
  ///
  /// In uz, this message translates to:
  /// **'Qoidalar qabul qilinmagan'**
  String get sellerServicesV3StateRules;

  /// No description provided for @sellerServicesV3LockRules.
  ///
  /// In uz, this message translates to:
  /// **'Faollashtirish uchun avval qoidalarni qabul qiling.'**
  String get sellerServicesV3LockRules;

  /// No description provided for @sellerServicesV3FilterEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Bu holatda xizmat yo\'q'**
  String get sellerServicesV3FilterEmpty;

  /// No description provided for @sellerServicesV3Chats.
  ///
  /// In uz, this message translates to:
  /// **'Shu xizmat bo\'yicha chatlar'**
  String get sellerServicesV3Chats;

  /// No description provided for @sellerServicesV3ChatClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get sellerServicesV3ChatClient;

  /// No description provided for @sellerStatsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Natijalarim'**
  String get sellerStatsTitle;

  /// No description provided for @sellerStatsClients.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar'**
  String get sellerStatsClients;

  /// No description provided for @sellerStatsOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get sellerStatsOrders;

  /// No description provided for @sellerStatsRating.
  ///
  /// In uz, this message translates to:
  /// **'Reyting'**
  String get sellerStatsRating;

  /// No description provided for @sellerStatsRatingNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerStatsRatingNew;

  /// No description provided for @sellerStatsClientsA11y.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar: {count}. So\'nggi 8 haftada yangi mijozlar: {added}'**
  String sellerStatsClientsA11y(String count, int added);

  /// No description provided for @sellerStatsOrdersA11y.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar: {count}. So\'nggi 8 haftada: {recent}'**
  String sellerStatsOrdersA11y(String count, int recent);

  /// No description provided for @sellerStatsRatingA11y.
  ///
  /// In uz, this message translates to:
  /// **'Reyting: {rating}. Baholar soni: {reviews}'**
  String sellerStatsRatingA11y(String rating, int reviews);

  /// No description provided for @sellerStatsRatingNewA11y.
  ///
  /// In uz, this message translates to:
  /// **'Reyting: hali baholanmagan'**
  String get sellerStatsRatingNewA11y;

  /// No description provided for @sellerStatsRatingUnknownA11y.
  ///
  /// In uz, this message translates to:
  /// **'Reyting: hozircha ma\'lumot yo\'q'**
  String get sellerStatsRatingUnknownA11y;

  /// No description provided for @sellerStatsPageClientsRecent.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi 8 haftada {count} ta yangi mijoz'**
  String sellerStatsPageClientsRecent(int count);

  /// No description provided for @sellerStatsPageOrdersRecent.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi 8 haftada {count} ta buyurtma'**
  String sellerStatsPageOrdersRecent(int count);

  /// No description provided for @sellerStatsPageWeeksAgo.
  ///
  /// In uz, this message translates to:
  /// **'8 hafta oldin'**
  String get sellerStatsPageWeeksAgo;

  /// No description provided for @sellerStatsPageThisWeek.
  ///
  /// In uz, this message translates to:
  /// **'Shu hafta'**
  String get sellerStatsPageThisWeek;

  /// No description provided for @sellerStatsPageClientsList.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlaringiz'**
  String get sellerStatsPageClientsList;

  /// No description provided for @sellerStatsPageOrdersList.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalaringiz'**
  String get sellerStatsPageOrdersList;

  /// No description provided for @sellerStatsPageClientOrders.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta buyurtma'**
  String sellerStatsPageClientOrders(int count);

  /// No description provided for @sellerStatsPageClientLast.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggisi: {date}'**
  String sellerStatsPageClientLast(String date);

  /// No description provided for @sellerStatsPageClientNoName.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get sellerStatsPageClientNoName;

  /// No description provided for @sellerStatsPageClientsEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali mijoz yo\'q'**
  String get sellerStatsPageClientsEmptyTitle;

  /// No description provided for @sellerStatsPageClientsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi buyurtmani qabul qilganingizdan keyin mijozlaringiz shu yerda ko\'rinadi.'**
  String get sellerStatsPageClientsEmptyText;

  /// No description provided for @sellerStatsPageOrdersEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali buyurtma yo\'q'**
  String get sellerStatsPageOrdersEmptyTitle;

  /// No description provided for @sellerStatsPageOrdersEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilgan buyurtmalaringiz shu yerda ko\'rinadi.'**
  String get sellerStatsPageOrdersEmptyText;

  /// No description provided for @sellerStatsPageRatingNote.
  ///
  /// In uz, this message translates to:
  /// **'Reytingni Tezkor Himoya hisoblaydi: mijozlar baholari, yakunlangan ishlar, javob tezligi va tasdiqlangan tajriba asosida.'**
  String get sellerStatsPageRatingNote;

  /// No description provided for @sellerStatsPageRatingNewNote.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar ishingizni baholay boshlagach, reyting shu yerda ko\'rinadi.'**
  String get sellerStatsPageRatingNewNote;

  /// No description provided for @sellerStatsPageCappedNote.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatda so\'nggi {count} ta buyurtma'**
  String sellerStatsPageCappedNote(int count);

  /// No description provided for @sellerStatsPageLocked.
  ///
  /// In uz, this message translates to:
  /// **'Natijalar hisobingiz tasdiqlangach ochiladi.'**
  String get sellerStatsPageLocked;

  /// No description provided for @sellerStatsPageOpenA11y.
  ///
  /// In uz, this message translates to:
  /// **'{title}: batafsil'**
  String sellerStatsPageOpenA11y(String title);

  /// No description provided for @sellerStatsBreakdownTitle.
  ///
  /// In uz, this message translates to:
  /// **'Reyting tarkibi'**
  String get sellerStatsBreakdownTitle;

  /// No description provided for @sellerStatsBreakdownLead.
  ///
  /// In uz, this message translates to:
  /// **'Reyting faqat haqiqiy va yakunlangan xizmatlardan hisoblanadi. Past omillarni yaxshilasangiz, ro\'yxatda yuqoriroq chiqasiz.'**
  String get sellerStatsBreakdownLead;

  /// No description provided for @sellerStatsFactorClientReviews.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz baholari'**
  String get sellerStatsFactorClientReviews;

  /// No description provided for @sellerStatsFactorCompletion.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get sellerStatsFactorCompletion;

  /// No description provided for @sellerStatsFactorAcceptance.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish darajasi'**
  String get sellerStatsFactorAcceptance;

  /// No description provided for @sellerStatsFactorResponse.
  ///
  /// In uz, this message translates to:
  /// **'Javob tezligi'**
  String get sellerStatsFactorResponse;

  /// No description provided for @sellerStatsFactorExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba'**
  String get sellerStatsFactorExperience;

  /// No description provided for @sellerStatsFactorAchievements.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan yutuqlar'**
  String get sellerStatsFactorAchievements;

  /// No description provided for @sellerStatsFactorSla.
  ///
  /// In uz, this message translates to:
  /// **'Muddatlarga rioya'**
  String get sellerStatsFactorSla;

  /// No description provided for @sellerStatsFactorComplaints.
  ///
  /// In uz, this message translates to:
  /// **'Asosli shikoyatlar'**
  String get sellerStatsFactorComplaints;

  /// No description provided for @sellerStatsFactorCancellations.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish va javobsizlik'**
  String get sellerStatsFactorCancellations;

  /// No description provided for @sellerStatsFactorOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa omil'**
  String get sellerStatsFactorOther;

  /// No description provided for @sellerStatsHintClientReviews.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan xizmatlardan keyingi mijoz baholari'**
  String get sellerStatsHintClientReviews;

  /// No description provided for @sellerStatsHintCompletion.
  ///
  /// In uz, this message translates to:
  /// **'Boshlangan buyurtmalardan nechtasi yakunlangan'**
  String get sellerStatsHintCompletion;

  /// No description provided for @sellerStatsHintAcceptance.
  ///
  /// In uz, this message translates to:
  /// **'Sizga yuborilgan buyurtmalardan nechtasini qabul qilgansiz'**
  String get sellerStatsHintAcceptance;

  /// No description provided for @sellerStatsHintResponse.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtmaga qanchalik tez javob berasiz'**
  String get sellerStatsHintResponse;

  /// No description provided for @sellerStatsHintExperience.
  ///
  /// In uz, this message translates to:
  /// **'Call-markaz tasdiqlagan kategoriya tajribasi'**
  String get sellerStatsHintExperience;

  /// No description provided for @sellerStatsHintAchievements.
  ///
  /// In uz, this message translates to:
  /// **'Call-markaz tasdiqlagan to\'liq va qisman yutuqlar'**
  String get sellerStatsHintAchievements;

  /// No description provided for @sellerStatsWeight.
  ///
  /// In uz, this message translates to:
  /// **'ulushi {percent}'**
  String sellerStatsWeight(String percent);

  /// No description provided for @sellerStatsFactorA11y.
  ///
  /// In uz, this message translates to:
  /// **'{factor}: 100 balldan {score}'**
  String sellerStatsFactorA11y(String factor, int score);

  /// No description provided for @sellerStatsColdStart.
  ///
  /// In uz, this message translates to:
  /// **'Baholar yetarli bo\'lmaguncha «Mijoz baholari» ulushi boshqa omillar bo\'yicha hisoblanadi. Birinchi buyurtmalaringizni vaqtida va sifatli bajaring.'**
  String get sellerStatsColdStart;

  /// No description provided for @sellerStatsPenalties.
  ///
  /// In uz, this message translates to:
  /// **'Jarimalar'**
  String get sellerStatsPenalties;

  /// No description provided for @sellerStatsNoPenalties.
  ///
  /// In uz, this message translates to:
  /// **'Jarima yo\'q. Asosli shikoyatlar bo\'lmagan.'**
  String get sellerStatsNoPenalties;

  /// No description provided for @sellerStatsPenComplaints.
  ///
  /// In uz, this message translates to:
  /// **'Asosli shikoyatlar: {count}'**
  String sellerStatsPenComplaints(int count);

  /// No description provided for @sellerStatsPenPointsA11y.
  ///
  /// In uz, this message translates to:
  /// **'{points} ball olib tashlandi'**
  String sellerStatsPenPointsA11y(String points);

  /// No description provided for @sellerStatsFactsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rsatkichlar'**
  String get sellerStatsFactsTitle;

  /// No description provided for @sellerStatsRanking.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxatdagi o\'rin bali'**
  String get sellerStatsRanking;

  /// No description provided for @sellerStatsRankingNote.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassislar ro\'yxatidagi o\'rningiz shu balga bog\'liq'**
  String get sellerStatsRankingNote;

  /// No description provided for @sellerStatsCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan buyurtmalar'**
  String get sellerStatsCompleted;

  /// No description provided for @sellerStatsCompletedValue.
  ///
  /// In uz, this message translates to:
  /// **'{done} / {total}'**
  String sellerStatsCompletedValue(int done, int total);

  /// No description provided for @sellerStatsCompletedNote.
  ///
  /// In uz, this message translates to:
  /// **'Yopilgan buyurtmalardan nechtasi yakunlangan'**
  String get sellerStatsCompletedNote;

  /// No description provided for @sellerStatsResponse.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha javob vaqti'**
  String get sellerStatsResponse;

  /// No description provided for @sellerStatsMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{count} daqiqa'**
  String sellerStatsMinutes(int count);

  /// No description provided for @sellerStatsHours.
  ///
  /// In uz, this message translates to:
  /// **'{hours} soat'**
  String sellerStatsHours(String hours);

  /// No description provided for @sellerStatsExperience.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiqlangan tajriba'**
  String get sellerStatsExperience;

  /// No description provided for @sellerStatsYears.
  ///
  /// In uz, this message translates to:
  /// **'{years} yil'**
  String sellerStatsYears(String years);

  /// No description provided for @sellerStatsNoExperience.
  ///
  /// In uz, this message translates to:
  /// **'Hali tasdiqlanmagan'**
  String get sellerStatsNoExperience;

  /// No description provided for @sellerStatsCalculatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Hisoblangan: {date}'**
  String sellerStatsCalculatedAt(String date);

  /// No description provided for @sellerStatsPolicy.
  ///
  /// In uz, this message translates to:
  /// **'Reyting qoidalari v{version}'**
  String sellerStatsPolicy(String version);

  /// No description provided for @sellerStatsStarsRowA11y.
  ///
  /// In uz, this message translates to:
  /// **'{stars} yulduz: {count} ta baho'**
  String sellerStatsStarsRowA11y(int stars, int count);

  /// No description provided for @sellerStatsReply.
  ///
  /// In uz, this message translates to:
  /// **'Sizning javobingiz'**
  String get sellerStatsReply;

  /// No description provided for @sellerStatsOverview.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get sellerStatsOverview;

  /// No description provided for @sellerStatsTotalOrders.
  ///
  /// In uz, this message translates to:
  /// **'Jami buyurtmalar'**
  String get sellerStatsTotalOrders;

  /// No description provided for @sellerStatsTotalRecent.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{8 haftada +{count}}}'**
  String sellerStatsTotalRecent(int count);

  /// No description provided for @sellerStatsStageNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerStatsStageNew;

  /// No description provided for @sellerStatsStageActive.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerStatsStageActive;

  /// No description provided for @sellerStatsStageDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get sellerStatsStageDone;

  /// No description provided for @sellerStatsStageCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get sellerStatsStageCancelled;

  /// No description provided for @sellerStatsWeekly.
  ///
  /// In uz, this message translates to:
  /// **'Haftalik buyurtmalar'**
  String get sellerStatsWeekly;

  /// No description provided for @sellerStatsDoneRate.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilish'**
  String get sellerStatsDoneRate;

  /// No description provided for @sellerStatsEmptyChart.
  ///
  /// In uz, this message translates to:
  /// **'Hali ma\'lumot yo\'q'**
  String get sellerStatsEmptyChart;

  /// No description provided for @sellerStatsPeriod.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi 8 hafta'**
  String get sellerStatsPeriod;

  /// Advokat/yurist bosh sahifasi tanishtiruvi: robotli pastki oyna sarlavhasi (robotning gapi).
  ///
  /// In uz, this message translates to:
  /// **'Ish joyingiz bilan qisqacha tanishtiraman'**
  String get sellerTourTitle;

  /// No description provided for @sellerTourText.
  ///
  /// In uz, this message translates to:
  /// **'Eng kerakli joylarni ko\'rsataman. Bir daqiqa ham olmaydi.'**
  String get sellerTourText;

  /// No description provided for @sellerTourTextLimited.
  ///
  /// In uz, this message translates to:
  /// **'Avval tasdiqdan o\'tasiz. Nimadan boshlashni ko\'rsataman.'**
  String get sellerTourTextLimited;

  /// No description provided for @sellerTourStart.
  ///
  /// In uz, this message translates to:
  /// **'Qani, ko\'rsating'**
  String get sellerTourStart;

  /// No description provided for @sellerTourNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingisi'**
  String get sellerTourNext;

  /// No description provided for @sellerTourDone.
  ///
  /// In uz, this message translates to:
  /// **'Tushunarli'**
  String get sellerTourDone;

  /// No description provided for @sellerTourAiText.
  ///
  /// In uz, this message translates to:
  /// **'Bu TH AI, sizning yordamchingiz. U har qanday savolingizga javob beradi va ishingizni tezlashtiradi.'**
  String get sellerTourAiText;

  /// No description provided for @sellerTourSectionsText.
  ///
  /// In uz, this message translates to:
  /// **'Bu yerda ish vositalaringiz bor. Mijozlaringiz, vazifalaringiz va fayllaringizni bir bosishda ochasiz.'**
  String get sellerTourSectionsText;

  /// No description provided for @sellerTourVerifyText.
  ///
  /// In uz, this message translates to:
  /// **'Avval tasdiqdan o\'ting. Qadamlarni to\'ldirib, tekshiruvga yuboring. Tasdiqlangach, mijozlar sizga buyurtma bera oladi.'**
  String get sellerTourVerifyText;

  /// No description provided for @sellerTourPrepText.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvni kutayotganda profilingizni to\'ldiring. Ish vaqtingiz va tajribangiz mijozlarga ko\'rinadi.'**
  String get sellerTourPrepText;

  /// No description provided for @sellerTourOrdersTabText.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlarning buyurtmalari shu yerga keladi. Yangi buyurtmani ochib, qabul qilasiz yoki rad etasiz.'**
  String get sellerTourOrdersTabText;

  /// No description provided for @sellerTourServicesTabText.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlaringiz shu yerda. Qaysi xizmat mijozlarga ko\'rinishini shu yerda belgilaysiz.'**
  String get sellerTourServicesTabText;

  /// No description provided for @sellerV3KitTabServices.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarim'**
  String get sellerV3KitTabServices;

  /// No description provided for @sellerV3KitLockOrdersTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar tasdiqdan keyin ochiladi'**
  String get sellerV3KitLockOrdersTitle;

  /// No description provided for @sellerV3KitLockOrdersText.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz tekshiruvdan o\'tgach, mijozlar sizga buyurtma bera oladi. Qolgan qadamlarni bajaring.'**
  String get sellerV3KitLockOrdersText;

  /// No description provided for @sellerV3KitLockChatsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar tasdiqdan keyin ochiladi'**
  String get sellerV3KitLockChatsTitle;

  /// No description provided for @sellerV3KitLockChatsText.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz tasdiqlangach, mijozlar bilan shu yerda yozishasiz.'**
  String get sellerV3KitLockChatsText;

  /// No description provided for @sellerV3KitLockChatsClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar hozircha yopiq'**
  String get sellerV3KitLockChatsClosedTitle;

  /// No description provided for @sellerV3KitLockChatsClosedText.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar hisobingiz uchun vaqtincha yopilgan. Savolingiz bo\'lsa, yordamga yozing.'**
  String get sellerV3KitLockChatsClosedText;

  /// No description provided for @sellerV3KitLockSupportAction.
  ///
  /// In uz, this message translates to:
  /// **'Yordamga yozish'**
  String get sellerV3KitLockSupportAction;

  /// No description provided for @sellerV3KitLockAiTitle.
  ///
  /// In uz, this message translates to:
  /// **'TH AI tasdiqdan keyin ochiladi'**
  String get sellerV3KitLockAiTitle;

  /// No description provided for @sellerV3KitLockAiText.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingiz tekshiruvdan o\'tgach, TH AI ish va qonun bo\'yicha savollaringizga yordam beradi. Qolgan qadamlarni bajaring.'**
  String get sellerV3KitLockAiText;

  /// No description provided for @sellerWorkTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlar'**
  String get sellerWorkTitle;

  /// No description provided for @sellerWorkMyCases.
  ///
  /// In uz, this message translates to:
  /// **'Mening ishlarim'**
  String get sellerWorkMyCases;

  /// No description provided for @sellerWorkNotAvailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'lim siz uchun mavjud emas.'**
  String get sellerWorkNotAvailable;

  /// No description provided for @sellerWorkFileUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu faylni ilovada ochib bo\'lmaydi.'**
  String get sellerWorkFileUnavailable;

  /// No description provided for @sellerWorkRemove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get sellerWorkRemove;

  /// No description provided for @sellerWorkAccept.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilish'**
  String get sellerWorkAccept;

  /// No description provided for @sellerWorkDecline.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish'**
  String get sellerWorkDecline;

  /// No description provided for @sellerWorkAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get sellerWorkAccepted;

  /// No description provided for @sellerWorkDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get sellerWorkDeclined;

  /// No description provided for @sellerWorkOrderTaken.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmani boshqa ijrochi oldi'**
  String get sellerWorkOrderTaken;

  /// No description provided for @sellerWorkOrderExpired.
  ///
  /// In uz, this message translates to:
  /// **'Javob berish vaqti tugadi. Buyurtma boshqa mutaxassisga beriladi'**
  String get sellerWorkOrderExpired;

  /// No description provided for @sellerWorkOrderForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma bilan ishlashga ruxsatingiz yo\'q'**
  String get sellerWorkOrderForbidden;

  /// No description provided for @sellerWorkRespondOver.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati tugadi'**
  String get sellerWorkRespondOver;

  /// No description provided for @sellerWorkDeclineLead.
  ///
  /// In uz, this message translates to:
  /// **'Sababni tanlang. Mijoz uni ko\'rmaydi, u faqat tahlil uchun.'**
  String get sellerWorkDeclineLead;

  /// No description provided for @sellerWorkDeclineNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get sellerWorkDeclineNote;

  /// No description provided for @sellerWorkDeclineNoteRequired.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (majburiy)'**
  String get sellerWorkDeclineNoteRequired;

  /// No description provided for @sellerWorkDeclineNotePh.
  ///
  /// In uz, this message translates to:
  /// **'Qisqacha tushuntiring…'**
  String get sellerWorkDeclineNotePh;

  /// No description provided for @sellerWorkReasonCapacityOrConflict.
  ///
  /// In uz, this message translates to:
  /// **'Bandlik yoki manfaatlar to\'qnashuvi'**
  String get sellerWorkReasonCapacityOrConflict;

  /// No description provided for @sellerWorkReasonConflictOfInterest.
  ///
  /// In uz, this message translates to:
  /// **'Manfaatlar to\'qnashuvi'**
  String get sellerWorkReasonConflictOfInterest;

  /// No description provided for @sellerWorkReasonNotMySpecialization.
  ///
  /// In uz, this message translates to:
  /// **'Ixtisosligim emas'**
  String get sellerWorkReasonNotMySpecialization;

  /// No description provided for @sellerWorkReasonBusy.
  ///
  /// In uz, this message translates to:
  /// **'Bandman'**
  String get sellerWorkReasonBusy;

  /// No description provided for @sellerWorkReasonRegionFar.
  ///
  /// In uz, this message translates to:
  /// **'Hudud uzoq'**
  String get sellerWorkReasonRegionFar;

  /// No description provided for @sellerWorkReasonDocumentsInsufficient.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar yetarli emas'**
  String get sellerWorkReasonDocumentsInsufficient;

  /// No description provided for @sellerWorkReasonPriorDispute.
  ///
  /// In uz, this message translates to:
  /// **'Bu mijoz bilan avval nizo bo\'lgan'**
  String get sellerWorkReasonPriorDispute;

  /// No description provided for @sellerWorkReasonSickOrVacation.
  ///
  /// In uz, this message translates to:
  /// **'Kasallik / ta\'til'**
  String get sellerWorkReasonSickOrVacation;

  /// No description provided for @sellerWorkReasonOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get sellerWorkReasonOther;

  /// No description provided for @sellerWorkOfferTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma taklifi'**
  String get sellerWorkOfferTitle;

  /// No description provided for @sellerWorkOfferGone.
  ///
  /// In uz, this message translates to:
  /// **'Bu taklif endi mavjud emas'**
  String get sellerWorkOfferGone;

  /// No description provided for @sellerWorkOfferGoneText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma olingan yoki yopilgan bo\'lishi mumkin.'**
  String get sellerWorkOfferGoneText;

  /// No description provided for @sellerWorkOpenOrder.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani ochish'**
  String get sellerWorkOpenOrder;

  /// No description provided for @sellerWorkFactService.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat'**
  String get sellerWorkFactService;

  /// No description provided for @sellerWorkFactArea.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalish'**
  String get sellerWorkFactArea;

  /// No description provided for @sellerWorkFactRegion.
  ///
  /// In uz, this message translates to:
  /// **'Hudud'**
  String get sellerWorkFactRegion;

  /// No description provided for @sellerWorkFactCreated.
  ///
  /// In uz, this message translates to:
  /// **'Yaratilgan'**
  String get sellerWorkFactCreated;

  /// No description provided for @sellerWorkFactDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati'**
  String get sellerWorkFactDeadline;

  /// No description provided for @sellerWorkStageNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerWorkStageNew;

  /// No description provided for @sellerWorkStageActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get sellerWorkStageActive;

  /// No description provided for @sellerWorkStageCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get sellerWorkStageCompleted;

  /// No description provided for @sellerWorkEmptyTab.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda hech narsa yo\'q'**
  String get sellerWorkEmptyTab;

  /// No description provided for @sellerWorkOrderTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma'**
  String get sellerWorkOrderTitle;

  /// No description provided for @sellerWorkOrderMissingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma topilmadi'**
  String get sellerWorkOrderMissingTitle;

  /// No description provided for @sellerWorkOrderMissingText.
  ///
  /// In uz, this message translates to:
  /// **'Hali tasdiqlanmagan buyurtmalar ijrochiga ko\'rinmaydi. Buyurtma tasdiqlangach shu yerda ochiladi.'**
  String get sellerWorkOrderMissingText;

  /// No description provided for @sellerWorkPhasePending.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get sellerWorkPhasePending;

  /// No description provided for @sellerWorkPhaseInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Ish jarayonida'**
  String get sellerWorkPhaseInProgress;

  /// No description provided for @sellerWorkPhaseReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get sellerWorkPhaseReview;

  /// No description provided for @sellerWorkPhaseCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get sellerWorkPhaseCompleted;

  /// No description provided for @sellerWorkPhaseRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get sellerWorkPhaseRated;

  /// No description provided for @sellerWorkPhaseCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get sellerWorkPhaseCancelled;

  /// No description provided for @sellerWorkPhaseAccepting.
  ///
  /// In uz, this message translates to:
  /// **'Javobingiz kutilmoqda'**
  String get sellerWorkPhaseAccepting;

  /// No description provided for @sellerWorkResolutionNote.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bo\'yicha call-markaz qarori kutilmoqda.'**
  String get sellerWorkResolutionNote;

  /// No description provided for @sellerWorkStartTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni boshlash'**
  String get sellerWorkStartTitle;

  /// No description provided for @sellerWorkStartWhatTitle.
  ///
  /// In uz, this message translates to:
  /// **'Boshlaganingizda nima bo\'ladi'**
  String get sellerWorkStartWhatTitle;

  /// No description provided for @sellerWorkStartWhatChecklist.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati o\'zgarmaydi'**
  String get sellerWorkStartWhatChecklist;

  /// No description provided for @sellerWorkStartWhatChat.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat chati ochiladi'**
  String get sellerWorkStartWhatChat;

  /// No description provided for @sellerWorkStartWhatDeadline.
  ///
  /// In uz, this message translates to:
  /// **'Muddat hisoblana boshlaydi'**
  String get sellerWorkStartWhatDeadline;

  /// No description provided for @sellerWorkStartWhatNotify.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga xabar boradi'**
  String get sellerWorkStartWhatNotify;

  /// No description provided for @sellerWorkStartDuration.
  ///
  /// In uz, this message translates to:
  /// **'Bajarish muddati: {duration}'**
  String sellerWorkStartDuration(String duration);

  /// No description provided for @sellerWorkStartConfirmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni hozir boshlaysizmi?'**
  String get sellerWorkStartConfirmTitle;

  /// No description provided for @sellerWorkStartConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Ha, boshlash'**
  String get sellerWorkStartConfirm;

  /// No description provided for @sellerWorkStartDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get sellerWorkStartDoneTitle;

  /// No description provided for @sellerWorkStartDoneDue.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish muddati: {date}.'**
  String sellerWorkStartDoneDue(String date);

  /// No description provided for @sellerWorkStartError.
  ///
  /// In uz, this message translates to:
  /// **'Ishni boshlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerWorkStartError;

  /// No description provided for @sellerWorkDurationMinute.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String sellerWorkDurationMinute(int n);

  /// No description provided for @sellerWorkDurationHour.
  ///
  /// In uz, this message translates to:
  /// **'{n} soat'**
  String sellerWorkDurationHour(int n);

  /// No description provided for @sellerWorkDurationDay.
  ///
  /// In uz, this message translates to:
  /// **'{n} kun'**
  String sellerWorkDurationDay(int n);

  /// No description provided for @sellerWorkDurationWeek.
  ///
  /// In uz, this message translates to:
  /// **'{n} hafta'**
  String sellerWorkDurationWeek(int n);

  /// No description provided for @sellerWorkDurationMonth.
  ///
  /// In uz, this message translates to:
  /// **'{n} oy'**
  String sellerWorkDurationMonth(int n);

  /// No description provided for @sellerWorkDurationBusiness.
  ///
  /// In uz, this message translates to:
  /// **'ish kunlari (dushanba–juma)'**
  String get sellerWorkDurationBusiness;

  /// No description provided for @sellerWorkDurationCalendar.
  ///
  /// In uz, this message translates to:
  /// **'kalendar kunlari'**
  String get sellerWorkDurationCalendar;

  /// No description provided for @sellerWorkDurationStarts.
  ///
  /// In uz, this message translates to:
  /// **'Muddat ijrochi ishni boshlagan paytdan hisoblanadi.'**
  String get sellerWorkDurationStarts;

  /// No description provided for @sellerWorkChecklistTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati'**
  String get sellerWorkChecklistTitle;

  /// No description provided for @sellerWorkChecklistLead.
  ///
  /// In uz, this message translates to:
  /// **'Har bir bandni bajaring yoki sababini yozib o\'tkazing. Mijoz o\'zgarishlarni darhol ko\'radi.'**
  String get sellerWorkChecklistLead;

  /// No description provided for @sellerWorkChecklistProgress.
  ///
  /// In uz, this message translates to:
  /// **'{done} / {total} bajarildi'**
  String sellerWorkChecklistProgress(int done, int total);

  /// No description provided for @sellerWorkChecklistProgressRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy: {done} / {total}'**
  String sellerWorkChecklistProgressRequired(int done, int total);

  /// No description provided for @sellerWorkChecklistLocked.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yakunlangan. Nazorat ro\'yxati endi o\'zgarmaydi.'**
  String get sellerWorkChecklistLocked;

  /// No description provided for @sellerWorkChecklistPaused.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilguncha bandlarni o\'zgartirib bo\'lmaydi.'**
  String get sellerWorkChecklistPaused;

  /// No description provided for @sellerWorkChecklistStatusPending.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmoqda'**
  String get sellerWorkChecklistStatusPending;

  /// No description provided for @sellerWorkChecklistStatusDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get sellerWorkChecklistStatusDone;

  /// No description provided for @sellerWorkChecklistStatusSkipped.
  ///
  /// In uz, this message translates to:
  /// **'Sabab bilan o\'tkazildi'**
  String get sellerWorkChecklistStatusSkipped;

  /// No description provided for @sellerWorkChecklistMarkRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy'**
  String get sellerWorkChecklistMarkRequired;

  /// No description provided for @sellerWorkChecklistMarkComment.
  ///
  /// In uz, this message translates to:
  /// **'Izoh kerak'**
  String get sellerWorkChecklistMarkComment;

  /// No description provided for @sellerWorkChecklistMarkFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl kerak'**
  String get sellerWorkChecklistMarkFile;

  /// No description provided for @sellerWorkChecklistMarkImage.
  ///
  /// In uz, this message translates to:
  /// **'Rasm kerak'**
  String get sellerWorkChecklistMarkImage;

  /// No description provided for @sellerWorkChecklistStatusLabel.
  ///
  /// In uz, this message translates to:
  /// **'Holat'**
  String get sellerWorkChecklistStatusLabel;

  /// No description provided for @sellerWorkChecklistOptDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get sellerWorkChecklistOptDone;

  /// No description provided for @sellerWorkChecklistOptSkip.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazib yuborish'**
  String get sellerWorkChecklistOptSkip;

  /// No description provided for @sellerWorkChecklistOptPending.
  ///
  /// In uz, this message translates to:
  /// **'Hali bajarilmagan'**
  String get sellerWorkChecklistOptPending;

  /// No description provided for @sellerWorkChecklistComment.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get sellerWorkChecklistComment;

  /// No description provided for @sellerWorkChecklistCommentRequired.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (majburiy)'**
  String get sellerWorkChecklistCommentRequired;

  /// No description provided for @sellerWorkChecklistReason.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazish sababi (majburiy)'**
  String get sellerWorkChecklistReason;

  /// No description provided for @sellerWorkChecklistCommentPh.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: shartnoma tekshirildi, 3 ta xavf topildi'**
  String get sellerWorkChecklistCommentPh;

  /// No description provided for @sellerWorkChecklistReasonPh.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: mijoz bu hujjatni taqdim etmadi'**
  String get sellerWorkChecklistReasonPh;

  /// No description provided for @sellerWorkChecklistFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar'**
  String get sellerWorkChecklistFiles;

  /// No description provided for @sellerWorkChecklistImages.
  ///
  /// In uz, this message translates to:
  /// **'Rasmlar'**
  String get sellerWorkChecklistImages;

  /// No description provided for @sellerWorkChecklistAttach.
  ///
  /// In uz, this message translates to:
  /// **'Fayl biriktirish'**
  String get sellerWorkChecklistAttach;

  /// No description provided for @sellerWorkChecklistAttachImage.
  ///
  /// In uz, this message translates to:
  /// **'Rasm qo\'shish'**
  String get sellerWorkChecklistAttachImage;

  /// No description provided for @sellerWorkChecklistFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar buyurtma chatiga ham joylanadi. Har biri {mb} MB gacha.'**
  String sellerWorkChecklistFilesHint(int mb);

  /// No description provided for @sellerWorkChecklistUploadHint.
  ///
  /// In uz, this message translates to:
  /// **'Har bir fayl {mb} MB gacha.'**
  String sellerWorkChecklistUploadHint(int mb);

  /// No description provided for @sellerWorkChecklistNoRoom.
  ///
  /// In uz, this message translates to:
  /// **'Fayl biriktirish uchun buyurtma chati kerak.'**
  String get sellerWorkChecklistNoRoom;

  /// No description provided for @sellerWorkChecklistNeedReason.
  ///
  /// In uz, this message translates to:
  /// **'Bandni o\'tkazish uchun sababini yozing.'**
  String get sellerWorkChecklistNeedReason;

  /// No description provided for @sellerWorkChecklistNeedComment.
  ///
  /// In uz, this message translates to:
  /// **'Bu band uchun izoh majburiy.'**
  String get sellerWorkChecklistNeedComment;

  /// No description provided for @sellerWorkChecklistNeedFile.
  ///
  /// In uz, this message translates to:
  /// **'Bu band uchun kamida bitta fayl biriktiring.'**
  String get sellerWorkChecklistNeedFile;

  /// No description provided for @sellerWorkChecklistNeedImage.
  ///
  /// In uz, this message translates to:
  /// **'Bu band uchun kamida bitta rasm qo\'shing.'**
  String get sellerWorkChecklistNeedImage;

  /// No description provided for @sellerWorkChecklistNoSkipRequired.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy bandni o\'tkazib yuborib bo\'lmaydi. Uni bajaring.'**
  String get sellerWorkChecklistNoSkipRequired;

  /// No description provided for @sellerWorkChecklistSaved.
  ///
  /// In uz, this message translates to:
  /// **'«{title}» saqlandi'**
  String sellerWorkChecklistSaved(String title);

  /// No description provided for @sellerWorkChecklistSaveError.
  ///
  /// In uz, this message translates to:
  /// **'Bandni saqlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerWorkChecklistSaveError;

  /// No description provided for @sellerWorkTooBig.
  ///
  /// In uz, this message translates to:
  /// **'{mb} MB dan katta fayllar qo\'shilmadi.'**
  String sellerWorkTooBig(int mb);

  /// No description provided for @sellerWorkPausedHint.
  ///
  /// In uz, this message translates to:
  /// **'Ish vaqtincha to\'xtatilgan'**
  String get sellerWorkPausedHint;

  /// No description provided for @sellerWorkCompleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni natija bilan yakunlash'**
  String get sellerWorkCompleteTitle;

  /// No description provided for @sellerWorkCompleteLead.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga natijani yozing yoki fayl biriktiring. Yakunlangach mijozda 15 daqiqa baholash oynasi ochiladi.'**
  String get sellerWorkCompleteLead;

  /// No description provided for @sellerWorkCompleteTextLabel.
  ///
  /// In uz, this message translates to:
  /// **'Natija matni'**
  String get sellerWorkCompleteTextLabel;

  /// No description provided for @sellerWorkCompleteTextPh.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: maslahat o\'tkazildi, yozma xulosa tayyorlandi va biriktirildi'**
  String get sellerWorkCompleteTextPh;

  /// No description provided for @sellerWorkCompleteFilesLabel.
  ///
  /// In uz, this message translates to:
  /// **'Natija fayllari'**
  String get sellerWorkCompleteFilesLabel;

  /// No description provided for @sellerWorkCompleteNoRoom.
  ///
  /// In uz, this message translates to:
  /// **'Fayl biriktirish uchun buyurtma chati ochilgan bo\'lishi kerak. Hozircha faqat matn yozing.'**
  String get sellerWorkCompleteNoRoom;

  /// No description provided for @sellerWorkCompleteFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'{n} tagacha fayl, har biri {mb} MB gacha. Fayllar buyurtma chatiga ham joylanadi.'**
  String sellerWorkCompleteFilesHint(int n, int mb);

  /// No description provided for @sellerWorkCompleteRequired.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlash uchun natija matnini yozing yoki fayl biriktiring.'**
  String get sellerWorkCompleteRequired;

  /// No description provided for @sellerWorkCompleteCaption.
  ///
  /// In uz, this message translates to:
  /// **'Ish natijasi'**
  String get sellerWorkCompleteCaption;

  /// No description provided for @sellerWorkCompleteConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Natija bilan yakunlash'**
  String get sellerWorkCompleteConfirm;

  /// No description provided for @sellerWorkCompleteError.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerWorkCompleteError;

  /// No description provided for @sellerWorkCompletePendingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlashdan oldin majburiy bandlarni bajaring'**
  String get sellerWorkCompletePendingTitle;

  /// No description provided for @sellerWorkCompletePendingCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta majburiy band hali bajarilmagan yoki sababi bilan o\'tkazilmagan.'**
  String sellerWorkCompletePendingCount(int n);

  /// No description provided for @sellerWorkCompleteBlockedItem.
  ///
  /// In uz, this message translates to:
  /// **'{n}-band'**
  String sellerWorkCompleteBlockedItem(int n);

  /// No description provided for @sellerWorkCompleteDone.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma yakunlandi'**
  String get sellerWorkCompleteDone;

  /// No description provided for @sellerWorkCompleteDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Natija topshirildi'**
  String get sellerWorkCompleteDoneTitle;

  /// No description provided for @sellerWorkCompleteDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz natijani ko\'rib chiqib, baho beradi.'**
  String get sellerWorkCompleteDoneText;

  /// No description provided for @sellerWorkCancelProblemTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muammo bormi?'**
  String get sellerWorkCancelProblemTitle;

  /// No description provided for @sellerWorkCancelProblemLead.
  ///
  /// In uz, this message translates to:
  /// **'Ishni davom ettirib bo\'lmasa, bekor qilishni so\'rang. So\'rovni operator ko\'rib chiqadi.'**
  String get sellerWorkCancelProblemLead;

  /// No description provided for @sellerWorkCancelRequest.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilishni so\'rash'**
  String get sellerWorkCancelRequest;

  /// No description provided for @sellerWorkCancelDialogTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani bekor qilishni so\'rash'**
  String get sellerWorkCancelDialogTitle;

  /// No description provided for @sellerWorkCancelDialogLead.
  ///
  /// In uz, this message translates to:
  /// **'Boshlangan ishni o\'zingiz bekor qila olmaysiz. Sababini batafsil yozing. Operator ko\'rib chiqadi, qaror chiqquncha muddat to\'xtab turadi.'**
  String get sellerWorkCancelDialogLead;

  /// No description provided for @sellerWorkCancelReasonPh.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: mijoz kerakli hujjatlarni bermayapti, 3 marta so\'radim'**
  String get sellerWorkCancelReasonPh;

  /// No description provided for @sellerWorkCancelReasonShort.
  ///
  /// In uz, this message translates to:
  /// **'Sababni batafsilroq yozing: kamida {n} ta belgi.'**
  String sellerWorkCancelReasonShort(int n);

  /// No description provided for @sellerWorkCancelSubmit.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yuborish'**
  String get sellerWorkCancelSubmit;

  /// No description provided for @sellerWorkCancelReviewTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilmoqda'**
  String get sellerWorkCancelReviewTitle;

  /// No description provided for @sellerWorkCancelReviewSeller.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovingiz operatorga yuborildi. Qaror chiqquncha muddat to\'xtatildi.'**
  String get sellerWorkCancelReviewSeller;

  /// No description provided for @sellerWorkCancelReviewReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get sellerWorkCancelReviewReason;

  /// No description provided for @sellerWorkCancelReviewSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan: {date}'**
  String sellerWorkCancelReviewSent(String date);

  /// No description provided for @sellerWorkCancelResolvedNote.
  ///
  /// In uz, this message translates to:
  /// **'Operator izohi'**
  String get sellerWorkCancelResolvedNote;

  /// No description provided for @sellerWorkOutcomeContinue.
  ///
  /// In uz, this message translates to:
  /// **'Ish davom etadi.'**
  String get sellerWorkOutcomeContinue;

  /// No description provided for @sellerWorkOutcomeCancel.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi.'**
  String get sellerWorkOutcomeCancel;

  /// No description provided for @sellerWorkOutcomeReassign.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa ijrochiga o\'tkazildi.'**
  String get sellerWorkOutcomeReassign;

  /// No description provided for @sellerWorkOutcomeOther.
  ///
  /// In uz, this message translates to:
  /// **'Qaror tafsilotlarini buyurtmada ko\'ring.'**
  String get sellerWorkOutcomeOther;

  /// No description provided for @sellerWorkCancelGroupChatText.
  ///
  /// In uz, this message translates to:
  /// **'Qaror alohida chatda muhokama qilinadi. Asosiy chat o\'zgarmaydi.'**
  String get sellerWorkCancelGroupChatText;

  /// No description provided for @sellerWorkCancelOpenGroupChat.
  ///
  /// In uz, this message translates to:
  /// **'Operator bilan chatni ochish'**
  String get sellerWorkCancelOpenGroupChat;

  /// No description provided for @sellerWorkCancelDiscussionClosed.
  ///
  /// In uz, this message translates to:
  /// **'Call-markaz muhokamani yopdi. Tarixni o\'qish mumkin, yangi xabar yozib bo\'lmaydi.'**
  String get sellerWorkCancelDiscussionClosed;

  /// No description provided for @sellerWorkCancelDiscussionHistory.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama tarixi'**
  String get sellerWorkCancelDiscussionHistory;

  /// No description provided for @sellerWorkCancelOrderTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani bekor qilish'**
  String get sellerWorkCancelOrderTitle;

  /// No description provided for @sellerWorkCancelOrderLead.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilinadi. Keyingi qadamlar haqida alohida xabar beramiz.'**
  String get sellerWorkCancelOrderLead;

  /// No description provided for @sellerWorkCancelOrderConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Ha, bekor qilish'**
  String get sellerWorkCancelOrderConfirm;

  /// No description provided for @sellerWorkResultTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish natijasi'**
  String get sellerWorkResultTitle;

  /// No description provided for @sellerWorkFactClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get sellerWorkFactClient;

  /// No description provided for @sellerWorkFactPhone.
  ///
  /// In uz, this message translates to:
  /// **'Telefon'**
  String get sellerWorkFactPhone;

  /// No description provided for @sellerWorkPhoneHidden.
  ///
  /// In uz, this message translates to:
  /// **'Yashirilgan'**
  String get sellerWorkPhoneHidden;

  /// No description provided for @sellerWorkPhoneServiceClosed.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat yakunlangach yashirildi'**
  String get sellerWorkPhoneServiceClosed;

  /// No description provided for @sellerWorkFactPackage.
  ///
  /// In uz, this message translates to:
  /// **'Paket'**
  String get sellerWorkFactPackage;

  /// No description provided for @sellerWorkFactChannel.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish'**
  String get sellerWorkFactChannel;

  /// No description provided for @sellerWorkFactContactSpeed.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanish tezligi'**
  String get sellerWorkFactContactSpeed;

  /// No description provided for @sellerWorkFactTime.
  ///
  /// In uz, this message translates to:
  /// **'Qulay vaqt'**
  String get sellerWorkFactTime;

  /// No description provided for @sellerWorkFactOrdered.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma berilgan'**
  String get sellerWorkFactOrdered;

  /// No description provided for @sellerWorkFactStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlangan'**
  String get sellerWorkFactStarted;

  /// No description provided for @sellerWorkFactDue.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish muddati'**
  String get sellerWorkFactDue;

  /// No description provided for @sellerWorkFactCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get sellerWorkFactCompleted;

  /// No description provided for @sellerWorkFactDuration.
  ///
  /// In uz, this message translates to:
  /// **'Bajarish muddati'**
  String get sellerWorkFactDuration;

  /// No description provided for @sellerWorkChannelChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get sellerWorkChannelChat;

  /// No description provided for @sellerWorkChannelAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get sellerWorkChannelAudio;

  /// No description provided for @sellerWorkChannelVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video qo\'ng\'iroq'**
  String get sellerWorkChannelVideo;

  /// No description provided for @sellerWorkChannelMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv'**
  String get sellerWorkChannelMeeting;

  /// No description provided for @sellerWorkOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get sellerWorkOpenChat;

  /// No description provided for @sellerWorkViewChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ko\'rish'**
  String get sellerWorkViewChat;

  /// No description provided for @sellerWorkUrgentEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha ish yo\'q'**
  String get sellerWorkUrgentEmptyTitle;

  /// No description provided for @sellerWorkUrgentEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Sizni Tezkor Advokat so\'roviga biriktirishsa, shu yerda ko\'rinadi.'**
  String get sellerWorkUrgentEmptyText;

  /// No description provided for @sellerWorkUrgentUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor ishlar siz uchun mavjud emas.'**
  String get sellerWorkUrgentUnavailable;

  /// No description provided for @sellerWorkKindVideoConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan videokonsultatsiya'**
  String get sellerWorkKindVideoConsultation;

  /// No description provided for @sellerWorkKindExpressVideoConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch videokonsultatsiya'**
  String get sellerWorkKindExpressVideoConsultation;

  /// No description provided for @sellerWorkKindTrafficAccidentConsultation.
  ///
  /// In uz, this message translates to:
  /// **'YTH bo\'yicha konsultatsiya'**
  String get sellerWorkKindTrafficAccidentConsultation;

  /// No description provided for @sellerWorkKindChatConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Chat orqali konsultatsiya'**
  String get sellerWorkKindChatConsultation;

  /// No description provided for @sellerWorkKindSecondOpinionSingle.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — yakka advokat'**
  String get sellerWorkKindSecondOpinionSingle;

  /// No description provided for @sellerWorkKindSecondOpinionGroup.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — advokatlar guruhi'**
  String get sellerWorkKindSecondOpinionGroup;

  /// No description provided for @sellerWorkKindUrgentConsultation.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch konsultatsiya'**
  String get sellerWorkKindUrgentConsultation;

  /// No description provided for @sellerWorkUrgentReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ko\'rish'**
  String get sellerWorkUrgentReadOnly;

  /// No description provided for @sellerWorkUrgentJoinMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga kirish'**
  String get sellerWorkUrgentJoinMeeting;

  /// No description provided for @sellerWorkUrgentJoinPending.
  ///
  /// In uz, this message translates to:
  /// **'Operator uchrashuvni boshlashi bilan u shu yerda ochiladi.'**
  String get sellerWorkUrgentJoinPending;

  /// No description provided for @sellerWorkUrgentScheduledFor.
  ///
  /// In uz, this message translates to:
  /// **'Belgilangan vaqt: {when}'**
  String sellerWorkUrgentScheduledFor(String when);

  /// No description provided for @sellerWorkUrgentScheduledLabel.
  ///
  /// In uz, this message translates to:
  /// **'Belgilangan vaqt'**
  String get sellerWorkUrgentScheduledLabel;

  /// No description provided for @sellerWorkUrgentClientHidden.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz ismi berilmagan'**
  String get sellerWorkUrgentClientHidden;

  /// No description provided for @sellerWorkUrgentNoNeed.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz izoh qoldirmagan'**
  String get sellerWorkUrgentNoNeed;

  /// No description provided for @sellerWorkUrgentDirections.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'nalishlar'**
  String get sellerWorkUrgentDirections;

  /// No description provided for @sellerWorkUrgentAttachments.
  ///
  /// In uz, this message translates to:
  /// **'Biriktirilgan fayllar'**
  String get sellerWorkUrgentAttachments;

  /// No description provided for @sellerWorkUrgentVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get sellerWorkUrgentVoice;

  /// No description provided for @sellerWorkUrgentSeconds.
  ///
  /// In uz, this message translates to:
  /// **'{n} soniya'**
  String sellerWorkUrgentSeconds(int n);

  /// No description provided for @sellerWorkUrgentPanel.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlar guruhi'**
  String get sellerWorkUrgentPanel;

  /// No description provided for @sellerWorkUrgentLawyerCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta advokat'**
  String sellerWorkUrgentLawyerCount(int n);

  /// No description provided for @sellerWorkUrgentOperator.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat'**
  String get sellerWorkUrgentOperator;

  /// No description provided for @sellerWorkUrgentAssigned.
  ///
  /// In uz, this message translates to:
  /// **'Biriktirilgan advokat'**
  String get sellerWorkUrgentAssigned;

  /// No description provided for @sellerWorkUrgentMinutes.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String sellerWorkUrgentMinutes(int n);

  /// No description provided for @sellerWorkUrgentResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get sellerWorkUrgentResult;

  /// No description provided for @sellerWorkUrgentNextAction.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi qadam'**
  String get sellerWorkUrgentNextAction;

  /// No description provided for @sellerWorkUrgentSla.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati'**
  String get sellerWorkUrgentSla;

  /// No description provided for @sellerWorkUrgentSlaOver.
  ///
  /// In uz, this message translates to:
  /// **'Muddat o\'tdi'**
  String get sellerWorkUrgentSlaOver;

  /// No description provided for @sellerWorkUrgentCompleteChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni yakunlash'**
  String get sellerWorkUrgentCompleteChat;

  /// No description provided for @sellerWorkUrgentCompleteConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Chatni yakunlaysizmi? Yakunlangach, bu chatga yangi xabar yuborib bo\'lmaydi.'**
  String get sellerWorkUrgentCompleteConfirm;

  /// No description provided for @sellerWorkUrgentCompleteSummary.
  ///
  /// In uz, this message translates to:
  /// **'Xulosa'**
  String get sellerWorkUrgentCompleteSummary;

  /// No description provided for @sellerWorkUrgentCompleteSummaryPh.
  ///
  /// In uz, this message translates to:
  /// **'Guruh chat konsultatsiyasi yakunlandi.'**
  String get sellerWorkUrgentCompleteSummaryPh;

  /// No description provided for @sellerWorkUrgentCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Chat yakunlandi'**
  String get sellerWorkUrgentCompleted;

  /// No description provided for @sellerWorkUrgentJoinFailed.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga ulanib bo\'lmadi.'**
  String get sellerWorkUrgentJoinFailed;

  /// No description provided for @sellerWorkStatusOpenPool.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatda'**
  String get sellerWorkStatusOpenPool;

  /// No description provided for @sellerWorkStatusClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Olingan'**
  String get sellerWorkStatusClaimed;

  /// No description provided for @sellerWorkStatusScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan'**
  String get sellerWorkStatusScheduled;

  /// No description provided for @sellerWorkStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerWorkStatusInProgress;

  /// No description provided for @sellerWorkStatusMeetingActive.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv ketyapti'**
  String get sellerWorkStatusMeetingActive;

  /// No description provided for @sellerWorkStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get sellerWorkStatusCompleted;

  /// No description provided for @sellerWorkStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get sellerWorkStatusCancelled;

  /// No description provided for @sellerWorkStatusExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tdi'**
  String get sellerWorkStatusExpired;

  /// No description provided for @sellerWorkStatusNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerWorkStatusNew;

  /// No description provided for @sellerWorkStatusActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get sellerWorkStatusActive;

  /// No description provided for @sellerWorkStatusInvestigation.
  ///
  /// In uz, this message translates to:
  /// **'Tergov'**
  String get sellerWorkStatusInvestigation;

  /// No description provided for @sellerWorkStatusCourt.
  ///
  /// In uz, this message translates to:
  /// **'Sud'**
  String get sellerWorkStatusCourt;

  /// No description provided for @sellerWorkStatusAppeal.
  ///
  /// In uz, this message translates to:
  /// **'Apellyatsiya'**
  String get sellerWorkStatusAppeal;

  /// No description provided for @sellerWorkStatusArchived.
  ///
  /// In uz, this message translates to:
  /// **'Arxivlangan'**
  String get sellerWorkStatusArchived;

  /// No description provided for @sellerWorkOrderNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerWorkOrderNew;

  /// No description provided for @sellerWorkOrderWaitingInfo.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot kutilmoqda'**
  String get sellerWorkOrderWaitingInfo;

  /// No description provided for @sellerWorkOrderWaitingDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar kutilmoqda'**
  String get sellerWorkOrderWaitingDocs;

  /// No description provided for @sellerWorkOrderPending.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi javobi kutilmoqda'**
  String get sellerWorkOrderPending;

  /// No description provided for @sellerWorkOrderCancellationReview.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish ko\'rib chiqilmoqda'**
  String get sellerWorkOrderCancellationReview;

  /// No description provided for @sellerWorkOrderSellerSelection.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochi tanlanmoqda'**
  String get sellerWorkOrderSellerSelection;

  /// No description provided for @sellerWorkOrderSentToSeller.
  ///
  /// In uz, this message translates to:
  /// **'Ijrochiga yuborildi'**
  String get sellerWorkOrderSentToSeller;

  /// No description provided for @sellerWorkOrderAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get sellerWorkOrderAccepted;

  /// No description provided for @sellerWorkOrderStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ish boshlandi'**
  String get sellerWorkOrderStarted;

  /// No description provided for @sellerWorkOrderInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerWorkOrderInProgress;

  /// No description provided for @sellerWorkOrderResultReady.
  ///
  /// In uz, this message translates to:
  /// **'Natija tayyor'**
  String get sellerWorkOrderResultReady;

  /// No description provided for @sellerWorkOrderQualityCheck.
  ///
  /// In uz, this message translates to:
  /// **'Sifat tekshiruvida'**
  String get sellerWorkOrderQualityCheck;

  /// No description provided for @sellerWorkOrderDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Topshirildi'**
  String get sellerWorkOrderDelivered;

  /// No description provided for @sellerWorkOrderClientConfirmation.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz tasdig\'i kutilmoqda'**
  String get sellerWorkOrderClientConfirmation;

  /// No description provided for @sellerWorkOrderCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get sellerWorkOrderCompleted;

  /// No description provided for @sellerWorkOrderRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get sellerWorkOrderRated;

  /// No description provided for @sellerWorkOrderLost.
  ///
  /// In uz, this message translates to:
  /// **'Bekor bo\'ldi'**
  String get sellerWorkOrderLost;

  /// No description provided for @sellerWorkOrderCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get sellerWorkOrderCancelled;

  /// No description provided for @sellerWorkOrderDeclined.
  ///
  /// In uz, this message translates to:
  /// **'Rad etildi'**
  String get sellerWorkOrderDeclined;

  /// No description provided for @sellerWorkOrderResolutionRequired.
  ///
  /// In uz, this message translates to:
  /// **'Qaror kutilmoqda'**
  String get sellerWorkOrderResolutionRequired;

  /// No description provided for @sellerWorkOrderReassigned.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa mutaxassisga o\'tkazildi'**
  String get sellerWorkOrderReassigned;

  /// No description provided for @sellerWorkDocTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovi'**
  String get sellerWorkDocTitle;

  /// No description provided for @sellerWorkDocEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha so\'rov yo\'q'**
  String get sellerWorkDocEmpty;

  /// No description provided for @sellerWorkDocEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar \"Advokat bilan tayyorlash\"ni tanlaganda so\'rovlar shu yerda ko\'rinadi.'**
  String get sellerWorkDocEmptyText;

  /// No description provided for @sellerWorkDocPoolEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha ochiq so\'rov yo\'q.'**
  String get sellerWorkDocPoolEmpty;

  /// No description provided for @sellerWorkDocBadgeSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan'**
  String get sellerWorkDocBadgeSent;

  /// No description provided for @sellerWorkDocStatusFileReady.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyor'**
  String get sellerWorkDocStatusFileReady;

  /// No description provided for @sellerWorkFlowTemplate.
  ///
  /// In uz, this message translates to:
  /// **'Shablon bo\'yicha'**
  String get sellerWorkFlowTemplate;

  /// No description provided for @sellerWorkFlowScratch.
  ///
  /// In uz, this message translates to:
  /// **'Noldan tayyorlash'**
  String get sellerWorkFlowScratch;

  /// No description provided for @sellerWorkFlowReview.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni tekshirish'**
  String get sellerWorkFlowReview;

  /// No description provided for @sellerWorkDocService.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat'**
  String get sellerWorkDocService;

  /// No description provided for @sellerWorkDocDocument.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat'**
  String get sellerWorkDocDocument;

  /// No description provided for @sellerWorkDocCreated.
  ///
  /// In uz, this message translates to:
  /// **'Yaratilgan vaqt'**
  String get sellerWorkDocCreated;

  /// No description provided for @sellerWorkDocNeed.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz ehtiyoji'**
  String get sellerWorkDocNeed;

  /// No description provided for @sellerWorkDocAnswers.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz to\'ldirgan ma\'lumotlar'**
  String get sellerWorkDocAnswers;

  /// No description provided for @sellerWorkDocTemplate.
  ///
  /// In uz, this message translates to:
  /// **'Asl shablon'**
  String get sellerWorkDocTemplate;

  /// No description provided for @sellerWorkDocNoTemplate.
  ///
  /// In uz, this message translates to:
  /// **'Shablon fayl topilmadi'**
  String get sellerWorkDocNoTemplate;

  /// No description provided for @sellerWorkDocClaim.
  ///
  /// In uz, this message translates to:
  /// **'Ishni olish'**
  String get sellerWorkDocClaim;

  /// No description provided for @sellerWorkDocClaimedOk.
  ///
  /// In uz, this message translates to:
  /// **'Siz oldingiz'**
  String get sellerWorkDocClaimedOk;

  /// No description provided for @sellerWorkDocClaimedByOther.
  ///
  /// In uz, this message translates to:
  /// **'Bu ishni boshqa advokat allaqachon oldi.'**
  String get sellerWorkDocClaimedByOther;

  /// No description provided for @sellerWorkDocClaimError.
  ///
  /// In uz, this message translates to:
  /// **'Ishni olib bo\'lmadi. Qayta urining.'**
  String get sellerWorkDocClaimError;

  /// No description provided for @sellerWorkDocLocked.
  ///
  /// In uz, this message translates to:
  /// **'Muharrir yopiq'**
  String get sellerWorkDocLocked;

  /// No description provided for @sellerWorkDocChooseFile.
  ///
  /// In uz, this message translates to:
  /// **'Fayl tanlash'**
  String get sellerWorkDocChooseFile;

  /// No description provided for @sellerWorkDocFilePlaceholder.
  ///
  /// In uz, this message translates to:
  /// **'Fayl tanlanmagan'**
  String get sellerWorkDocFilePlaceholder;

  /// No description provided for @sellerWorkDocInvalidFileType.
  ///
  /// In uz, this message translates to:
  /// **'Faqat DOCX fayl yuklang'**
  String get sellerWorkDocInvalidFileType;

  /// No description provided for @sellerWorkDocFulfillSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga yuborish'**
  String get sellerWorkDocFulfillSubmit;

  /// No description provided for @sellerWorkDocFulfilled.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat mijozga yuborildi'**
  String get sellerWorkDocFulfilled;

  /// No description provided for @sellerWorkDocFulfillError.
  ///
  /// In uz, this message translates to:
  /// **'Yuborib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get sellerWorkDocFulfillError;

  /// No description provided for @sellerWorkDocEditorFile.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama fayl'**
  String get sellerWorkDocEditorFile;

  /// No description provided for @sellerWorkDocSaveDraft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralamani saqlash'**
  String get sellerWorkDocSaveDraft;

  /// No description provided for @sellerWorkDocDraftSavedAt.
  ///
  /// In uz, this message translates to:
  /// **'Saqlandi: {time}'**
  String sellerWorkDocDraftSavedAt(String time);

  /// No description provided for @sellerWorkDocDraftError.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab bo\'lmadi. Qayta urining.'**
  String get sellerWorkDocDraftError;

  /// No description provided for @sellerWorkDocFinalize.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga yuborish'**
  String get sellerWorkDocFinalize;

  /// No description provided for @sellerWorkDocFinalizeConfirmText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat mijozga yuboriladi. Davom etasizmi?'**
  String get sellerWorkDocFinalizeConfirmText;

  /// No description provided for @sellerWorkDocFinalizeConfirmYes.
  ///
  /// In uz, this message translates to:
  /// **'Ha, yuborish'**
  String get sellerWorkDocFinalizeConfirmYes;

  /// No description provided for @sellerWorkDocFinalizeSent.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga yuborildi'**
  String get sellerWorkDocFinalizeSent;

  /// No description provided for @sellerWorkDocFinalizeError.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlab bo\'lmadi. Qayta urining.'**
  String get sellerWorkDocFinalizeError;

  /// No description provided for @sellerWorkDocFinalizeNotesDefault.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat tayyorlandi'**
  String get sellerWorkDocFinalizeNotesDefault;

  /// No description provided for @sellerWorkDocFinalFile.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor hujjat'**
  String get sellerWorkDocFinalFile;

  /// No description provided for @sellerWorkDocNoFinalYet.
  ///
  /// In uz, this message translates to:
  /// **'Hali yakunlangan fayl yo\'q.'**
  String get sellerWorkDocNoFinalYet;

  /// No description provided for @sellerWorkDocNeedClaimTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bu ish hali olinmagan'**
  String get sellerWorkDocNeedClaimTitle;

  /// No description provided for @sellerWorkDocNeedClaimLead.
  ///
  /// In uz, this message translates to:
  /// **'Muharrirni ochish uchun avval ishni o\'zingizga oling.'**
  String get sellerWorkDocNeedClaimLead;

  /// No description provided for @sellerWorkDocBlockedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muharrir ochilmadi'**
  String get sellerWorkDocBlockedTitle;

  /// No description provided for @sellerWorkDocBlockedFallback.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rov uchun muharrir yopilgan. Sababi ko\'rsatilmadi. Qayta urinib ko\'ring yoki yordam xizmatiga yozing.'**
  String get sellerWorkDocBlockedFallback;

  /// No description provided for @sellerWorkDocBlockedNoSystem.
  ///
  /// In uz, this message translates to:
  /// **'Bu hujjat uchun tizim ichidagi muharrir qo\'llab-quvvatlanmaydi. Faylni yuklab olib tahrirlang va tayyor variantni yuklang.'**
  String get sellerWorkDocBlockedNoSystem;

  /// No description provided for @sellerWorkDocStartMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv boshlash'**
  String get sellerWorkDocStartMeeting;

  /// No description provided for @sellerWorkDocMeetingHint.
  ///
  /// In uz, this message translates to:
  /// **'15 daqiqalik uchrashuv, kerak bo\'lsa uzaytiriladi'**
  String get sellerWorkDocMeetingHint;

  /// No description provided for @sellerWorkDocMeetingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat bo\'yicha uchrashuv'**
  String get sellerWorkDocMeetingTitle;

  /// No description provided for @sellerWorkDocMeetingError.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvni boshlab bo\'lmadi.'**
  String get sellerWorkDocMeetingError;

  /// No description provided for @sellerWorkCasesEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha ish yo\'q'**
  String get sellerWorkCasesEmptyTitle;

  /// No description provided for @sellerWorkCasesEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Ishlaringiz shu yerda ko\'rinadi.'**
  String get sellerWorkCasesEmptyText;

  /// No description provided for @sellerWorkCaseNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Ish topilmadi'**
  String get sellerWorkCaseNotFound;

  /// No description provided for @sellerWorkCaseStatus.
  ///
  /// In uz, this message translates to:
  /// **'Holat'**
  String get sellerWorkCaseStatus;

  /// No description provided for @sellerWorkCaseStage.
  ///
  /// In uz, this message translates to:
  /// **'Bosqich'**
  String get sellerWorkCaseStage;

  /// No description provided for @sellerWorkCaseStagePh.
  ///
  /// In uz, this message translates to:
  /// **'masalan, Tergov'**
  String get sellerWorkCaseStagePh;

  /// No description provided for @sellerWorkCaseNextAction.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi qadam'**
  String get sellerWorkCaseNextAction;

  /// No description provided for @sellerWorkCaseNextActionPh.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi ish'**
  String get sellerWorkCaseNextActionPh;

  /// No description provided for @sellerWorkCaseSaved.
  ///
  /// In uz, this message translates to:
  /// **'Ish yangilandi'**
  String get sellerWorkCaseSaved;

  /// No description provided for @sellerWorkCaseSaveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ish saqlanmadi'**
  String get sellerWorkCaseSaveFailed;

  /// No description provided for @sellerWorkCaseReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu ishni o\'zgartirishga ruxsatingiz yo\'q.'**
  String get sellerWorkCaseReadOnly;

  /// No description provided for @sellerWorkFlowEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali status o\'zgarishlari yo\'q.'**
  String get sellerWorkFlowEmpty;

  /// No description provided for @sellerWorkFlowNextStep.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi qadam'**
  String get sellerWorkFlowNextStep;

  /// No description provided for @sellerWorkFlowMoved.
  ///
  /// In uz, this message translates to:
  /// **'Holat yangilandi: {status}'**
  String sellerWorkFlowMoved(String status);

  /// No description provided for @sellerWorkFlowConflict.
  ///
  /// In uz, this message translates to:
  /// **'Bu amalni hozir bajarib bo\'lmaydi. Holat allaqachon o\'zgargan.'**
  String get sellerWorkFlowConflict;

  /// No description provided for @sellerWorkFlowForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma holatini o\'zgartirishga ruxsatingiz yo\'q.'**
  String get sellerWorkFlowForbidden;

  /// No description provided for @sellerWorkFlowActionStarted.
  ///
  /// In uz, this message translates to:
  /// **'Ishni boshlash'**
  String get sellerWorkFlowActionStarted;

  /// No description provided for @sellerWorkFlowActionInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerWorkFlowActionInProgress;

  /// No description provided for @sellerWorkFlowActionResultReady.
  ///
  /// In uz, this message translates to:
  /// **'Natija tayyor'**
  String get sellerWorkFlowActionResultReady;

  /// No description provided for @sellerWorkFlowActionDelivered.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga topshirish'**
  String get sellerWorkFlowActionDelivered;

  /// No description provided for @sellerWorkFlowActionWaitingInfo.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'lumot so\'rash'**
  String get sellerWorkFlowActionWaitingInfo;

  /// No description provided for @sellerWorkFlowActionWaitingDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rash'**
  String get sellerWorkFlowActionWaitingDocs;

  /// No description provided for @sellerWorkErrAssignmentNotAccepting.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmani hozir qabul qilib bo\'lmaydi.'**
  String get sellerWorkErrAssignmentNotAccepting;

  /// No description provided for @sellerWorkErrAssignmentNotDeclinable.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtmani endi rad etib bo\'lmaydi.'**
  String get sellerWorkErrAssignmentNotDeclinable;

  /// No description provided for @sellerWorkErrDeclineReasonRequired.
  ///
  /// In uz, this message translates to:
  /// **'Rad etish sababini tanlang.'**
  String get sellerWorkErrDeclineReasonRequired;

  /// No description provided for @sellerWorkErrDeadlineExpired.
  ///
  /// In uz, this message translates to:
  /// **'Javob berish muddati tugagan.'**
  String get sellerWorkErrDeadlineExpired;

  /// No description provided for @sellerWorkErrResultRequired.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlash uchun natija matnini yozing yoki fayl biriktiring.'**
  String get sellerWorkErrResultRequired;

  /// No description provided for @sellerWorkErrChecklistIncomplete.
  ///
  /// In uz, this message translates to:
  /// **'Majburiy bandlar hali bajarilmagan. Ularni bajaring yoki sababini yozib o\'tkazib yuboring, so\'ng qayta yakunlang.'**
  String get sellerWorkErrChecklistIncomplete;

  /// No description provided for @sellerWorkErrActiveOrderNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma hozir faol emas, shuning uchun bekor qilishni so\'rab bo\'lmaydi. Sahifani yangilang.'**
  String get sellerWorkErrActiveOrderNotFound;

  /// No description provided for @sellerWorkErrReviewAlreadyOpen.
  ///
  /// In uz, this message translates to:
  /// **'Bu buyurtma bo\'yicha bekor qilish so\'rovi allaqachon ochiq.'**
  String get sellerWorkErrReviewAlreadyOpen;

  /// No description provided for @sellerWorkErrCallcenterRoleRequired.
  ///
  /// In uz, this message translates to:
  /// **'Bu navbat faqat Call-markaz operatorlari uchun. Kirish kerak bo\'lsa, administratorga murojaat qiling.'**
  String get sellerWorkErrCallcenterRoleRequired;

  /// No description provided for @sellerWorkAreaCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoiy ishlar'**
  String get sellerWorkAreaCriminal;

  /// No description provided for @sellerWorkAreaEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy ishlar'**
  String get sellerWorkAreaEconomic;

  /// No description provided for @sellerWorkAreaCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik ishlari'**
  String get sellerWorkAreaCivil;

  /// No description provided for @sellerWorkAreaFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila ishlari'**
  String get sellerWorkAreaFamily;

  /// No description provided for @sellerWorkAreaLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat nizolari'**
  String get sellerWorkAreaLabor;

  /// No description provided for @sellerWorkAreaAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get sellerWorkAreaAdministrative;

  /// No description provided for @sellerWorkAreaTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq nizolari'**
  String get sellerWorkAreaTax;

  /// No description provided for @sellerWorkKindUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor'**
  String get sellerWorkKindUrgent;

  /// No description provided for @sellerWorkKindDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get sellerWorkKindDocuments;

  /// No description provided for @sellerWorkDueOn.
  ///
  /// In uz, this message translates to:
  /// **'Topshirish: {date}'**
  String sellerWorkDueOn(String date);

  /// No description provided for @sellerWorkOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat o\'tdi'**
  String get sellerWorkOverdue;

  /// No description provided for @sellerWorkOverdueSince.
  ///
  /// In uz, this message translates to:
  /// **'Muddat o\'tdi: {date}'**
  String sellerWorkOverdueSince(String date);

  /// No description provided for @sellerWorkDeadlinePaused.
  ///
  /// In uz, this message translates to:
  /// **'Muddat to\'xtatilgan'**
  String get sellerWorkDeadlinePaused;

  /// No description provided for @sellerWorkLeadInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxatini to\'ldiring va tayyor natijani mijozga topshiring.'**
  String get sellerWorkLeadInProgress;

  /// No description provided for @sellerWorkClientRating.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bahosi'**
  String get sellerWorkClientRating;

  /// No description provided for @sellerWorkDeliverLeft.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlashdan oldin {n} ta majburiy band qoldi'**
  String sellerWorkDeliverLeft(int n);

  /// No description provided for @sellerWorkAcceptConfirmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani qabul qilasizmi?'**
  String get sellerWorkAcceptConfirmTitle;

  /// No description provided for @sellerWorkAcceptConfirmText.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilsangiz, buyurtma sizga biriktiriladi va mijoz bilan xavfsiz chat ochiladi.'**
  String get sellerWorkAcceptConfirmText;

  /// No description provided for @sellerWorkAcceptConfirmYes.
  ///
  /// In uz, this message translates to:
  /// **'Ha, qabul qilish'**
  String get sellerWorkAcceptConfirmYes;

  /// No description provided for @sellerWorkDetailsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tafsilotlar'**
  String get sellerWorkDetailsTitle;

  /// No description provided for @sellerWorkAcceptedText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma sizga biriktirildi. Ishni boshlashingiz mumkin.'**
  String get sellerWorkAcceptedText;

  /// No description provided for @sellerWorkDeclinedText.
  ///
  /// In uz, this message translates to:
  /// **'Taklif boshqa mutaxassislarga yuboriladi.'**
  String get sellerWorkDeclinedText;

  /// No description provided for @sellerWorkUrgentStepDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get sellerWorkUrgentStepDone;

  /// No description provided for @sellerWorkDocDeliveredText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat mijozga yuborildi. U uni ilovada yuklab olishi mumkin.'**
  String get sellerWorkDocDeliveredText;

  /// No description provided for @sellerWorkShowLess.
  ///
  /// In uz, this message translates to:
  /// **'Yig\'ish'**
  String get sellerWorkShowLess;

  /// No description provided for @sellerWorkCaseDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String sellerWorkCaseDue(String date);

  /// No description provided for @sellerWorkLiveHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati'**
  String get sellerWorkLiveHeadline;

  /// No description provided for @sellerWorkLiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmaga javob bering'**
  String get sellerWorkLiveTitle;

  /// No description provided for @sellerWorkLiveLeft.
  ///
  /// In uz, this message translates to:
  /// **'qoldi'**
  String get sellerWorkLiveLeft;

  /// No description provided for @sellerWorkLiveAnswered.
  ///
  /// In uz, this message translates to:
  /// **'Javob berildi'**
  String get sellerWorkLiveAnswered;

  /// No description provided for @sellerWorkLiveExpired.
  ///
  /// In uz, this message translates to:
  /// **'Javob muddati tugadi'**
  String get sellerWorkLiveExpired;

  /// No description provided for @sellerWorkOrdersEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali buyurtma yo\'q'**
  String get sellerWorkOrdersEmptyTitle;

  /// No description provided for @sellerWorkAiQuestionsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga savollar · TH AI'**
  String get sellerWorkAiQuestionsTitle;

  /// No description provided for @sellerWorkAiQuestionsSummary.
  ///
  /// In uz, this message translates to:
  /// **'Ish uchun qaysi ma\'lumot kerakligini taklif qiladi'**
  String get sellerWorkAiQuestionsSummary;

  /// No description provided for @sellerWorkAiQuestionsLead.
  ///
  /// In uz, this message translates to:
  /// **'TH AI buyurtma bo\'yicha mijozga beriladigan aniqlovchi savollarni tayyorlaydi.'**
  String get sellerWorkAiQuestionsLead;

  /// No description provided for @sellerWorkAiQuestionsMake.
  ///
  /// In uz, this message translates to:
  /// **'Savollarni tayyorlash'**
  String get sellerWorkAiQuestionsMake;

  /// No description provided for @sellerWorkAiQuestionsLoading.
  ///
  /// In uz, this message translates to:
  /// **'TH AI savollarni tayyorlamoqda. Bu 20 soniyagacha davom etishi mumkin.'**
  String get sellerWorkAiQuestionsLoading;

  /// No description provided for @sellerWorkAiQuestionsHint.
  ///
  /// In uz, this message translates to:
  /// **'Keraklisini belgilang. Ular chatdagi yozish maydoniga tushadi, tahrirlab o\'zingiz yuborasiz.'**
  String get sellerWorkAiQuestionsHint;

  /// No description provided for @sellerWorkAiQuestionsToChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatga qo\'yish · {n}'**
  String sellerWorkAiQuestionsToChat(int n);

  /// No description provided for @sellerWorkUrgentPanelOthers.
  ///
  /// In uz, this message translates to:
  /// **'Guruhdagi boshqa advokatlar: {names}'**
  String sellerWorkUrgentPanelOthers(String names);

  /// No description provided for @sellerWorkUrgentPanelYou.
  ///
  /// In uz, this message translates to:
  /// **'{name} (siz)'**
  String sellerWorkUrgentPanelYou(String name);

  /// No description provided for @sellerWorkToastReadyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma tasdiqlandi'**
  String get sellerWorkToastReadyTitle;

  /// No description provided for @sellerWorkToastReadyText.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmani ochib, keyingi qadamni ko\'ring.'**
  String get sellerWorkToastReadyText;

  /// No description provided for @sellerWorkToastReworkTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish qayta ochildi'**
  String get sellerWorkToastReworkTitle;

  /// No description provided for @sellerWorkToastReworkText.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat asosli topildi. Buyurtma «Bajarilgan»dan «Jarayonda»ga qaytdi. Ishni qayta bajaring.'**
  String get sellerWorkToastReworkText;

  /// No description provided for @sellerWorkToastComplaintClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat yopildi'**
  String get sellerWorkToastComplaintClosedTitle;

  /// No description provided for @sellerWorkToastComplaintClosedText.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat asossiz topildi.'**
  String get sellerWorkToastComplaintClosedText;

  /// No description provided for @sellerWorkToastComplaintOtherTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyat bo\'yicha qaror chiqdi'**
  String get sellerWorkToastComplaintOtherTitle;

  /// No description provided for @sellerWorkToastComplaintOtherText.
  ///
  /// In uz, this message translates to:
  /// **'Qarorni buyurtma sahifasida ko\'ring.'**
  String get sellerWorkToastComplaintOtherText;

  /// No description provided for @sellerWorkToastReviewCreatedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi ko\'rib chiqilmoqda'**
  String get sellerWorkToastReviewCreatedTitle;

  /// No description provided for @sellerWorkToastReviewCreatedText.
  ///
  /// In uz, this message translates to:
  /// **'Operator so\'rovni ko\'rib chiqadi. Muddat to\'xtatildi.'**
  String get sellerWorkToastReviewCreatedText;

  /// No description provided for @sellerWorkToastReviewResolvedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish so\'rovi hal qilindi'**
  String get sellerWorkToastReviewResolvedTitle;

  /// No description provided for @sellerWorkToastReviewContinue.
  ///
  /// In uz, this message translates to:
  /// **'Ish davom etadi.'**
  String get sellerWorkToastReviewContinue;

  /// No description provided for @sellerWorkToastReviewCancel.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma bekor qilindi.'**
  String get sellerWorkToastReviewCancel;

  /// No description provided for @sellerWorkToastReviewReassign.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma boshqa ijrochiga o\'tkazildi.'**
  String get sellerWorkToastReviewReassign;

  /// No description provided for @sellerWorkToastReviewOther.
  ///
  /// In uz, this message translates to:
  /// **'Qaror tafsilotlarini buyurtmada ko\'ring.'**
  String get sellerWorkToastReviewOther;

  /// No description provided for @sellerWorkToastReviewChat.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama uchun operator bilan alohida chat ochildi.'**
  String get sellerWorkToastReviewChat;

  /// No description provided for @sellerWorkToastChatOpenedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama ochildi'**
  String get sellerWorkToastChatOpenedTitle;

  /// No description provided for @sellerWorkToastChatOpenedText.
  ///
  /// In uz, this message translates to:
  /// **'Call-markaz bekor qilish bo\'yicha alohida muhokama ochdi.'**
  String get sellerWorkToastChatOpenedText;

  /// No description provided for @sellerWorkToastChatClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama yopildi'**
  String get sellerWorkToastChatClosedTitle;

  /// No description provided for @sellerWorkToastChatClosedText.
  ///
  /// In uz, this message translates to:
  /// **'Muhokama tarixi o\'qish uchun qoldi.'**
  String get sellerWorkToastChatClosedText;

  /// No description provided for @sellerWorkToastReassignTitle.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma qayta biriktirildi'**
  String get sellerWorkToastReassignTitle;

  /// No description provided for @sellerWorkToastReassignText.
  ///
  /// In uz, this message translates to:
  /// **'Operator buyurtmani qayta biriktirdi. Holatini buyurtma sahifasida ko\'ring.'**
  String get sellerWorkToastReassignText;

  /// No description provided for @sellerWorkPhaseReady.
  ///
  /// In uz, this message translates to:
  /// **'Ishga tayyor'**
  String get sellerWorkPhaseReady;

  /// No description provided for @sellerWorkOrderReady.
  ///
  /// In uz, this message translates to:
  /// **'Ishga tayyor'**
  String get sellerWorkOrderReady;

  /// No description provided for @sellerWorkOrderPreparing.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get sellerWorkOrderPreparing;

  /// No description provided for @sellerWorkPhoneAfterConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma tasdiqlangach ochiladi'**
  String get sellerWorkPhoneAfterConfirm;

  /// No description provided for @sellerWorkV3UrgentPageTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor so\'rov'**
  String get sellerWorkV3UrgentPageTitle;

  /// No description provided for @sellerWorkV3CaseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get sellerWorkV3CaseTitle;

  /// No description provided for @sellerWorkV3CreatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yaratildi: {date}'**
  String sellerWorkV3CreatedAt(String date);

  /// No description provided for @sellerWorkV3RequestedAt.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov: {date}'**
  String sellerWorkV3RequestedAt(String date);

  /// No description provided for @sellerWorkV3ClientNeed.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz so\'rovi'**
  String get sellerWorkV3ClientNeed;

  /// No description provided for @sellerWorkV3UrgentAssigned.
  ///
  /// In uz, this message translates to:
  /// **'Sizga biriktirildi'**
  String get sellerWorkV3UrgentAssigned;

  /// No description provided for @sellerWorkV3UrgentChatText.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz chatda javobingizni kutmoqda'**
  String get sellerWorkV3UrgentChatText;

  /// No description provided for @sellerWorkV3UrgentScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv belgilandi'**
  String get sellerWorkV3UrgentScheduled;

  /// No description provided for @sellerWorkV3UrgentActive.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya davom etmoqda'**
  String get sellerWorkV3UrgentActive;

  /// No description provided for @sellerWorkV3UrgentDone.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya yakunlandi'**
  String get sellerWorkV3UrgentDone;

  /// No description provided for @sellerWorkV3UrgentDetails.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov tafsilotlari'**
  String get sellerWorkV3UrgentDetails;

  /// No description provided for @sellerWorkV3Channel.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa turi'**
  String get sellerWorkV3Channel;

  /// No description provided for @sellerWorkV3MeetingLength.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davomiyligi'**
  String get sellerWorkV3MeetingLength;

  /// No description provided for @sellerWorkV3MeetingNote.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv izohi'**
  String get sellerWorkV3MeetingNote;

  /// No description provided for @sellerWorkV3ClientPhone.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz telefoni'**
  String get sellerWorkV3ClientPhone;

  /// No description provided for @sellerWorkV3History.
  ///
  /// In uz, this message translates to:
  /// **'Jarayon tarixi'**
  String get sellerWorkV3History;

  /// No description provided for @sellerWorkV3Optional.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy'**
  String get sellerWorkV3Optional;

  /// No description provided for @sellerWorkV3Note.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get sellerWorkV3Note;

  /// No description provided for @sellerWorkV3Completing.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlanmoqda…'**
  String get sellerWorkV3Completing;

  /// No description provided for @sellerWorkV3Saving.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanmoqda…'**
  String get sellerWorkV3Saving;

  /// No description provided for @sellerWorkV3Sending.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilmoqda…'**
  String get sellerWorkV3Sending;

  /// No description provided for @sellerWorkV3DocNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi so\'rov'**
  String get sellerWorkV3DocNew;

  /// No description provided for @sellerWorkV3DocPrepare.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni tayyorlang'**
  String get sellerWorkV3DocPrepare;

  /// No description provided for @sellerWorkV3DocPrepareText.
  ///
  /// In uz, this message translates to:
  /// **'Shablonni yuklab oling, Word\'da tayyorlang va mijozga yuboring'**
  String get sellerWorkV3DocPrepareText;

  /// No description provided for @sellerWorkV3DocLegacyText.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor DOCX ni yuklang va mijozga yuboring'**
  String get sellerWorkV3DocLegacyText;

  /// No description provided for @sellerWorkV3DocSteps.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni topshirish'**
  String get sellerWorkV3DocSteps;

  /// No description provided for @sellerWorkV3DocStep1.
  ///
  /// In uz, this message translates to:
  /// **'Shablonni yuklab oling'**
  String get sellerWorkV3DocStep1;

  /// No description provided for @sellerWorkV3DocStep1Text.
  ///
  /// In uz, this message translates to:
  /// **'Word\'da oching va mijoz ma\'lumotlari bilan to\'ldiring'**
  String get sellerWorkV3DocStep1Text;

  /// No description provided for @sellerWorkV3DocStep2.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor DOCX ni tanlang'**
  String get sellerWorkV3DocStep2;

  /// No description provided for @sellerWorkV3DocStep2Text.
  ///
  /// In uz, this message translates to:
  /// **'Faqat .docx fayl qabul qilinadi'**
  String get sellerWorkV3DocStep2Text;

  /// No description provided for @sellerWorkV3DocStep3.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga yuboring'**
  String get sellerWorkV3DocStep3;

  /// No description provided for @sellerWorkV3DocStep3Text.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat darhol mijozning ilovasida chiqadi'**
  String get sellerWorkV3DocStep3Text;

  /// No description provided for @sellerWorkV3DocChangeFile.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa fayl tanlash'**
  String get sellerWorkV3DocChangeFile;

  /// No description provided for @sellerWorkV3DocClientData.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz ma\'lumotlari'**
  String get sellerWorkV3DocClientData;

  /// No description provided for @sellerWorkV3DocMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bilan uchrashuv'**
  String get sellerWorkV3DocMeeting;

  /// No description provided for @sellerWorkV3DocEditor.
  ///
  /// In uz, this message translates to:
  /// **'Muharrirdagi hujjat'**
  String get sellerWorkV3DocEditor;

  /// No description provided for @sellerWorkV3DocEditorWeb.
  ///
  /// In uz, this message translates to:
  /// **'Veb-saytdagi muharrir'**
  String get sellerWorkV3DocEditorWeb;

  /// No description provided for @sellerWorkV3DocEditorDraft.
  ///
  /// In uz, this message translates to:
  /// **'Matnli qoralama'**
  String get sellerWorkV3DocEditorDraft;

  /// No description provided for @sellerWorkV3DocEditorWebText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni veb-saytdagi muharrirda tahrirlagan bo\'lsangiz, uni shu yerdan mijozga yuboring.'**
  String get sellerWorkV3DocEditorWebText;

  /// No description provided for @sellerWorkV3DocEditorDraftText.
  ///
  /// In uz, this message translates to:
  /// **'Matnni shu yerda yozib, mijozga yuborishingiz mumkin.'**
  String get sellerWorkV3DocEditorDraftText;

  /// No description provided for @sellerWorkV3Draft.
  ///
  /// In uz, this message translates to:
  /// **'Qoralama'**
  String get sellerWorkV3Draft;

  /// No description provided for @sellerWorkV3CaseUpdate.
  ///
  /// In uz, this message translates to:
  /// **'Holat va bosqichni yangilash'**
  String get sellerWorkV3CaseUpdate;

  /// No description provided for @sellerWorkV3CaseDetails.
  ///
  /// In uz, this message translates to:
  /// **'Ish tafsilotlari'**
  String get sellerWorkV3CaseDetails;

  /// No description provided for @sellerWorkV3CaseOrder.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'langan buyurtma'**
  String get sellerWorkV3CaseOrder;

  /// No description provided for @sellerWorkV3CaseOrderSummary.
  ///
  /// In uz, this message translates to:
  /// **'Holat tarixi va keyingi qadam'**
  String get sellerWorkV3CaseOrderSummary;

  /// No description provided for @sellerWorkV3CaseMoveLead.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtma holati «{status}» ga o\'zgaradi.'**
  String sellerWorkV3CaseMoveLead(String status);

  /// No description provided for @sellerWorkV3NextStep.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi qadam'**
  String get sellerWorkV3NextStep;

  /// No description provided for @sellerWorkV3CaseType.
  ///
  /// In uz, this message translates to:
  /// **'Ish turi'**
  String get sellerWorkV3CaseType;

  /// No description provided for @sellerWorkV3UrgentStepRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get sellerWorkV3UrgentStepRequest;

  /// No description provided for @sellerWorkV3UrgentStepMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt'**
  String get sellerWorkV3UrgentStepMeeting;

  /// No description provided for @sellerWorkV3UrgentStepWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sellerWorkV3UrgentStepWork;

  /// No description provided for @sellerWorkV3UrgentStepResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get sellerWorkV3UrgentStepResult;

  /// No description provided for @sellerWorkV3DocStepNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get sellerWorkV3DocStepNew;

  /// No description provided for @sellerWorkV3DocStepTaken.
  ///
  /// In uz, this message translates to:
  /// **'Olindi'**
  String get sellerWorkV3DocStepTaken;

  /// No description provided for @sellerWorkV3DocStepReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get sellerWorkV3DocStepReady;

  /// No description provided for @sellerWorkV3DocStepSent.
  ///
  /// In uz, this message translates to:
  /// **'Mijozda'**
  String get sellerWorkV3DocStepSent;

  /// No description provided for @sellerWorkV3DocEditorSend.
  ///
  /// In uz, this message translates to:
  /// **'Shu hujjatni yuborish'**
  String get sellerWorkV3DocEditorSend;

  /// No description provided for @sellerWorkV3CaseTools.
  ///
  /// In uz, this message translates to:
  /// **'Majlis, vazifa va fayllar'**
  String get sellerWorkV3CaseTools;

  /// No description provided for @sellerWorkV3CaseToolsSummary.
  ///
  /// In uz, this message translates to:
  /// **'Shu ish bo\'yicha kalendar, vazifalar va fayllar'**
  String get sellerWorkV3CaseToolsSummary;

  /// No description provided for @sellerWorkV3CaseHearingAdd.
  ///
  /// In uz, this message translates to:
  /// **'Sud majlisini qo\'shish'**
  String get sellerWorkV3CaseHearingAdd;

  /// No description provided for @sellerWorkV3CaseTasks.
  ///
  /// In uz, this message translates to:
  /// **'Ish vazifalari'**
  String get sellerWorkV3CaseTasks;

  /// «Sozlamalar» sahifasi (yon menyudan) va yon menyudagi qator nomi.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsHubTitle;

  /// No description provided for @settingsHubLead.
  ///
  /// In uz, this message translates to:
  /// **'Hisob, xavfsizlik va ilova sozlamalari bir joyda.'**
  String get settingsHubLead;

  /// No description provided for @settingsHubGroupAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisob'**
  String get settingsHubGroupAccount;

  /// No description provided for @settingsHubGroupApp.
  ///
  /// In uz, this message translates to:
  /// **'Ilova'**
  String get settingsHubGroupApp;

  /// No description provided for @settingsHubGroupLegal.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy'**
  String get settingsHubGroupLegal;

  /// No description provided for @settingsHubPersonalHint.
  ///
  /// In uz, this message translates to:
  /// **'Ism, telefon va e-pochta'**
  String get settingsHubPersonalHint;

  /// No description provided for @settingsHubOtpHint.
  ///
  /// In uz, this message translates to:
  /// **'Kod qayerga kelishini tanlang'**
  String get settingsHubOtpHint;

  /// No description provided for @settingsHubSessionsHint.
  ///
  /// In uz, this message translates to:
  /// **'Hisobingizga kirgan qurilmalar'**
  String get settingsHubSessionsHint;

  /// No description provided for @settingsHubNotificationsHint.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi xabarlar kelishini tanlang'**
  String get settingsHubNotificationsHint;

  /// No description provided for @settingsHubLegalHint.
  ///
  /// In uz, this message translates to:
  /// **'Shartlar, maxfiylik va roziliklar'**
  String get settingsHubLegalHint;

  /// No description provided for @settingsHubPresence.
  ///
  /// In uz, this message translates to:
  /// **'Onlayn holatim'**
  String get settingsHubPresence;

  /// No description provided for @settingsHubPresenceOn.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatdoshlar onlayn ekaningizni va oxirgi kirgan vaqtingizni ko\'radi'**
  String get settingsHubPresenceOn;

  /// No description provided for @settingsHubPresenceOff.
  ///
  /// In uz, this message translates to:
  /// **'Yashirilgan. Suhbatdoshlar faqat taxminan qachon bo\'lganingizni ko\'radi'**
  String get settingsHubPresenceOff;

  /// No description provided for @settingsHubPresenceFailed.
  ///
  /// In uz, this message translates to:
  /// **'Saqlab bo\'lmadi. Qayta urinib ko\'ring'**
  String get settingsHubPresenceFailed;

  /// No description provided for @shareTargetTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qayerga saqlaymiz?'**
  String get shareTargetTitle;

  /// No description provided for @shareTargetScans.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlarimga'**
  String get shareTargetScans;

  /// No description provided for @shareTargetScansHint.
  ///
  /// In uz, this message translates to:
  /// **'Faqat shu telefonda'**
  String get shareTargetScansHint;

  /// No description provided for @shareTargetFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarimga'**
  String get shareTargetFiles;

  /// No description provided for @shareTargetFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'Ish fayllari — papkani tanlaysiz'**
  String get shareTargetFilesHint;

  /// No description provided for @shareTargetChatSeller.
  ///
  /// In uz, this message translates to:
  /// **'Mijozga yuborish (chat)'**
  String get shareTargetChatSeller;

  /// No description provided for @shareTargetChatClient.
  ///
  /// In uz, this message translates to:
  /// **'Chatga yuborish'**
  String get shareTargetChatClient;

  /// No description provided for @shareTargetChatHint.
  ///
  /// In uz, this message translates to:
  /// **'Chatni tanlaysiz, fayl yuborishga tayyor turadi'**
  String get shareTargetChatHint;

  /// No description provided for @shareIncomingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fayl qabul qilindi'**
  String get shareIncomingTitle;

  /// No description provided for @shareIncomingCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta fayl}}'**
  String shareIncomingCount(int count);

  /// No description provided for @shareFolderBar.
  ///
  /// In uz, this message translates to:
  /// **'Papkani tanlang'**
  String get shareFolderBar;

  /// No description provided for @shareUploadHere.
  ///
  /// In uz, this message translates to:
  /// **'Shu yerga yuklash'**
  String get shareUploadHere;

  /// No description provided for @shareChatsBar.
  ///
  /// In uz, this message translates to:
  /// **'Fayl yuboriladigan chatni tanlang'**
  String get shareChatsBar;

  /// No description provided for @shareCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get shareCancel;

  /// No description provided for @shareSignInFirst.
  ///
  /// In uz, this message translates to:
  /// **'Faylni yuborish uchun avval hisobingizga kiring'**
  String get shareSignInFirst;

  /// No description provided for @sheetsReopenLabel.
  ///
  /// In uz, this message translates to:
  /// **'Izoh'**
  String get sheetsReopenLabel;

  /// No description provided for @sheetsReopenHelp.
  ///
  /// In uz, this message translates to:
  /// **'Ixtiyoriy: nima hal bo\'lmaganini yozing. Shunda operator tezroq yordam beradi.'**
  String get sheetsReopenHelp;

  /// No description provided for @sheetsReopenBusy.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ochilmoqda…'**
  String get sheetsReopenBusy;

  /// No description provided for @shellHome.
  ///
  /// In uz, this message translates to:
  /// **'Bosh sahifa'**
  String get shellHome;

  /// No description provided for @shellChats.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get shellChats;

  /// No description provided for @shellOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get shellOrders;

  /// No description provided for @shellProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get shellProfile;

  /// No description provided for @shellCabinet.
  ///
  /// In uz, this message translates to:
  /// **'Bosh sahifa'**
  String get shellCabinet;

  /// No description provided for @shellRequests.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get shellRequests;

  /// No description provided for @shellServices.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get shellServices;

  /// No description provided for @shellAiTab.
  ///
  /// In uz, this message translates to:
  /// **'AI'**
  String get shellAiTab;

  /// No description provided for @sosTitle.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam'**
  String get sosTitle;

  /// No description provided for @sosLead.
  ///
  /// In uz, this message translates to:
  /// **'Hibsga olinganda, tintuv yoki sud jarayonida shoshilinch yuridik yordam kerak bo\'lsa, ishonch telefonimizga qo\'ng\'iroq qiling.'**
  String get sosLead;

  /// No description provided for @sosCallNow.
  ///
  /// In uz, this message translates to:
  /// **'Hoziroq qo\'ng\'iroq qiling'**
  String get sosCallNow;

  /// No description provided for @sosCallFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilib bo\'lmadi. Raqamni qo\'lda tering: {phone}'**
  String sosCallFailed(String phone);

  /// No description provided for @sosCatArrest.
  ///
  /// In uz, this message translates to:
  /// **'Hibsga olindi'**
  String get sosCatArrest;

  /// No description provided for @sosCatPolice.
  ///
  /// In uz, this message translates to:
  /// **'Politsiya chaqirdi'**
  String get sosCatPolice;

  /// No description provided for @sosCatCourt.
  ///
  /// In uz, this message translates to:
  /// **'Sud jarayoni'**
  String get sosCatCourt;

  /// No description provided for @sosCatSearch.
  ///
  /// In uz, this message translates to:
  /// **'Tintuv'**
  String get sosCatSearch;

  /// No description provided for @sosCatContract.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch shartnoma'**
  String get sosCatContract;

  /// No description provided for @sosCatOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get sosCatOther;

  /// No description provided for @sosOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get sosOpenChat;

  /// No description provided for @sosHistoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Murojaatlarim'**
  String get sosHistoryTitle;

  /// No description provided for @sosHistoryEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali murojaat yo\'q.'**
  String get sosHistoryEmpty;

  /// No description provided for @sosHistoryLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Advokat: {name}'**
  String sosHistoryLawyer(String name);

  /// No description provided for @sosStatusRinging.
  ///
  /// In uz, this message translates to:
  /// **'Operator chaqirilmoqda'**
  String get sosStatusRinging;

  /// No description provided for @sosStatusAssigned.
  ///
  /// In uz, this message translates to:
  /// **'Advokat biriktirildi'**
  String get sosStatusAssigned;

  /// No description provided for @sosStatusOnTheWay.
  ///
  /// In uz, this message translates to:
  /// **'Advokat yo\'lda'**
  String get sosStatusOnTheWay;

  /// No description provided for @sosStatusArrived.
  ///
  /// In uz, this message translates to:
  /// **'Advokat yetib keldi'**
  String get sosStatusArrived;

  /// No description provided for @sosStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get sosStatusInProgress;

  /// No description provided for @sosStatusDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get sosStatusDone;

  /// No description provided for @sosStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get sosStatusCancelled;

  /// No description provided for @sosStatusClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yopildi'**
  String get sosStatusClosed;

  /// No description provided for @supportTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yordam markazi'**
  String get supportTitle;

  /// No description provided for @supportNewChat.
  ///
  /// In uz, this message translates to:
  /// **'Yangi suhbat'**
  String get supportNewChat;

  /// No description provided for @supportActiveSection.
  ///
  /// In uz, this message translates to:
  /// **'Faol suhbatlar'**
  String get supportActiveSection;

  /// No description provided for @supportClosedSection.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan suhbatlar'**
  String get supportClosedSection;

  /// No description provided for @supportEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Operator bilan hali yozishmagansiz'**
  String get supportEmptyTitle;

  /// No description provided for @supportEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Savolingiz bo\'lsa, operatorga yozing. Javob shu yerda va bildirishnomalarda ko\'rinadi.'**
  String get supportEmptyText;

  /// No description provided for @supportUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Yordam xizmati hozircha ishlamayapti. Birozdan keyin qayta urinib ko\'ring.'**
  String get supportUnavailable;

  /// No description provided for @supportUntitled.
  ///
  /// In uz, this message translates to:
  /// **'Operator bilan chat'**
  String get supportUntitled;

  /// No description provided for @supportUnread.
  ///
  /// In uz, this message translates to:
  /// **'O\'qilmagan xabarlar: {count}'**
  String supportUnread(int count);

  /// No description provided for @supportTeamName.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya yordam'**
  String get supportTeamName;

  /// No description provided for @supportOperatorSoon.
  ///
  /// In uz, this message translates to:
  /// **'Operator tez orada ulanadi'**
  String get supportOperatorSoon;

  /// No description provided for @supportReplyFast.
  ///
  /// In uz, this message translates to:
  /// **'Odatda tez javob beramiz'**
  String get supportReplyFast;

  /// No description provided for @supportWaitingNote.
  ///
  /// In uz, this message translates to:
  /// **'Operator tez orada ulanadi. Javobi shu suhbatda ko\'rinadi.'**
  String get supportWaitingNote;

  /// No description provided for @supportUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch'**
  String get supportUrgent;

  /// No description provided for @supportUrgentHint.
  ///
  /// In uz, this message translates to:
  /// **'Masala kechiktirib bo\'lmaydigan bo\'lsa yoqing'**
  String get supportUrgentHint;

  /// No description provided for @supportOpened.
  ///
  /// In uz, this message translates to:
  /// **'Ochilgan: {date}'**
  String supportOpened(String date);

  /// No description provided for @supportStatusAiHandling.
  ///
  /// In uz, this message translates to:
  /// **'AI javob bermoqda'**
  String get supportStatusAiHandling;

  /// No description provided for @supportStatusWaitingOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator kutilmoqda'**
  String get supportStatusWaitingOperator;

  /// No description provided for @supportStatusClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Operator ulandi'**
  String get supportStatusClaimed;

  /// No description provided for @supportStatusTransferred.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazilgan'**
  String get supportStatusTransferred;

  /// No description provided for @supportStatusWaitingConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Tasdiq kutilmoqda'**
  String get supportStatusWaitingConfirm;

  /// No description provided for @supportStatusReopened.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ochilgan'**
  String get supportStatusReopened;

  /// No description provided for @supportStatusClosed.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get supportStatusClosed;

  /// No description provided for @supportStatusResolved.
  ///
  /// In uz, this message translates to:
  /// **'Hal qilingan'**
  String get supportStatusResolved;

  /// No description provided for @supportStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilingan'**
  String get supportStatusCancelled;

  /// No description provided for @supportStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get supportStatusInProgress;

  /// No description provided for @supportStatusOpen.
  ///
  /// In uz, this message translates to:
  /// **'Ochiq'**
  String get supportStatusOpen;

  /// No description provided for @supportStatusNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi'**
  String get supportStatusNew;

  /// No description provided for @supportCategoryGeneral.
  ///
  /// In uz, this message translates to:
  /// **'Umumiy'**
  String get supportCategoryGeneral;

  /// No description provided for @supportCategoryMarketplace.
  ///
  /// In uz, this message translates to:
  /// **'Advokat topish'**
  String get supportCategoryMarketplace;

  /// No description provided for @supportCategoryDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get supportCategoryDocuments;

  /// No description provided for @supportCategoryUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor advokat'**
  String get supportCategoryUrgent;

  /// No description provided for @supportCategoryAccount.
  ///
  /// In uz, this message translates to:
  /// **'Hisob'**
  String get supportCategoryAccount;

  /// No description provided for @supportCategoryTechnical.
  ///
  /// In uz, this message translates to:
  /// **'Texnik muammo'**
  String get supportCategoryTechnical;

  /// No description provided for @supportRoleOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator'**
  String get supportRoleOperator;

  /// No description provided for @supportRoleAi.
  ///
  /// In uz, this message translates to:
  /// **'AI instruktor'**
  String get supportRoleAi;

  /// No description provided for @supportRoleSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim'**
  String get supportRoleSystem;

  /// No description provided for @supportRoleManager.
  ///
  /// In uz, this message translates to:
  /// **'Menejer'**
  String get supportRoleManager;

  /// No description provided for @supportRoleAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Admin'**
  String get supportRoleAdmin;

  /// No description provided for @supportRoleSales.
  ///
  /// In uz, this message translates to:
  /// **'Sotuv bo\'limi'**
  String get supportRoleSales;

  /// No description provided for @supportNewLead.
  ///
  /// In uz, this message translates to:
  /// **'Muammoni yozing. Operator shu suhbatda javob beradi.'**
  String get supportNewLead;

  /// No description provided for @supportFieldCategory.
  ///
  /// In uz, this message translates to:
  /// **'Nima haqida?'**
  String get supportFieldCategory;

  /// No description provided for @supportCategoryAuto.
  ///
  /// In uz, this message translates to:
  /// **'Matndan aniqlansin'**
  String get supportCategoryAuto;

  /// No description provided for @supportCategoryAutoHint.
  ///
  /// In uz, this message translates to:
  /// **'Mavzuni tanlamasangiz, uni matndan aniqlaymiz.'**
  String get supportCategoryAutoHint;

  /// No description provided for @supportCategoryDetected.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu matndan aniqlandi: {topic}'**
  String supportCategoryDetected(String topic);

  /// No description provided for @supportFieldMessage.
  ///
  /// In uz, this message translates to:
  /// **'Muammoni qisqacha yozing'**
  String get supportFieldMessage;

  /// No description provided for @supportMessageHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: hujjat yuklanmayapti'**
  String get supportMessageHint;

  /// No description provided for @supportMessageTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Kamida {min} ta belgi yozing'**
  String supportMessageTooShort(int min);

  /// No description provided for @supportSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Chatni boshlash'**
  String get supportSubmit;

  /// No description provided for @supportCreated.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat ochildi: {id}'**
  String supportCreated(String id);

  /// No description provided for @supportCreatedPlain.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat ochildi'**
  String get supportCreatedPlain;

  /// No description provided for @supportProcessText.
  ///
  /// In uz, this message translates to:
  /// **'Murojaatingizni operatorga yetkazyapmiz.'**
  String get supportProcessText;

  /// No description provided for @supportDoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Murojaat yuborildi'**
  String get supportDoneTitle;

  /// No description provided for @supportDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Murojaat raqami: {id}. Operator javobini shu suhbatda ko\'rasiz.'**
  String supportDoneText(String id);

  /// No description provided for @supportDoneTextPlain.
  ///
  /// In uz, this message translates to:
  /// **'Operator javobini shu suhbatda ko\'rasiz.'**
  String get supportDoneTextPlain;

  /// No description provided for @supportFbProcessText.
  ///
  /// In uz, this message translates to:
  /// **'Fikringizni jamoamizga yetkazyapmiz.'**
  String get supportFbProcessText;

  /// No description provided for @supportFbDoneText.
  ///
  /// In uz, this message translates to:
  /// **'Murojaat raqami: {id}. Ko\'rib chiqib, javob beramiz.'**
  String supportFbDoneText(String id);

  /// No description provided for @supportFbDoneTextPlain.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqib, javob beramiz.'**
  String get supportFbDoneTextPlain;

  /// No description provided for @supportLoadOlder.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi xabarlar'**
  String get supportLoadOlder;

  /// No description provided for @supportNoMessages.
  ///
  /// In uz, this message translates to:
  /// **'Hali xabar yo\'q'**
  String get supportNoMessages;

  /// No description provided for @supportNoMessagesText.
  ///
  /// In uz, this message translates to:
  /// **'Savolingizni yozing. Operator shu suhbatda javob beradi.'**
  String get supportNoMessagesText;

  /// No description provided for @supportComposerHint.
  ///
  /// In uz, this message translates to:
  /// **'Xabaringizni yozing…'**
  String get supportComposerHint;

  /// No description provided for @supportToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get supportToday;

  /// No description provided for @supportYesterday.
  ///
  /// In uz, this message translates to:
  /// **'Kecha'**
  String get supportYesterday;

  /// No description provided for @supportClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat yakunlandi'**
  String get supportClosedTitle;

  /// No description provided for @supportClosedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan vaqti: {date}'**
  String supportClosedAt(String date);

  /// No description provided for @supportResolution.
  ///
  /// In uz, this message translates to:
  /// **'Yakuniy xulosa'**
  String get supportResolution;

  /// No description provided for @supportNoResolution.
  ///
  /// In uz, this message translates to:
  /// **'Operator yakuniy xulosa qoldirmagan.'**
  String get supportNoResolution;

  /// No description provided for @supportReopen.
  ///
  /// In uz, this message translates to:
  /// **'Qayta ochish'**
  String get supportReopen;

  /// No description provided for @supportReopenReason.
  ///
  /// In uz, this message translates to:
  /// **'Nima hal bo\'lmadi? (ixtiyoriy)'**
  String get supportReopenReason;

  /// No description provided for @supportReopenHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: muammo hali ham hal bo\'lmadi'**
  String get supportReopenHint;

  /// No description provided for @supportReopenDo.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatni qayta ochish'**
  String get supportReopenDo;

  /// No description provided for @supportReopened.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat qayta ochildi. Operatorga yozishingiz mumkin'**
  String get supportReopened;

  /// No description provided for @supportReadOnly.
  ///
  /// In uz, this message translates to:
  /// **'Bu suhbat sizga tegishli emas. Uni faqat ko\'rish mumkin.'**
  String get supportReadOnly;

  /// No description provided for @supportMissingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat topilmadi'**
  String get supportMissingTitle;

  /// No description provided for @supportMissingText.
  ///
  /// In uz, this message translates to:
  /// **'Bu suhbat o\'chirilgan yoki sizga tegishli emas.'**
  String get supportMissingText;

  /// No description provided for @supportFileUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu faylni ilovada ochib bo\'lmaydi.'**
  String get supportFileUnavailable;

  /// No description provided for @supportLiveHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get supportLiveHeadline;

  /// No description provided for @supportLiveStepSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi'**
  String get supportLiveStepSent;

  /// No description provided for @supportLiveStepOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator ulandi'**
  String get supportLiveStepOperator;

  /// No description provided for @supportLiveStepResolved.
  ///
  /// In uz, this message translates to:
  /// **'Hal qilindi'**
  String get supportLiveStepResolved;

  /// No description provided for @supportLiveWaiting.
  ///
  /// In uz, this message translates to:
  /// **'Operator kutilmoqda'**
  String get supportLiveWaiting;

  /// No description provided for @supportLiveWaitingTimer.
  ///
  /// In uz, this message translates to:
  /// **'kutilmoqda'**
  String get supportLiveWaitingTimer;

  /// No description provided for @supportLiveAi.
  ///
  /// In uz, this message translates to:
  /// **'AI yordamchi javob bermoqda'**
  String get supportLiveAi;

  /// No description provided for @supportLiveClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Operator ulandi'**
  String get supportLiveClaimed;

  /// No description provided for @supportLiveTransferred.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa operatorga o\'tkazildi'**
  String get supportLiveTransferred;

  /// No description provided for @supportLiveReplied.
  ///
  /// In uz, this message translates to:
  /// **'Operator javob berdi'**
  String get supportLiveReplied;

  /// No description provided for @supportLiveConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Yechimni tasdiqlang'**
  String get supportLiveConfirm;

  /// No description provided for @supportLiveClosed.
  ///
  /// In uz, this message translates to:
  /// **'Murojaat yakunlandi'**
  String get supportLiveClosed;

  /// No description provided for @supportCallCenter.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq markazi'**
  String get supportCallCenter;

  /// No description provided for @supportHoursOpen.
  ///
  /// In uz, this message translates to:
  /// **'Hozir ish vaqti'**
  String get supportHoursOpen;

  /// No description provided for @supportHoursClosed.
  ///
  /// In uz, this message translates to:
  /// **'Hozir ish vaqti emas'**
  String get supportHoursClosed;

  /// No description provided for @supportHoursDayOff.
  ///
  /// In uz, this message translates to:
  /// **'Bugun dam olish kuni'**
  String get supportHoursDayOff;

  /// No description provided for @supportHoursSchedule.
  ///
  /// In uz, this message translates to:
  /// **'{days}, {start}–{end} (Toshkent vaqti)'**
  String supportHoursSchedule(String days, String start, String end);

  /// No description provided for @supportDayMon.
  ///
  /// In uz, this message translates to:
  /// **'Du'**
  String get supportDayMon;

  /// No description provided for @supportDayTue.
  ///
  /// In uz, this message translates to:
  /// **'Se'**
  String get supportDayTue;

  /// No description provided for @supportDayWed.
  ///
  /// In uz, this message translates to:
  /// **'Cho'**
  String get supportDayWed;

  /// No description provided for @supportDayThu.
  ///
  /// In uz, this message translates to:
  /// **'Pa'**
  String get supportDayThu;

  /// No description provided for @supportDayFri.
  ///
  /// In uz, this message translates to:
  /// **'Ju'**
  String get supportDayFri;

  /// No description provided for @supportDaySat.
  ///
  /// In uz, this message translates to:
  /// **'Sha'**
  String get supportDaySat;

  /// No description provided for @supportDaySun.
  ///
  /// In uz, this message translates to:
  /// **'Ya'**
  String get supportDaySun;

  /// No description provided for @supportCallUs.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish'**
  String get supportCallUs;

  /// No description provided for @supportCallUsFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni ochib bo\'lmadi. Raqamni o\'zingiz tering.'**
  String get supportCallUsFailed;

  /// No description provided for @supportSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatlardan qidirish'**
  String get supportSearchHint;

  /// No description provided for @supportSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get supportSearchClear;

  /// No description provided for @supportSearchEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mos suhbat topilmadi'**
  String get supportSearchEmptyTitle;

  /// No description provided for @supportSearchEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa so\'z bilan qidiring yoki qidiruvni tozalang.'**
  String get supportSearchEmptyText;

  /// No description provided for @supportCallIncoming.
  ///
  /// In uz, this message translates to:
  /// **'Kiruvchi qo\'ng\'iroq'**
  String get supportCallIncoming;

  /// No description provided for @supportCallAudio.
  ///
  /// In uz, this message translates to:
  /// **'Operator audio qo\'ng\'iroq qilmoqda'**
  String get supportCallAudio;

  /// No description provided for @supportCallVideo.
  ///
  /// In uz, this message translates to:
  /// **'Operator video qo\'ng\'iroq qilmoqda'**
  String get supportCallVideo;

  /// No description provided for @supportCallJoin.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shilish'**
  String get supportCallJoin;

  /// No description provided for @supportCallDismiss.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get supportCallDismiss;

  /// No description provided for @supportCallJoinFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqqa ulanib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get supportCallJoinFailed;

  /// No description provided for @supportFbTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xato va takliflar'**
  String get supportFbTitle;

  /// No description provided for @supportFbHeading.
  ///
  /// In uz, this message translates to:
  /// **'Xato yoki taklif yuborish'**
  String get supportFbHeading;

  /// No description provided for @supportFbLead.
  ///
  /// In uz, this message translates to:
  /// **'Ilovada nimadir noto\'g\'ri ishlasa yoki g\'oyangiz bo\'lsa, yozing. Har bir murojaatga raqam beriladi, javob yordam bo\'limiga keladi.'**
  String get supportFbLead;

  /// No description provided for @supportFbKind.
  ///
  /// In uz, this message translates to:
  /// **'Murojaat turi'**
  String get supportFbKind;

  /// No description provided for @supportFbKindBug.
  ///
  /// In uz, this message translates to:
  /// **'Xato'**
  String get supportFbKindBug;

  /// No description provided for @supportFbKindBugSub.
  ///
  /// In uz, this message translates to:
  /// **'Nimadir ishlamayapti'**
  String get supportFbKindBugSub;

  /// No description provided for @supportFbKindIdea.
  ///
  /// In uz, this message translates to:
  /// **'Taklif'**
  String get supportFbKindIdea;

  /// No description provided for @supportFbKindIdeaSub.
  ///
  /// In uz, this message translates to:
  /// **'Yangi g\'oya yoki yaxshilash'**
  String get supportFbKindIdeaSub;

  /// No description provided for @supportFbKindOther.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa'**
  String get supportFbKindOther;

  /// No description provided for @supportFbKindOtherSub.
  ///
  /// In uz, this message translates to:
  /// **'Savol yoki fikr'**
  String get supportFbKindOtherSub;

  /// No description provided for @supportFbSection.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi bo\'lim?'**
  String get supportFbSection;

  /// No description provided for @supportFbSubject.
  ///
  /// In uz, this message translates to:
  /// **'Qisqa mavzu'**
  String get supportFbSubject;

  /// No description provided for @supportFbSubjectHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: buyurtma sahifasi ochilmayapti'**
  String get supportFbSubjectHint;

  /// No description provided for @supportFbDetails.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil yozing'**
  String get supportFbDetails;

  /// No description provided for @supportFbDetailsHint.
  ///
  /// In uz, this message translates to:
  /// **'Nima qildingiz, nima kutdingiz va nima bo\'ldi?'**
  String get supportFbDetailsHint;

  /// No description provided for @supportFbNeedSubject.
  ///
  /// In uz, this message translates to:
  /// **'Mavzuni yozing (kamida 3 belgi)'**
  String get supportFbNeedSubject;

  /// No description provided for @supportFbNeedDetails.
  ///
  /// In uz, this message translates to:
  /// **'Batafsil yozing (kamida 10 belgi)'**
  String get supportFbNeedDetails;

  /// No description provided for @supportFbShot.
  ///
  /// In uz, this message translates to:
  /// **'Skrinshot (ixtiyoriy)'**
  String get supportFbShot;

  /// No description provided for @supportFbShotPick.
  ///
  /// In uz, this message translates to:
  /// **'Rasm biriktiring'**
  String get supportFbShotPick;

  /// No description provided for @supportFbShotHint.
  ///
  /// In uz, this message translates to:
  /// **'Galereyadan tanlang. Rasm siqib yuboriladi.'**
  String get supportFbShotHint;

  /// No description provided for @supportFbShotChoose.
  ///
  /// In uz, this message translates to:
  /// **'Rasm tanlash'**
  String get supportFbShotChoose;

  /// No description provided for @supportFbShotRemove.
  ///
  /// In uz, this message translates to:
  /// **'Olib tashlash'**
  String get supportFbShotRemove;

  /// No description provided for @supportFbShotBadType.
  ///
  /// In uz, this message translates to:
  /// **'Bu rasmni ochib bo\'lmadi. Boshqa rasm tanlang.'**
  String get supportFbShotBadType;

  /// No description provided for @supportFbShotTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Rasm juda katta (20 MB dan ortiq).'**
  String get supportFbShotTooBig;

  /// No description provided for @supportFbNotify.
  ///
  /// In uz, this message translates to:
  /// **'Javob tayyor bo\'lganda bildirishnoma yuborilsin'**
  String get supportFbNotify;

  /// No description provided for @supportFbEta.
  ///
  /// In uz, this message translates to:
  /// **'Odatda 1 ish kunida javob beramiz.'**
  String get supportFbEta;

  /// No description provided for @supportFbSend.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get supportFbSend;

  /// No description provided for @supportFbClear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get supportFbClear;

  /// No description provided for @supportFbSent.
  ///
  /// In uz, this message translates to:
  /// **'Murojaatingiz yuborildi: {id}'**
  String supportFbSent(String id);

  /// No description provided for @supportFbSentPlain.
  ///
  /// In uz, this message translates to:
  /// **'Murojaatingiz yuborildi'**
  String get supportFbSentPlain;

  /// No description provided for @supportFbList.
  ///
  /// In uz, this message translates to:
  /// **'Yuborilgan murojaatlar'**
  String get supportFbList;

  /// No description provided for @supportFbListEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali murojaat yubormagansiz'**
  String get supportFbListEmpty;

  /// No description provided for @supportFbListEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Yuborganingizdan keyin holati va javobi shu yerda ko\'rinadi.'**
  String get supportFbListEmptyText;

  /// No description provided for @supportFbListError.
  ///
  /// In uz, this message translates to:
  /// **'Murojaatlarni yuklab bo\'lmadi'**
  String get supportFbListError;

  /// No description provided for @supportFbInReview.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rib chiqilmoqda'**
  String get supportFbInReview;

  /// No description provided for @supportFbResolved.
  ///
  /// In uz, this message translates to:
  /// **'Hal qilindi'**
  String get supportFbResolved;

  /// No description provided for @supportFbTipsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yaxshi murojaat qanday yoziladi'**
  String get supportFbTipsTitle;

  /// No description provided for @supportFbTip1.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi sahifada va qaysi tugmani bosganingizni yozing.'**
  String get supportFbTip1;

  /// No description provided for @supportFbTip2.
  ///
  /// In uz, this message translates to:
  /// **'Kutgan natija va aslida nima bo\'lganini ajrating.'**
  String get supportFbTip2;

  /// No description provided for @supportFbTip3.
  ///
  /// In uz, this message translates to:
  /// **'Iloji bo\'lsa, skrinshot biriktiring. Shunda tezroq hal qilamiz.'**
  String get supportFbTip3;

  /// No description provided for @supportFbModDashboard.
  ///
  /// In uz, this message translates to:
  /// **'Bosh sahifa'**
  String get supportFbModDashboard;

  /// No description provided for @supportFbModSos.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch yordam'**
  String get supportFbModSos;

  /// No description provided for @supportFbModUrgent.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor navbatchi advokat'**
  String get supportFbModUrgent;

  /// No description provided for @supportFbModUrgentSeller.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor so\'rovlar'**
  String get supportFbModUrgentSeller;

  /// No description provided for @supportFbModServices.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get supportFbModServices;

  /// No description provided for @supportFbModServicesSeller.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlarim'**
  String get supportFbModServicesSeller;

  /// No description provided for @supportFbModLawyers.
  ///
  /// In uz, this message translates to:
  /// **'Mutaxassislar'**
  String get supportFbModLawyers;

  /// No description provided for @supportFbModAi.
  ///
  /// In uz, this message translates to:
  /// **'TH AI'**
  String get supportFbModAi;

  /// No description provided for @supportFbModWorks.
  ///
  /// In uz, this message translates to:
  /// **'Ishlarim'**
  String get supportFbModWorks;

  /// No description provided for @supportFbModOrders.
  ///
  /// In uz, this message translates to:
  /// **'Buyurtmalar'**
  String get supportFbModOrders;

  /// No description provided for @supportFbModDocRequests.
  ///
  /// In uz, this message translates to:
  /// **'Yuridik hujjatlarim'**
  String get supportFbModDocRequests;

  /// No description provided for @supportFbModDocRequestsSeller.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat so\'rovlari'**
  String get supportFbModDocRequestsSeller;

  /// No description provided for @supportFbModMessages.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlar'**
  String get supportFbModMessages;

  /// No description provided for @supportFbModSupport.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get supportFbModSupport;

  /// No description provided for @supportFbModProfile.
  ///
  /// In uz, this message translates to:
  /// **'Profil'**
  String get supportFbModProfile;

  /// No description provided for @supportFbModNewOrders.
  ///
  /// In uz, this message translates to:
  /// **'Yangi buyurtmalar'**
  String get supportFbModNewOrders;

  /// No description provided for @supportFbModCases.
  ///
  /// In uz, this message translates to:
  /// **'Mening ishlarim'**
  String get supportFbModCases;

  /// No description provided for @supportFbModClients.
  ///
  /// In uz, this message translates to:
  /// **'Mijozlar'**
  String get supportFbModClients;

  /// No description provided for @supportFbModCalendar.
  ///
  /// In uz, this message translates to:
  /// **'Kalendar'**
  String get supportFbModCalendar;

  /// No description provided for @supportFbModTasks.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar'**
  String get supportFbModTasks;

  /// No description provided for @supportFbModFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar'**
  String get supportFbModFiles;

  /// No description provided for @supportFbModOrganization.
  ///
  /// In uz, this message translates to:
  /// **'Tashkilot'**
  String get supportFbModOrganization;

  /// No description provided for @supportFbModDocuments.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get supportFbModDocuments;

  /// No description provided for @supportFbModMeetings.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvlar'**
  String get supportFbModMeetings;

  /// No description provided for @supportHelpTooltip.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get supportHelpTooltip;

  /// No description provided for @supportHelpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tushunmayapsizmi?'**
  String get supportHelpTitle;

  /// No description provided for @supportHelpLead.
  ///
  /// In uz, this message translates to:
  /// **'Operator shu sahifa bo\'yicha savolingizga javob beradi.'**
  String get supportHelpLead;

  /// No description provided for @supportHelpOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator bilan bog\'lanish'**
  String get supportHelpOperator;

  /// No description provided for @supportHelpFeedback.
  ///
  /// In uz, this message translates to:
  /// **'Xato yoki taklif yuborish'**
  String get supportHelpFeedback;

  /// No description provided for @tasksTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalarim'**
  String get tasksTitle;

  /// No description provided for @tasksAdd.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa qo\'shish'**
  String get tasksAdd;

  /// No description provided for @tasksFilterToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get tasksFilterToday;

  /// No description provided for @tasksStageTodo.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilishi kerak'**
  String get tasksStageTodo;

  /// No description provided for @tasksStageDoing.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get tasksStageDoing;

  /// No description provided for @tasksStageReview.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvda'**
  String get tasksStageReview;

  /// No description provided for @tasksStageDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get tasksStageDone;

  /// No description provided for @tasksSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa, ish yoki tavsif'**
  String get tasksSearchHint;

  /// No description provided for @tasksOnlyOpen.
  ///
  /// In uz, this message translates to:
  /// **'Faqat bajarilmaganlar'**
  String get tasksOnlyOpen;

  /// No description provided for @tasksEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa yo\'q'**
  String get tasksEmptyTitle;

  /// No description provided for @tasksEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifalar shu yerda ko\'rinadi.'**
  String get tasksEmptyText;

  /// No description provided for @tasksEmptyToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugunga hech narsa yo\'q'**
  String get tasksEmptyToday;

  /// No description provided for @tasksEmptyTodo.
  ///
  /// In uz, this message translates to:
  /// **'Qiladigan ish yo\'q'**
  String get tasksEmptyTodo;

  /// No description provided for @tasksEmptyDoing.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda hech narsa yo\'q'**
  String get tasksEmptyDoing;

  /// No description provided for @tasksEmptyReview.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvda hech narsa yo\'q'**
  String get tasksEmptyReview;

  /// No description provided for @tasksEmptyDone.
  ///
  /// In uz, this message translates to:
  /// **'Hali bajarilgani yo\'q'**
  String get tasksEmptyDone;

  /// No description provided for @tasksPriorityHigh.
  ///
  /// In uz, this message translates to:
  /// **'Yuqori'**
  String get tasksPriorityHigh;

  /// No description provided for @tasksPriorityMedium.
  ///
  /// In uz, this message translates to:
  /// **'O\'rta'**
  String get tasksPriorityMedium;

  /// No description provided for @tasksPriorityLow.
  ///
  /// In uz, this message translates to:
  /// **'Past'**
  String get tasksPriorityLow;

  /// No description provided for @tasksPriorityHighTag.
  ///
  /// In uz, this message translates to:
  /// **'Yuqori muhimlik'**
  String get tasksPriorityHighTag;

  /// No description provided for @tasksPriorityMediumTag.
  ///
  /// In uz, this message translates to:
  /// **'O\'rta muhimlik'**
  String get tasksPriorityMediumTag;

  /// No description provided for @tasksPriorityLowTag.
  ///
  /// In uz, this message translates to:
  /// **'Past muhimlik'**
  String get tasksPriorityLowTag;

  /// No description provided for @tasksDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: {date}'**
  String tasksDue(String date);

  /// No description provided for @tasksDueToday.
  ///
  /// In uz, this message translates to:
  /// **'Muddat: bugun'**
  String get tasksDueToday;

  /// No description provided for @tasksOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan · {date}'**
  String tasksOverdue(String date);

  /// No description provided for @tasksChecklistCount.
  ///
  /// In uz, this message translates to:
  /// **'Ro\'yxat {done}/{total}'**
  String tasksChecklistCount(int done, int total);

  /// No description provided for @tasksBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Bloklangan'**
  String get tasksBlocked;

  /// No description provided for @tasksBlockedHint.
  ///
  /// In uz, this message translates to:
  /// **'Kimdir yoki nimanidir kutmoqda'**
  String get tasksBlockedHint;

  /// No description provided for @tasksActionStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get tasksActionStart;

  /// No description provided for @tasksActionToReview.
  ///
  /// In uz, this message translates to:
  /// **'Tekshiruvga'**
  String get tasksActionToReview;

  /// No description provided for @tasksActionDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarildi'**
  String get tasksActionDone;

  /// No description provided for @tasksActionBack.
  ///
  /// In uz, this message translates to:
  /// **'«{stage}» bosqichiga qaytarish'**
  String tasksActionBack(String stage);

  /// No description provided for @tasksActionBlock.
  ///
  /// In uz, this message translates to:
  /// **'Bloklash'**
  String get tasksActionBlock;

  /// No description provided for @tasksActionUnblock.
  ///
  /// In uz, this message translates to:
  /// **'Davom ettirish'**
  String get tasksActionUnblock;

  /// No description provided for @tasksMore.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa amallar'**
  String get tasksMore;

  /// No description provided for @tasksDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani o\'chirasizmi?'**
  String get tasksDeleteTitle;

  /// No description provided for @tasksDeleteText.
  ///
  /// In uz, this message translates to:
  /// **'«{title}» vazifasi o\'chiriladi.'**
  String tasksDeleteText(String title);

  /// No description provided for @tasksDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa o\'chirildi'**
  String get tasksDeleted;

  /// No description provided for @tasksDeleteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa o\'chirilmadi'**
  String get tasksDeleteFailed;

  /// No description provided for @tasksMoveFailed.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa holati o\'zgarmadi'**
  String get tasksMoveFailed;

  /// No description provided for @tasksCheckFailed.
  ///
  /// In uz, this message translates to:
  /// **'Band belgilanmadi'**
  String get tasksCheckFailed;

  /// No description provided for @tasksForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu vazifalarni o\'zgartirishga ruxsat yo\'q.'**
  String get tasksForbidden;

  /// No description provided for @tasksReadOnlyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faqat ko\'rish'**
  String get tasksReadOnlyTitle;

  /// No description provided for @tasksCaseFilter.
  ///
  /// In uz, this message translates to:
  /// **'Ish: {title}'**
  String tasksCaseFilter(String title);

  /// No description provided for @tasksCaseFilterOff.
  ///
  /// In uz, this message translates to:
  /// **'Barcha vazifalar'**
  String get tasksCaseFilterOff;

  /// No description provided for @tasksCaseSelected.
  ///
  /// In uz, this message translates to:
  /// **'Tanlangan ish'**
  String get tasksCaseSelected;

  /// No description provided for @tasksFormNew.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa'**
  String get tasksFormNew;

  /// No description provided for @tasksFormEdit.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani tahrirlash'**
  String get tasksFormEdit;

  /// No description provided for @tasksGroupTask.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get tasksGroupTask;

  /// No description provided for @tasksGroupCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish'**
  String get tasksGroupCase;

  /// No description provided for @tasksGroupDetails.
  ///
  /// In uz, this message translates to:
  /// **'Tavsif'**
  String get tasksGroupDetails;

  /// No description provided for @tasksGroupChecklist.
  ///
  /// In uz, this message translates to:
  /// **'Nazorat ro\'yxati'**
  String get tasksGroupChecklist;

  /// No description provided for @tasksFieldTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nomi'**
  String get tasksFieldTitle;

  /// No description provided for @tasksFieldTitleHint.
  ///
  /// In uz, this message translates to:
  /// **'Nima qilish kerak'**
  String get tasksFieldTitleHint;

  /// No description provided for @tasksFieldPriority.
  ///
  /// In uz, this message translates to:
  /// **'Muhimlik'**
  String get tasksFieldPriority;

  /// No description provided for @tasksFieldDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddat'**
  String get tasksFieldDue;

  /// No description provided for @tasksDueNone.
  ///
  /// In uz, this message translates to:
  /// **'Belgilanmagan'**
  String get tasksDueNone;

  /// No description provided for @tasksDueClear.
  ///
  /// In uz, this message translates to:
  /// **'Muddatni olib tashlash'**
  String get tasksDueClear;

  /// No description provided for @tasksFieldCase.
  ///
  /// In uz, this message translates to:
  /// **'Ish nomi'**
  String get tasksFieldCase;

  /// No description provided for @tasksFieldCaseHint.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi ishga tegishli (ixtiyoriy)'**
  String get tasksFieldCaseHint;

  /// No description provided for @tasksCasePick.
  ///
  /// In uz, this message translates to:
  /// **'Ishlarim ro\'yxatidan tanlash'**
  String get tasksCasePick;

  /// No description provided for @tasksCaseSheet.
  ///
  /// In uz, this message translates to:
  /// **'Ishni tanlang'**
  String get tasksCaseSheet;

  /// No description provided for @tasksCaseLinked.
  ///
  /// In uz, this message translates to:
  /// **'Ishlarim ro\'yxatidan'**
  String get tasksCaseLinked;

  /// No description provided for @tasksCaseUnlink.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lanishni olib tashlash'**
  String get tasksCaseUnlink;

  /// No description provided for @tasksCasesFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ishlar ro\'yxatini yuklab bo\'lmadi'**
  String get tasksCasesFailed;

  /// No description provided for @tasksFieldDescriptionHint.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shimcha ma\'lumot'**
  String get tasksFieldDescriptionHint;

  /// No description provided for @tasksChecklistHint.
  ///
  /// In uz, this message translates to:
  /// **'Band matni'**
  String get tasksChecklistHint;

  /// No description provided for @tasksChecklistAdd.
  ///
  /// In uz, this message translates to:
  /// **'Band qo\'shish'**
  String get tasksChecklistAdd;

  /// No description provided for @tasksChecklistRemove.
  ///
  /// In uz, this message translates to:
  /// **'Bandni olib tashlash'**
  String get tasksChecklistRemove;

  /// No description provided for @tasksChecklistDone.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilgan'**
  String get tasksChecklistDone;

  /// No description provided for @tasksCreated.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa qo\'shildi'**
  String get tasksCreated;

  /// No description provided for @tasksSaved.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa saqlandi'**
  String get tasksSaved;

  /// No description provided for @tasksErrTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa nomini yozing'**
  String get tasksErrTitle;

  /// No description provided for @tasksDetailTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa'**
  String get tasksDetailTitle;

  /// No description provided for @tasksCreatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yaratilgan: {date}'**
  String tasksCreatedAt(String date);

  /// No description provided for @tasksUpdatedAt.
  ///
  /// In uz, this message translates to:
  /// **'Yangilangan: {date}'**
  String tasksUpdatedAt(String date);

  /// No description provided for @tasksOpenCase.
  ///
  /// In uz, this message translates to:
  /// **'Ishni ochish'**
  String get tasksOpenCase;

  /// No description provided for @tasksMovedTo.
  ///
  /// In uz, this message translates to:
  /// **'«{stage}» bosqichiga o\'tkazildi'**
  String tasksMovedTo(String stage);

  /// No description provided for @tasksFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get tasksFilterAll;

  /// No description provided for @tasksFormNewLead.
  ///
  /// In uz, this message translates to:
  /// **'Nima qilish kerakligini va qachongacha ekanini yozing.'**
  String get tasksFormNewLead;

  /// No description provided for @tasksDueTomorrow.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get tasksDueTomorrow;

  /// No description provided for @tasksDueIn3Days.
  ///
  /// In uz, this message translates to:
  /// **'3 kundan keyin'**
  String get tasksDueIn3Days;

  /// No description provided for @tasksDueInWeek.
  ///
  /// In uz, this message translates to:
  /// **'Bir haftadan keyin'**
  String get tasksDueInWeek;

  /// No description provided for @tasksDueNoDate.
  ///
  /// In uz, this message translates to:
  /// **'Muddatsiz'**
  String get tasksDueNoDate;

  /// No description provided for @tasksDuePick.
  ///
  /// In uz, this message translates to:
  /// **'Sanani tanlang'**
  String get tasksDuePick;

  /// No description provided for @tasksChecklistCaption.
  ///
  /// In uz, this message translates to:
  /// **'Katta ishni kichik bandlarga bo\'ling.'**
  String get tasksChecklistCaption;

  /// No description provided for @tasksEmptyLead.
  ///
  /// In uz, this message translates to:
  /// **'Birinchi vazifangizni qo\'shing. Ishlaringiz shu yerda tartib bilan turadi.'**
  String get tasksEmptyLead;

  /// No description provided for @tasksEmptyHow.
  ///
  /// In uz, this message translates to:
  /// **'Qanday ishlaydi?'**
  String get tasksEmptyHow;

  /// No description provided for @tasksCaseScope.
  ///
  /// In uz, this message translates to:
  /// **'Shu ish vazifalari'**
  String get tasksCaseScope;

  /// No description provided for @tasksStageTrack.
  ///
  /// In uz, this message translates to:
  /// **'Vazifa bosqichi: {stage}'**
  String tasksStageTrack(String stage);

  /// No description provided for @tasksFieldClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz'**
  String get tasksFieldClient;

  /// No description provided for @tasksClientPick.
  ///
  /// In uz, this message translates to:
  /// **'Mijozni tanlang'**
  String get tasksClientPick;

  /// No description provided for @tasksClientSheet.
  ///
  /// In uz, this message translates to:
  /// **'Mijozni tanlang'**
  String get tasksClientSheet;

  /// No description provided for @tasksClientUnnamed.
  ///
  /// In uz, this message translates to:
  /// **'Ismsiz mijoz'**
  String get tasksClientUnnamed;

  /// No description provided for @tasksClientClear.
  ///
  /// In uz, this message translates to:
  /// **'Mijozni olib tashlash'**
  String get tasksClientClear;

  /// No description provided for @tasksFilterOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan'**
  String get tasksFilterOverdue;

  /// No description provided for @tasksEmptyOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan vazifa yo\'q. Hammasi vaqtida!'**
  String get tasksEmptyOverdue;

  /// No description provided for @tasksDueTodayShort.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get tasksDueTodayShort;

  /// No description provided for @tasksDueTomorrowShort.
  ///
  /// In uz, this message translates to:
  /// **'Ertaga'**
  String get tasksDueTomorrowShort;

  /// No description provided for @tasksTimeOverdue.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan'**
  String get tasksTimeOverdue;

  /// No description provided for @tasksTimeToday.
  ///
  /// In uz, this message translates to:
  /// **'Bugun'**
  String get tasksTimeToday;

  /// No description provided for @tasksTimeWeek.
  ///
  /// In uz, this message translates to:
  /// **'Shu hafta'**
  String get tasksTimeWeek;

  /// No description provided for @tasksTimeLater.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get tasksTimeLater;

  /// No description provided for @tasksTimeNoDue.
  ///
  /// In uz, this message translates to:
  /// **'Muddatsiz'**
  String get tasksTimeNoDue;

  /// No description provided for @tasksNewTask.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifa'**
  String get tasksNewTask;

  /// No description provided for @tasksClientScope.
  ///
  /// In uz, this message translates to:
  /// **'Shu mijoz vazifalari'**
  String get tasksClientScope;

  /// No description provided for @tasksIntroHelp.
  ///
  /// In uz, this message translates to:
  /// **'Vazifalar qanday ishlaydi'**
  String get tasksIntroHelp;

  /// Vazifalarim tanishtiruvi: robotli pastki oyna sarlavhasi (robotning gapi).
  ///
  /// In uz, this message translates to:
  /// **'Bu sizning ish daftaringiz'**
  String get tasksIntroTitle;

  /// No description provided for @tasksIntroText.
  ///
  /// In uz, this message translates to:
  /// **'Har bir ish bo\'yicha nima qilish kerakligini shu yerga yozasiz. Men qisqacha ko\'rsatib beraman.'**
  String get tasksIntroText;

  /// No description provided for @tasksIntroGives.
  ///
  /// In uz, this message translates to:
  /// **'Sizga nima beradi:'**
  String get tasksIntroGives;

  /// No description provided for @tasksIntroMemoryTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hech narsa esdan chiqmaydi'**
  String get tasksIntroMemoryTitle;

  /// No description provided for @tasksIntroMemoryText.
  ///
  /// In uz, this message translates to:
  /// **'Hujjat yig\'ish, qo\'ng\'iroqlar va sudga tayyorgarlik bir joyda turadi.'**
  String get tasksIntroMemoryText;

  /// No description provided for @tasksIntroDeadlineTitle.
  ///
  /// In uz, this message translates to:
  /// **'Muddatlar ko\'z oldida'**
  String get tasksIntroDeadlineTitle;

  /// No description provided for @tasksIntroDeadlineText.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tgan vazifa qizil bo\'ladi va ro\'yxat boshida turadi.'**
  String get tasksIntroDeadlineText;

  /// No description provided for @tasksIntroCaseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Har bir ish tartibda'**
  String get tasksIntroCaseTitle;

  /// No description provided for @tasksIntroCaseText.
  ///
  /// In uz, this message translates to:
  /// **'Vazifani ishga bog\'laysiz. Ish sahifasidan uning vazifalari ochiladi.'**
  String get tasksIntroCaseText;

  /// No description provided for @tasksIntroStagesTitle.
  ///
  /// In uz, this message translates to:
  /// **'To\'rt bosqich'**
  String get tasksIntroStagesTitle;

  /// No description provided for @tasksIntroStagesText.
  ///
  /// In uz, this message translates to:
  /// **'Bajarilishi kerak, Jarayonda, Tekshiruvda va Bajarildi. Vazifa bir tugma bilan keyingi bosqichga o\'tadi.'**
  String get tasksIntroStagesText;

  /// No description provided for @tasksIntroStart.
  ///
  /// In uz, this message translates to:
  /// **'Qani, ko\'rsating'**
  String get tasksIntroStart;

  /// No description provided for @tasksIntroNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingisi'**
  String get tasksIntroNext;

  /// No description provided for @tasksIntroDone.
  ///
  /// In uz, this message translates to:
  /// **'Tushunarli'**
  String get tasksIntroDone;

  /// No description provided for @tasksIntroStepAdd.
  ///
  /// In uz, this message translates to:
  /// **'Yangi vazifani shu tugma bilan qo\'shasiz. Nomini, muddatini va muhimligini yozing. Uni ishga bog\'lab, kichik bandlarga bo\'lish mumkin.'**
  String get tasksIntroStepAdd;

  /// No description provided for @tasksIntroStepStages.
  ///
  /// In uz, this message translates to:
  /// **'Har bir vazifa to\'rt bosqichdan o\'tadi: Bajarilishi kerak, Jarayonda, Tekshiruvda va Bajarildi. «Bugun»da bugungi va muddati o\'tgan vazifalar turadi.'**
  String get tasksIntroStepStages;

  /// No description provided for @tasksIntroStepMove.
  ///
  /// In uz, this message translates to:
  /// **'Bu tugma vazifani keyingi bosqichga o\'tkazadi. Kartadagi uch nuqta orqali uni orqaga qaytarasiz, to\'xtatib qo\'yasiz yoki tahrirlaysiz.'**
  String get tasksIntroStepMove;

  /// No description provided for @tasksIntroStepHelp.
  ///
  /// In uz, this message translates to:
  /// **'Bu tushuntirishni istalgan payt shu tugmadan qayta ochasiz.'**
  String get tasksIntroStepHelp;

  /// No description provided for @transcriptQueued.
  ///
  /// In uz, this message translates to:
  /// **'Navbatda'**
  String get transcriptQueued;

  /// No description provided for @transcriptProcessing.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girilmoqda'**
  String get transcriptProcessing;

  /// No description provided for @transcriptLongNote.
  ///
  /// In uz, this message translates to:
  /// **'Uzun yozuv bir necha daqiqa olishi mumkin. Ilovani yopsangiz ham bo\'ladi. Tayyor bo\'lgach xabar beramiz.'**
  String get transcriptLongNote;

  /// No description provided for @transcriptMachineNote.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik matn. Xatolar bo\'lishi mumkin.'**
  String get transcriptMachineNote;

  /// No description provided for @transcriptNoSpeech.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvda nutq topilmadi.'**
  String get transcriptNoSpeech;

  /// No description provided for @transcriptErrUnreadable.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv buzilgan yoki formati mos emas.'**
  String get transcriptErrUnreadable;

  /// No description provided for @transcriptErrTooLong.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv juda uzun. 4 soatgacha bo\'lgan yozuv matnga o\'giriladi.'**
  String get transcriptErrTooLong;

  /// No description provided for @transcriptErrMissing.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv endi mavjud emas.'**
  String get transcriptErrMissing;

  /// No description provided for @transcriptErrStale.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish juda uzoq davom etdi. Qayta urinib ko\'ring.'**
  String get transcriptErrStale;

  /// No description provided for @transcriptErrBusy.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat hozir band. Birozdan keyin qayta urinib ko\'ring.'**
  String get transcriptErrBusy;

  /// No description provided for @transcriptErrFailed.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get transcriptErrFailed;

  /// No description provided for @transcriptFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girib bo\'lmadi'**
  String get transcriptFailedTitle;

  /// No description provided for @transcriptLangTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv qaysi tilda?'**
  String get transcriptLangTitle;

  /// No description provided for @transcriptLangAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik'**
  String get transcriptLangAuto;

  /// No description provided for @transcriptLangAutoNote.
  ///
  /// In uz, this message translates to:
  /// **'Tilni Tezkor Himoya o\'zi aniqlaydi'**
  String get transcriptLangAutoNote;

  /// No description provided for @transcriptLangUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get transcriptLangUz;

  /// No description provided for @transcriptLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get transcriptLangRu;

  /// No description provided for @transcriptLangHint.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv rus tilida bo\'lsa, «Русский»ni tanlang.'**
  String get transcriptLangHint;

  /// No description provided for @transcriptCallTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq matni'**
  String get transcriptCallTitle;

  /// No description provided for @transcriptCallAction.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish'**
  String get transcriptCallAction;

  /// No description provided for @transcriptCallIntroTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq yozuvini matnga o\'girish'**
  String get transcriptCallIntroTitle;

  /// No description provided for @transcriptCallIntroText.
  ///
  /// In uz, this message translates to:
  /// **'Matnni Tezkor Himoya tayyorlaydi. Mijoz bu matnni ko\'rmaydi.'**
  String get transcriptCallIntroText;

  /// No description provided for @transcriptErrInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv to\'xtagach matnga o\'girish mumkin.'**
  String get transcriptErrInProgress;

  /// No description provided for @transcriptBlockInProgressTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv davom etmoqda'**
  String get transcriptBlockInProgressTitle;

  /// No description provided for @transcriptErrNotStored.
  ///
  /// In uz, this message translates to:
  /// **'Telefonda yozilgan bo\'lsa, uni «Fayllar»ga yuklang va o\'sha yerda matnga o\'giring.'**
  String get transcriptErrNotStored;

  /// No description provided for @transcriptBlockNotStoredTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv hali Tezkor Himoya\'da yo\'q'**
  String get transcriptBlockNotStoredTitle;

  /// No description provided for @transcriptErrForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq matni faqat advokat va yuristlarga ochiq.'**
  String get transcriptErrForbidden;

  /// No description provided for @transcriptErrNotParticipant.
  ///
  /// In uz, this message translates to:
  /// **'Siz bu qo\'ng\'iroq ishtirokchisi emassiz.'**
  String get transcriptErrNotParticipant;

  /// No description provided for @transcriptBlockDeniedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat yo\'q'**
  String get transcriptBlockDeniedTitle;

  /// No description provided for @transcriptErrCallNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq topilmadi.'**
  String get transcriptErrCallNotFound;

  /// No description provided for @transcriptBlockNotFoundTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq topilmadi'**
  String get transcriptBlockNotFoundTitle;

  /// No description provided for @transcriptRecheck.
  ///
  /// In uz, this message translates to:
  /// **'Qayta tekshirish'**
  String get transcriptRecheck;

  /// No description provided for @transcriptCopy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olish'**
  String get transcriptCopy;

  /// No description provided for @transcriptCopied.
  ///
  /// In uz, this message translates to:
  /// **'Matndan nusxa olindi'**
  String get transcriptCopied;

  /// No description provided for @transcriptShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get transcriptShare;

  /// No description provided for @transcriptLangNameUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get transcriptLangNameUz;

  /// No description provided for @transcriptLangNameUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (kirill)'**
  String get transcriptLangNameUzCyrl;

  /// No description provided for @transcriptLangNameRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get transcriptLangNameRu;

  /// No description provided for @transcriptSegmentA11y.
  ///
  /// In uz, this message translates to:
  /// **'{time}: {text}'**
  String transcriptSegmentA11y(String time, String text);

  /// No description provided for @urgentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor navbatchi advokat'**
  String get urgentTitle;

  /// No description provided for @urgentMinutesN.
  ///
  /// In uz, this message translates to:
  /// **'{n} daqiqa'**
  String urgentMinutesN(int n);

  /// No description provided for @urgentServicesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xizmatlar'**
  String get urgentServicesTitle;

  /// No description provided for @urgentMine.
  ///
  /// In uz, this message translates to:
  /// **'Mening so\'rovlarim'**
  String get urgentMine;

  /// No description provided for @urgentKindVideo.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan videokonsultatsiya'**
  String get urgentKindVideo;

  /// No description provided for @urgentKindExpress.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch videokonsultatsiya'**
  String get urgentKindExpress;

  /// No description provided for @urgentKindTraffic.
  ///
  /// In uz, this message translates to:
  /// **'YTH bo\'yicha konsultatsiya'**
  String get urgentKindTraffic;

  /// No description provided for @urgentKindChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat orqali konsultatsiya'**
  String get urgentKindChat;

  /// No description provided for @urgentKindSecondSingle.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — yakka advokat'**
  String get urgentKindSecondSingle;

  /// No description provided for @urgentKindSecondGroup.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr — advokatlar guruhi'**
  String get urgentKindSecondGroup;

  /// No description provided for @urgentKindLegacy.
  ///
  /// In uz, this message translates to:
  /// **'Shoshilinch konsultatsiya'**
  String get urgentKindLegacy;

  /// No description provided for @urgentGroupSecondOpinion.
  ///
  /// In uz, this message translates to:
  /// **'Ikkinchi fikr'**
  String get urgentGroupSecondOpinion;

  /// No description provided for @urgentGroupVideo.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan videokonsultatsiya'**
  String get urgentGroupVideo;

  /// No description provided for @urgentChVideo.
  ///
  /// In uz, this message translates to:
  /// **'Video'**
  String get urgentChVideo;

  /// No description provided for @urgentChChat.
  ///
  /// In uz, this message translates to:
  /// **'Chat'**
  String get urgentChChat;

  /// No description provided for @urgentChAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio'**
  String get urgentChAudio;

  /// No description provided for @urgentDeliveryPool.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovingiz navbatga tushadi. Uni bo\'sh navbatchi advokat oladi.'**
  String get urgentDeliveryPool;

  /// No description provided for @urgentFormLead.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat masofadan yuridik yordam beradi.'**
  String get urgentFormLead;

  /// No description provided for @urgentChannel.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa turi'**
  String get urgentChannel;

  /// No description provided for @urgentLawyerCount.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlar soni'**
  String get urgentLawyerCount;

  /// No description provided for @urgentLawyerRange.
  ///
  /// In uz, this message translates to:
  /// **'{min} dan {max} tagacha'**
  String urgentLawyerRange(int min, int max);

  /// No description provided for @urgentMeetingLen.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv davomiyligi'**
  String get urgentMeetingLen;

  /// No description provided for @urgentNextGroup.
  ///
  /// In uz, this message translates to:
  /// **'Ishingizga mos advokatlarni biz tanlaymiz. Uchrashuv vaqti belgilangach, sizga xabar beramiz.'**
  String get urgentNextGroup;

  /// No description provided for @urgentOnDuty.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatchi advokat bo\'lsa, darhol ulanasiz.'**
  String get urgentOnDuty;

  /// No description provided for @urgentFilesInChat.
  ///
  /// In uz, this message translates to:
  /// **'Fayl va ovozli xabarlarni advokat so\'rovni olgandan keyin chatda yuborasiz.'**
  String get urgentFilesInChat;

  /// No description provided for @urgentMissPick.
  ///
  /// In uz, this message translates to:
  /// **'Avval xizmatni tanlang'**
  String get urgentMissPick;

  /// No description provided for @urgentMineEmpty.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlar yo\'q'**
  String get urgentMineEmpty;

  /// No description provided for @urgentMineEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokatga yuborilgan so\'rovlaringiz shu yerda ko\'rinadi.'**
  String get urgentMineEmptyText;

  /// No description provided for @urgentByOperator.
  ///
  /// In uz, this message translates to:
  /// **'Operator yaratgan'**
  String get urgentByOperator;

  /// No description provided for @urgentCallCalling.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilinmoqda'**
  String get urgentCallCalling;

  /// No description provided for @urgentCallActive.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq davom etmoqda'**
  String get urgentCallActive;

  /// No description provided for @urgentCallEnded.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq tugadi'**
  String get urgentCallEnded;

  /// No description provided for @urgentOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get urgentOpenChat;

  /// No description provided for @urgentJoinMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga kirish'**
  String get urgentJoinMeeting;

  /// No description provided for @urgentStatusOpenPool.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatda'**
  String get urgentStatusOpenPool;

  /// No description provided for @urgentStatusClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Olingan'**
  String get urgentStatusClaimed;

  /// No description provided for @urgentStatusScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Rejalashtirilgan'**
  String get urgentStatusScheduled;

  /// No description provided for @urgentStatusInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get urgentStatusInProgress;

  /// No description provided for @urgentStatusMeetingActive.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv ketyapti'**
  String get urgentStatusMeetingActive;

  /// No description provided for @urgentStatusCompleted.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get urgentStatusCompleted;

  /// No description provided for @urgentStatusCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get urgentStatusCancelled;

  /// No description provided for @urgentStatusExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tdi'**
  String get urgentStatusExpired;

  /// No description provided for @urgentResultTitle.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get urgentResultTitle;

  /// No description provided for @urgentNextAction.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi qadam'**
  String get urgentNextAction;

  /// No description provided for @urgentCancelledTitle.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get urgentCancelledTitle;

  /// No description provided for @urgentAttachments.
  ///
  /// In uz, this message translates to:
  /// **'Biriktirilgan fayllar'**
  String get urgentAttachments;

  /// No description provided for @urgentVoiceMessage.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get urgentVoiceMessage;

  /// No description provided for @urgentCancelRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovni bekor qilish'**
  String get urgentCancelRequest;

  /// No description provided for @urgentCancelConfirm.
  ///
  /// In uz, this message translates to:
  /// **'Ha, bekor qilinsin'**
  String get urgentCancelConfirm;

  /// No description provided for @urgentCancelDefaultReason.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz bekor qildi'**
  String get urgentCancelDefaultReason;

  /// No description provided for @urgentLawyersN.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta advokat'**
  String urgentLawyersN(int n);

  /// No description provided for @urgentRateTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ishni baholang'**
  String get urgentRateTitle;

  /// No description provided for @urgentRateLead.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangandan keyin 15 daqiqa ichida baho qoldirishingiz mumkin.'**
  String get urgentRateLead;

  /// No description provided for @urgentRateLeft.
  ///
  /// In uz, this message translates to:
  /// **'{time} qoldi'**
  String urgentRateLeft(String time);

  /// No description provided for @urgentRateStar.
  ///
  /// In uz, this message translates to:
  /// **'{n} yulduz'**
  String urgentRateStar(int n);

  /// No description provided for @urgentRateW1.
  ///
  /// In uz, this message translates to:
  /// **'Yomon'**
  String get urgentRateW1;

  /// No description provided for @urgentRateW2.
  ///
  /// In uz, this message translates to:
  /// **'O\'rtacha'**
  String get urgentRateW2;

  /// No description provided for @urgentRateW3.
  ///
  /// In uz, this message translates to:
  /// **'Yaxshi'**
  String get urgentRateW3;

  /// No description provided for @urgentRateW4.
  ///
  /// In uz, this message translates to:
  /// **'Juda yaxshi'**
  String get urgentRateW4;

  /// No description provided for @urgentRateW5.
  ///
  /// In uz, this message translates to:
  /// **'A\'lo'**
  String get urgentRateW5;

  /// No description provided for @urgentRateLowTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nima noto\'g\'ri bo\'ldi?'**
  String get urgentRateLowTitle;

  /// No description provided for @urgentRateLowPh.
  ///
  /// In uz, this message translates to:
  /// **'Nima yoqmadi? Qisqacha yozing.'**
  String get urgentRateLowPh;

  /// No description provided for @urgentRateLowHint.
  ///
  /// In uz, this message translates to:
  /// **'Bu baho bilan shikoyat callcenterga boradi va operator ko\'rib chiqadi.'**
  String get urgentRateLowHint;

  /// No description provided for @urgentRateSubmit.
  ///
  /// In uz, this message translates to:
  /// **'Bahoni yuborish'**
  String get urgentRateSubmit;

  /// No description provided for @urgentRateThanks.
  ///
  /// In uz, this message translates to:
  /// **'Bahoyingiz uchun rahmat'**
  String get urgentRateThanks;

  /// No description provided for @urgentRateGiven.
  ///
  /// In uz, this message translates to:
  /// **'Siz {n} yulduz qo\'ydingiz'**
  String urgentRateGiven(int n);

  /// No description provided for @urgentRateClosedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Baholash oynasi yopildi'**
  String get urgentRateClosedTitle;

  /// No description provided for @urgentRateClosedText.
  ///
  /// In uz, this message translates to:
  /// **'Baholash uchun berilgan 15 daqiqa tugadi. Endi bu ishga baho qo\'yib bo\'lmaydi.'**
  String get urgentRateClosedText;

  /// No description provided for @urgentRateCommentHint.
  ///
  /// In uz, this message translates to:
  /// **'Advokat haqida fikringiz'**
  String get urgentRateCommentHint;

  /// No description provided for @urgentReqTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get urgentReqTitle;

  /// No description provided for @urgentReqSentAt.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi: {date}'**
  String urgentReqSentAt(String date);

  /// No description provided for @urgentReqWaitTime.
  ///
  /// In uz, this message translates to:
  /// **'Kutish vaqti'**
  String get urgentReqWaitTime;

  /// No description provided for @urgentReqDetails.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov tafsilotlari'**
  String get urgentReqDetails;

  /// No description provided for @urgentReqAudioCall.
  ///
  /// In uz, this message translates to:
  /// **'Audio qo\'ng\'iroq'**
  String get urgentReqAudioCall;

  /// No description provided for @urgentReqMeetingAt.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv vaqti'**
  String get urgentReqMeetingAt;

  /// No description provided for @urgentReqHistory.
  ///
  /// In uz, this message translates to:
  /// **'Jarayon tarixi'**
  String get urgentReqHistory;

  /// No description provided for @urgentReqV3SearchingCall.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bo\'shashi bilan o\'zi qo\'ng\'iroq qiladi'**
  String get urgentReqV3SearchingCall;

  /// No description provided for @urgentReqV3SearchingQueue.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatchi advokat olishi bilan xabar beramiz'**
  String get urgentReqV3SearchingQueue;

  /// No description provided for @urgentCancelTitle.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovni bekor qilasizmi?'**
  String get urgentCancelTitle;

  /// No description provided for @urgentCancelLead.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yopiladi va navbatchi advokat endi bog\'lanmaydi.'**
  String get urgentCancelLead;

  /// No description provided for @urgentCancelReason.
  ///
  /// In uz, this message translates to:
  /// **'Sabab'**
  String get urgentCancelReason;

  /// No description provided for @urgentCancelHint.
  ///
  /// In uz, this message translates to:
  /// **'Yordam kerak bo\'lmay qolsa, so\'rovni bekor qilishingiz mumkin.'**
  String get urgentCancelHint;

  /// No description provided for @urgentCancelNotAllowed.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rovni endi bekor qilib bo\'lmaydi.'**
  String get urgentCancelNotAllowed;

  /// No description provided for @urgentCancelReasonLine.
  ///
  /// In uz, this message translates to:
  /// **'Sabab: {reason}'**
  String urgentCancelReasonLine(String reason);

  /// No description provided for @urgentComplaintSent.
  ///
  /// In uz, this message translates to:
  /// **'Shikoyatingiz callcenterga yuborildi'**
  String get urgentComplaintSent;

  /// No description provided for @urgentCallFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqqa ulanib bo\'lmadi. So\'rovingiz yaratildi. Holatini shu yerda ko\'rasiz.'**
  String get urgentCallFailed;

  /// No description provided for @urgentActiveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Faol so\'rovlar'**
  String get urgentActiveTitle;

  /// No description provided for @urgentSeeAll.
  ///
  /// In uz, this message translates to:
  /// **'Barchasi'**
  String get urgentSeeAll;

  /// No description provided for @urgentHowTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qanday ishlaydi'**
  String get urgentHowTitle;

  /// No description provided for @urgentNewRequest.
  ///
  /// In uz, this message translates to:
  /// **'Yangi so\'rov'**
  String get urgentNewRequest;

  /// No description provided for @urgentChatWritten.
  ///
  /// In uz, this message translates to:
  /// **'Yozma muloqot'**
  String get urgentChatWritten;

  /// No description provided for @urgentStepSent.
  ///
  /// In uz, this message translates to:
  /// **'Yuborildi'**
  String get urgentStepSent;

  /// No description provided for @urgentStepAccepted.
  ///
  /// In uz, this message translates to:
  /// **'Qabul qilindi'**
  String get urgentStepAccepted;

  /// No description provided for @urgentStepConsult.
  ///
  /// In uz, this message translates to:
  /// **'Konsultatsiya'**
  String get urgentStepConsult;

  /// No description provided for @urgentStepDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get urgentStepDone;

  /// No description provided for @urgentHeadOpenPool.
  ///
  /// In uz, this message translates to:
  /// **'Advokat qidirilmoqda'**
  String get urgentHeadOpenPool;

  /// No description provided for @urgentHintBackToPool.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovingiz navbatga qaytdi. Bo\'sh navbatchi advokat olishi bilan xabar beramiz.'**
  String get urgentHintBackToPool;

  /// No description provided for @urgentHeadCallCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq bekor qilindi'**
  String get urgentHeadCallCancelled;

  /// No description provided for @urgentHeadUnanswered.
  ///
  /// In uz, this message translates to:
  /// **'Advokat javob bermadi'**
  String get urgentHeadUnanswered;

  /// No description provided for @urgentHeadClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Advokat so\'rovni oldi'**
  String get urgentHeadClaimed;

  /// No description provided for @urgentHintClaimed.
  ///
  /// In uz, this message translates to:
  /// **'Advokat tez orada siz bilan bog\'lanadi.'**
  String get urgentHintClaimed;

  /// No description provided for @urgentHeadScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv belgilandi'**
  String get urgentHeadScheduled;

  /// No description provided for @urgentHintScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv vaqti: {when}'**
  String urgentHintScheduled(String when);

  /// No description provided for @urgentHeadInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Advokat ish ustida'**
  String get urgentHeadInProgress;

  /// No description provided for @urgentHintInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Yangiliklar shu yerda va chatda ko\'rinadi.'**
  String get urgentHintInProgress;

  /// No description provided for @urgentHeadMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv boshlandi'**
  String get urgentHeadMeeting;

  /// No description provided for @urgentHintMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Advokat sizni kutmoqda. Hoziroq qo\'shiling.'**
  String get urgentHintMeeting;

  /// No description provided for @urgentHeadCompleted.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov yakunlandi'**
  String get urgentHeadCompleted;

  /// No description provided for @urgentHeadCancelled.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov bekor qilindi'**
  String get urgentHeadCancelled;

  /// No description provided for @urgentHintCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bu so\'rov yopilgan.'**
  String get urgentHintCancelled;

  /// No description provided for @urgentHeadExpired.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov muddati o\'tdi'**
  String get urgentHeadExpired;

  /// No description provided for @urgentHintExpired.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovingizni vaqtida hech kim olmadi.'**
  String get urgentHintExpired;

  /// No description provided for @urgentOnDutyLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat'**
  String get urgentOnDutyLawyer;

  /// No description provided for @urgentYourRequest.
  ///
  /// In uz, this message translates to:
  /// **'Sizning so\'rovingiz'**
  String get urgentYourRequest;

  /// No description provided for @urgentLiveHeadline.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor advokat'**
  String get urgentLiveHeadline;

  /// No description provided for @urgentLiveSearching.
  ///
  /// In uz, this message translates to:
  /// **'Advokat qidirilmoqda'**
  String get urgentLiveSearching;

  /// No description provided for @urgentLiveQueued.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat kutilmoqda'**
  String get urgentLiveQueued;

  /// No description provided for @urgentLiveWaiting.
  ///
  /// In uz, this message translates to:
  /// **'kutilmoqda'**
  String get urgentLiveWaiting;

  /// No description provided for @urgentLiveAssigned.
  ///
  /// In uz, this message translates to:
  /// **'Advokat biriktirildi'**
  String get urgentLiveAssigned;

  /// No description provided for @urgentLiveContactSoon.
  ///
  /// In uz, this message translates to:
  /// **'{name} tez orada bog\'lanadi'**
  String urgentLiveContactSoon(String name);

  /// No description provided for @urgentLiveScheduled.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv belgilandi'**
  String get urgentLiveScheduled;

  /// No description provided for @urgentLiveScheduledAt.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv {time} da'**
  String urgentLiveScheduledAt(String time);

  /// No description provided for @urgentLiveLeft.
  ///
  /// In uz, this message translates to:
  /// **'qoldi'**
  String get urgentLiveLeft;

  /// No description provided for @urgentLiveInProgress.
  ///
  /// In uz, this message translates to:
  /// **'Maslahat davom etmoqda'**
  String get urgentLiveInProgress;

  /// No description provided for @urgentLiveDone.
  ///
  /// In uz, this message translates to:
  /// **'Maslahat yakunlandi'**
  String get urgentLiveDone;

  /// No description provided for @urgentLiveRateHint.
  ///
  /// In uz, this message translates to:
  /// **'Advokatni baholashni unutmang'**
  String get urgentLiveRateHint;

  /// No description provided for @urgentLiveCancelled.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov bekor qilindi'**
  String get urgentLiveCancelled;

  /// No description provided for @urgentLiveExpired.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov muddati o\'tdi'**
  String get urgentLiveExpired;

  /// No description provided for @urgentLiveTimeCame.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv vaqti keldi'**
  String get urgentLiveTimeCame;

  /// No description provided for @urgentLiveEnter.
  ///
  /// In uz, this message translates to:
  /// **'Kirish'**
  String get urgentLiveEnter;

  /// No description provided for @urgentLiveSoon.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuvga {minutes} daqiqa qoldi'**
  String urgentLiveSoon(int minutes);

  /// No description provided for @urgentLiveRateBy.
  ///
  /// In uz, this message translates to:
  /// **'Advokatni {time} gacha baholang'**
  String urgentLiveRateBy(String time);

  /// No description provided for @urgentDutyMark.
  ///
  /// In uz, this message translates to:
  /// **'Navbatchi advokat'**
  String get urgentDutyMark;

  /// No description provided for @urgentTrackRequest.
  ///
  /// In uz, this message translates to:
  /// **'So\'rov'**
  String get urgentTrackRequest;

  /// No description provided for @urgentTrackLawyer.
  ///
  /// In uz, this message translates to:
  /// **'Advokat'**
  String get urgentTrackLawyer;

  /// No description provided for @urgentTrackWork.
  ///
  /// In uz, this message translates to:
  /// **'Jarayonda'**
  String get urgentTrackWork;

  /// No description provided for @urgentTrackResult.
  ///
  /// In uz, this message translates to:
  /// **'Natija'**
  String get urgentTrackResult;

  /// No description provided for @urgentCardLawyers.
  ///
  /// In uz, this message translates to:
  /// **'Advokatlar'**
  String get urgentCardLawyers;

  /// No description provided for @urgentFilterAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi'**
  String get urgentFilterAll;

  /// No description provided for @urgentFilterActive.
  ///
  /// In uz, this message translates to:
  /// **'Faol'**
  String get urgentFilterActive;

  /// No description provided for @urgentFilterDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlangan'**
  String get urgentFilterDone;

  /// No description provided for @urgentListRate.
  ///
  /// In uz, this message translates to:
  /// **'Baholash · {time} qoldi'**
  String urgentListRate(String time);

  /// No description provided for @urgentListDone.
  ///
  /// In uz, this message translates to:
  /// **'Yakunlandi'**
  String get urgentListDone;

  /// No description provided for @urgentListRated.
  ///
  /// In uz, this message translates to:
  /// **'Baholandi'**
  String get urgentListRated;

  /// No description provided for @urgentListCancelled.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilindi'**
  String get urgentListCancelled;

  /// No description provided for @urgentListExpired.
  ///
  /// In uz, this message translates to:
  /// **'Muddati o\'tdi'**
  String get urgentListExpired;

  /// No description provided for @urgentListEmptyTab.
  ///
  /// In uz, this message translates to:
  /// **'Bu bo\'limda so\'rov yo\'q'**
  String get urgentListEmptyTab;

  /// No description provided for @urgentLandingBadge.
  ///
  /// In uz, this message translates to:
  /// **'24/7'**
  String get urgentLandingBadge;

  /// No description provided for @urgentLandingBannerTitle.
  ///
  /// In uz, this message translates to:
  /// **'Advokat istalgan vaqtda yordam beradi'**
  String get urgentLandingBannerTitle;

  /// No description provided for @urgentLandingBannerText.
  ///
  /// In uz, this message translates to:
  /// **'Video, qo\'ng\'iroq yoki chat orqali bog\'lanasiz.'**
  String get urgentLandingBannerText;

  /// No description provided for @urgentLandingNoServices.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha xizmatlar yo\'q'**
  String get urgentLandingNoServices;

  /// No description provided for @urgentKindMetaChat.
  ///
  /// In uz, this message translates to:
  /// **'yozma'**
  String get urgentKindMetaChat;

  /// No description provided for @urgentKindAudioNote.
  ///
  /// In uz, this message translates to:
  /// **'Avval ovozli qo\'ng\'iroq boshlanadi. Kerak bo\'lsa, kamerani suhbat paytida yoqasiz.'**
  String get urgentKindAudioNote;

  /// No description provided for @urgentServiceLeadExpress.
  ///
  /// In uz, this message translates to:
  /// **'Bo\'sh navbatchi advokatga darhol ulanasiz'**
  String get urgentServiceLeadExpress;

  /// No description provided for @urgentServiceLeadTraffic.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'l-transport hodisasi bo\'yicha advokat bilan gaplashasiz'**
  String get urgentServiceLeadTraffic;

  /// No description provided for @urgentServiceLeadVideo.
  ///
  /// In uz, this message translates to:
  /// **'Advokat sizga video uchrashuvda maslahat beradi'**
  String get urgentServiceLeadVideo;

  /// No description provided for @urgentServiceLeadChat.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan yozishib maslahat olasiz'**
  String get urgentServiceLeadChat;

  /// No description provided for @urgentServiceLeadSingle.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa advokat ishingizga mustaqil baho beradi'**
  String get urgentServiceLeadSingle;

  /// No description provided for @urgentServiceLeadGroup.
  ///
  /// In uz, this message translates to:
  /// **'Bir necha advokat ishingizni birga ko\'rib chiqadi'**
  String get urgentServiceLeadGroup;

  /// No description provided for @urgentServiceTerms.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat shartlari'**
  String get urgentServiceTerms;

  /// No description provided for @urgentServiceHow.
  ///
  /// In uz, this message translates to:
  /// **'Qanday bog\'lanadi'**
  String get urgentServiceHow;

  /// No description provided for @urgentServiceHowCall.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq · video ham mumkin'**
  String get urgentServiceHowCall;

  /// No description provided for @urgentServiceHowVideo.
  ///
  /// In uz, this message translates to:
  /// **'Navbat orqali · video uchrashuv'**
  String get urgentServiceHowVideo;

  /// No description provided for @urgentServiceHowChat.
  ///
  /// In uz, this message translates to:
  /// **'Yozma · xavfsiz chatda'**
  String get urgentServiceHowChat;

  /// No description provided for @urgentServiceHowChoice.
  ///
  /// In uz, this message translates to:
  /// **'Navbat orqali · video yoki chat'**
  String get urgentServiceHowChoice;

  /// No description provided for @urgentServiceHowGroup.
  ///
  /// In uz, this message translates to:
  /// **'Uchrashuv vaqtini biz belgilaymiz'**
  String get urgentServiceHowGroup;

  /// No description provided for @urgentServiceQueuedCall.
  ///
  /// In uz, this message translates to:
  /// **'Hammasi band bo\'lsa, so\'rovingiz navbatga qo\'yiladi va advokat o\'zi qo\'ng\'iroq qiladi.'**
  String get urgentServiceQueuedCall;

  /// No description provided for @urgentServiceVideoMeeting.
  ///
  /// In uz, this message translates to:
  /// **'Video uchrashuv {duration} davom etadi.'**
  String urgentServiceVideoMeeting(String duration);

  /// No description provided for @urgentServiceChatHow.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan xavfsiz chatda yozishasiz. Uchrashuv shart emas.'**
  String get urgentServiceChatHow;

  /// No description provided for @urgentServiceChoiceHow.
  ///
  /// In uz, this message translates to:
  /// **'Advokat bilan video yoki chat orqali bog\'lanasiz. Video uchrashuv {duration} davom etadi.'**
  String urgentServiceChoiceHow(String duration);

  /// No description provided for @urgentAreaHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir yoki bir nechta sohani tanlang. Advokat shunga qarab tanlanadi.'**
  String get urgentAreaHint;

  /// No description provided for @urgentAreaMiss.
  ///
  /// In uz, this message translates to:
  /// **'Kamida bitta sohani tanlang'**
  String get urgentAreaMiss;

  /// No description provided for @urgentAreaCriminal.
  ///
  /// In uz, this message translates to:
  /// **'Jinoyat ishlari'**
  String get urgentAreaCriminal;

  /// No description provided for @urgentAreaCivil.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolik ishlari'**
  String get urgentAreaCivil;

  /// No description provided for @urgentAreaFamily.
  ///
  /// In uz, this message translates to:
  /// **'Oila ishlari'**
  String get urgentAreaFamily;

  /// No description provided for @urgentAreaLabor.
  ///
  /// In uz, this message translates to:
  /// **'Mehnat nizolari'**
  String get urgentAreaLabor;

  /// No description provided for @urgentAreaAdministrative.
  ///
  /// In uz, this message translates to:
  /// **'Ma\'muriy ishlar'**
  String get urgentAreaAdministrative;

  /// No description provided for @urgentAreaEconomic.
  ///
  /// In uz, this message translates to:
  /// **'Iqtisodiy ishlar'**
  String get urgentAreaEconomic;

  /// No description provided for @urgentAreaTax.
  ///
  /// In uz, this message translates to:
  /// **'Soliq nizolari'**
  String get urgentAreaTax;

  /// No description provided for @urgentAreaRow.
  ///
  /// In uz, this message translates to:
  /// **'Soha'**
  String get urgentAreaRow;

  /// No description provided for @voiceNoteRecord.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar yozish'**
  String get voiceNoteRecord;

  /// No description provided for @voiceNoteLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get voiceNoteLabel;

  /// No description provided for @voiceNoteRecHint.
  ///
  /// In uz, this message translates to:
  /// **'Yozilmoqda · 10 daqiqagacha'**
  String get voiceNoteRecHint;

  /// No description provided for @voiceNoteRecLeft.
  ///
  /// In uz, this message translates to:
  /// **'{seconds} soniya qoldi'**
  String voiceNoteRecLeft(int seconds);

  /// No description provided for @voiceNotePaused.
  ///
  /// In uz, this message translates to:
  /// **'Pauza · davom ettirish mumkin'**
  String get voiceNotePaused;

  /// No description provided for @voiceNotePause.
  ///
  /// In uz, this message translates to:
  /// **'Pauza'**
  String get voiceNotePause;

  /// No description provided for @voiceNoteResume.
  ///
  /// In uz, this message translates to:
  /// **'Davom ettirish'**
  String get voiceNoteResume;

  /// No description provided for @voiceNoteStop.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatib eshitish'**
  String get voiceNoteStop;

  /// No description provided for @voiceNoteReview.
  ///
  /// In uz, this message translates to:
  /// **'Yuborishdan oldin eshitib ko\'ring'**
  String get voiceNoteReview;

  /// No description provided for @voiceNoteLimitReached.
  ///
  /// In uz, this message translates to:
  /// **'10 daqiqa bo\'ldi, yozuv to\'xtadi'**
  String get voiceNoteLimitReached;

  /// No description provided for @voiceNoteDiscard.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvni o\'chirish'**
  String get voiceNoteDiscard;

  /// No description provided for @voiceNotePlay.
  ///
  /// In uz, this message translates to:
  /// **'Tinglash'**
  String get voiceNotePlay;

  /// No description provided for @voiceNoteSeek.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar joyi'**
  String get voiceNoteSeek;

  /// No description provided for @voiceNoteSpeed.
  ///
  /// In uz, this message translates to:
  /// **'Tinglash tezligi'**
  String get voiceNoteSpeed;

  /// No description provided for @voiceNoteMicDeniedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonga ruxsat yo\'q'**
  String get voiceNoteMicDeniedTitle;

  /// No description provided for @voiceNoteMicDeniedText.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar yozish uchun telefon sozlamalarida Tezkor Himoya ilovasiga mikrofon ruxsatini bering.'**
  String get voiceNoteMicDeniedText;

  /// No description provided for @voiceNoteOpenSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get voiceNoteOpenSettings;

  /// No description provided for @voiceNoteInCall.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq paytida ovozli xabar yozib bo\'lmaydi'**
  String get voiceNoteInCall;

  /// No description provided for @voiceNoteTooShort.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar juda qisqa'**
  String get voiceNoteTooShort;

  /// No description provided for @voiceNoteFailed.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonni yoqib bo\'lmadi'**
  String get voiceNoteFailed;

  /// No description provided for @voiceNoteMini.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get voiceNoteMini;

  /// No description provided for @voiceTextAction.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish'**
  String get voiceTextAction;

  /// No description provided for @voiceTextLangTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar qaysi tilda?'**
  String get voiceTextLangTitle;

  /// No description provided for @voiceTextLangLead.
  ///
  /// In uz, this message translates to:
  /// **'Matn telefonning o\'zida tayyorlanadi. Ovozli xabar internetga yuborilmaydi.'**
  String get voiceTextLangLead;

  /// No description provided for @voiceTextLangUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get voiceTextLangUz;

  /// No description provided for @voiceTextLangUzLatin.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (lotin)'**
  String get voiceTextLangUzLatin;

  /// No description provided for @voiceTextLangUzCyrl.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha (kirill)'**
  String get voiceTextLangUzCyrl;

  /// No description provided for @voiceTextLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get voiceTextLangRu;

  /// No description provided for @voiceTextLangEn.
  ///
  /// In uz, this message translates to:
  /// **'Inglizcha'**
  String get voiceTextLangEn;

  /// No description provided for @voiceTextLangSoon.
  ///
  /// In uz, this message translates to:
  /// **'Tez orada'**
  String get voiceTextLangSoon;

  /// No description provided for @voiceTextLangMissing.
  ///
  /// In uz, this message translates to:
  /// **'Bu telefonda yo\'q'**
  String get voiceTextLangMissing;

  /// No description provided for @voiceTextLangDownload.
  ///
  /// In uz, this message translates to:
  /// **'Bir marta yuklab olinadi'**
  String get voiceTextLangDownload;

  /// No description provided for @voiceTextLangSetup.
  ///
  /// In uz, this message translates to:
  /// **'Telefon sozlamasi kerak'**
  String get voiceTextLangSetup;

  /// No description provided for @voiceTextLoadingAudio.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar yuklanmoqda…'**
  String get voiceTextLoadingAudio;

  /// No description provided for @voiceTextModel.
  ///
  /// In uz, this message translates to:
  /// **'{lang}: til modeli yuklanmoqda'**
  String voiceTextModel(String lang);

  /// No description provided for @voiceTextModelNote.
  ///
  /// In uz, this message translates to:
  /// **'Faqat til modeli bir marta yuklanadi. Ovozli xabar internetga yuborilmaydi.'**
  String get voiceTextModelNote;

  /// No description provided for @voiceTextRunning.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girilmoqda…'**
  String get voiceTextRunning;

  /// No description provided for @voiceTextWaitNote.
  ///
  /// In uz, this message translates to:
  /// **'Uzun ovozli xabar bir necha daqiqa olishi mumkin.'**
  String get voiceTextWaitNote;

  /// No description provided for @voiceTextPercent.
  ///
  /// In uz, this message translates to:
  /// **'{percent}%'**
  String voiceTextPercent(int percent);

  /// No description provided for @voiceTextQueued.
  ///
  /// In uz, this message translates to:
  /// **'Navbatda'**
  String get voiceTextQueued;

  /// No description provided for @voiceTextOnDevice.
  ///
  /// In uz, this message translates to:
  /// **'Telefonda o\'girildi'**
  String get voiceTextOnDevice;

  /// No description provided for @voiceTextAutoNote.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik matn, xatolar bo\'lishi mumkin'**
  String get voiceTextAutoNote;

  /// No description provided for @voiceTextLowConfidence.
  ///
  /// In uz, this message translates to:
  /// **'Matn noaniq chiqdi. Til to\'g\'ri tanlanganmi?'**
  String get voiceTextLowConfidence;

  /// No description provided for @voiceTextChangeLang.
  ///
  /// In uz, this message translates to:
  /// **'Tilni almashtirish'**
  String get voiceTextChangeLang;

  /// No description provided for @voiceTextHide.
  ///
  /// In uz, this message translates to:
  /// **'Matnni yashirish'**
  String get voiceTextHide;

  /// No description provided for @voiceTextShow.
  ///
  /// In uz, this message translates to:
  /// **'Matnni ko\'rsatish'**
  String get voiceTextShow;

  /// No description provided for @voiceTextMore.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'proq'**
  String get voiceTextMore;

  /// No description provided for @voiceTextCopy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxa olish'**
  String get voiceTextCopy;

  /// No description provided for @voiceTextCopied.
  ///
  /// In uz, this message translates to:
  /// **'Matndan nusxa olindi'**
  String get voiceTextCopied;

  /// No description provided for @voiceTextA11y.
  ///
  /// In uz, this message translates to:
  /// **'Telefonda o\'girildi: {text}'**
  String voiceTextA11y(String text);

  /// No description provided for @voiceTextErrUzbek.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha nutqni matnga o\'girish tez orada qo\'shiladi.'**
  String get voiceTextErrUzbek;

  /// No description provided for @voiceTextErrLang.
  ///
  /// In uz, this message translates to:
  /// **'Bu tilni telefon matnga o\'gira olmaydi.'**
  String get voiceTextErrLang;

  /// No description provided for @voiceTextErrSetup.
  ///
  /// In uz, this message translates to:
  /// **'Telefonda diktovka tili o\'rnatilmagan ({lang}): Sozlamalar → Umumiy → Klaviatura → Diktovka tillari.'**
  String voiceTextErrSetup(String lang);

  /// No description provided for @voiceTextErrDictationOff.
  ///
  /// In uz, this message translates to:
  /// **'Telefonda diktovka o\'chirilgan: Sozlamalar → Umumiy → Klaviatura → «Diktovkani yoqish».'**
  String get voiceTextErrDictationOff;

  /// No description provided for @voiceTextErrModelOffline.
  ///
  /// In uz, this message translates to:
  /// **'Til modelini yuklab olish uchun bir marta internet kerak.'**
  String get voiceTextErrModelOffline;

  /// No description provided for @voiceTextErrFormat.
  ///
  /// In uz, this message translates to:
  /// **'Bu ovozli xabar formatini o\'qib bo\'lmadi.'**
  String get voiceTextErrFormat;

  /// No description provided for @voiceTextErrEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabarda nutq topilmadi.'**
  String get voiceTextErrEmpty;

  /// No description provided for @voiceTextErrTooLong.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar juda uzun. Faqat {minutes} daqiqagacha bo\'lgani matnga o\'giriladi.'**
  String voiceTextErrTooLong(int minutes);

  /// No description provided for @voiceTextErrPermission.
  ///
  /// In uz, this message translates to:
  /// **'Nutqni tanishga ruxsat berilmagan.'**
  String get voiceTextErrPermission;

  /// No description provided for @voiceTextOpenSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get voiceTextOpenSettings;

  /// No description provided for @voiceTextErrBusy.
  ///
  /// In uz, this message translates to:
  /// **'Telefon band. Birozdan keyin qayta urinib ko\'ring.'**
  String get voiceTextErrBusy;

  /// No description provided for @voiceTextErrFailed.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girib bo\'lmadi.'**
  String get voiceTextErrFailed;

  /// No description provided for @voiceTextLangLeadServer.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha va ruscha matnni Tezkor Himoya tayyorlaydi. Ovozli xabar suhbatda allaqachon saqlangan.'**
  String get voiceTextLangLeadServer;

  /// No description provided for @voiceTextByServer.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya o\'girdi'**
  String get voiceTextByServer;

  /// No description provided for @voiceTextA11yServer.
  ///
  /// In uz, this message translates to:
  /// **'Tezkor Himoya o\'girdi: {text}'**
  String voiceTextA11yServer(String text);

  /// No description provided for @voiceTextErrNotParticipant.
  ///
  /// In uz, this message translates to:
  /// **'Siz bu suhbat ishtirokchisi emassiz. Shuning uchun matnga o\'girib bo\'lmaydi.'**
  String get voiceTextErrNotParticipant;

  /// No description provided for @voiceTextErrRateLimited.
  ///
  /// In uz, this message translates to:
  /// **'So\'rovlar juda ko\'p bo\'ldi. Birozdan keyin qayta urinib ko\'ring.'**
  String get voiceTextErrRateLimited;

  /// No description provided for @voiceTextErrSttUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish vaqtincha ishlamayapti. Birozdan keyin qayta urinib ko\'ring.'**
  String get voiceTextErrSttUnavailable;

  /// No description provided for @voiceTextRetryIn.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish · {time}'**
  String voiceTextRetryIn(String time);

  /// No description provided for @voiceTextErrNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar topilmadi. U o\'chirilgan bo\'lishi mumkin.'**
  String get voiceTextErrNotFound;

  /// No description provided for @voiceTextErrLangRejected.
  ///
  /// In uz, this message translates to:
  /// **'Bu tilda matnga o\'girib bo\'lmaydi. Boshqa tilni tanlang.'**
  String get voiceTextErrLangRejected;

  /// No description provided for @workspaceTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fayllarim'**
  String get workspaceTitle;

  /// No description provided for @workspaceCaseTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ish fayllari'**
  String get workspaceCaseTitle;

  /// No description provided for @workspaceSearchHints.
  ///
  /// In uz, this message translates to:
  /// **'Fayl yoki papka nomini yozing\nFayl yoki papka nomi\nQidirish'**
  String get workspaceSearchHints;

  /// No description provided for @workspaceSearchClear.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruvni tozalash'**
  String get workspaceSearchClear;

  /// No description provided for @workspaceFilterRecent.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggilar'**
  String get workspaceFilterRecent;

  /// No description provided for @workspaceFilterStarred.
  ///
  /// In uz, this message translates to:
  /// **'Yulduzchali'**
  String get workspaceFilterStarred;

  /// No description provided for @workspacePathLabel.
  ///
  /// In uz, this message translates to:
  /// **'Joylashuv'**
  String get workspacePathLabel;

  /// No description provided for @workspaceStorage.
  ///
  /// In uz, this message translates to:
  /// **'Xotira: {used} / {total}'**
  String workspaceStorage(String used, String total);

  /// No description provided for @workspaceStorageAlmost.
  ///
  /// In uz, this message translates to:
  /// **'Xotira deyarli to\'ldi: {used} / {total}'**
  String workspaceStorageAlmost(String used, String total);

  /// No description provided for @workspaceStorageFull.
  ///
  /// In uz, this message translates to:
  /// **'Xotira to\'ldi: {used} / {total}'**
  String workspaceStorageFull(String used, String total);

  /// No description provided for @workspaceItems.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Bo\'sh} other{{count} ta element}}'**
  String workspaceItems(int count);

  /// No description provided for @workspaceScanPending.
  ///
  /// In uz, this message translates to:
  /// **'Tekshirilmoqda'**
  String get workspaceScanPending;

  /// No description provided for @workspaceScanBlocked.
  ///
  /// In uz, this message translates to:
  /// **'Xavfli fayl'**
  String get workspaceScanBlocked;

  /// No description provided for @workspaceScanPendingOpen.
  ///
  /// In uz, this message translates to:
  /// **'Fayl xavfsizlik tekshiruvidan o\'tmoqda. Birozdan keyin oching.'**
  String get workspaceScanPendingOpen;

  /// No description provided for @workspaceScanBlockedOpen.
  ///
  /// In uz, this message translates to:
  /// **'Fayl xavfsizlik tekshiruvidan o\'tmadi. Uni ochib bo\'lmaydi.'**
  String get workspaceScanBlockedOpen;

  /// No description provided for @workspaceNewFolder.
  ///
  /// In uz, this message translates to:
  /// **'Yangi papka'**
  String get workspaceNewFolder;

  /// No description provided for @workspaceNewFolderLead.
  ///
  /// In uz, this message translates to:
  /// **'Papka «{place}» ichida yaratiladi.'**
  String workspaceNewFolderLead(String place);

  /// No description provided for @workspaceUpload.
  ///
  /// In uz, this message translates to:
  /// **'Yuklash'**
  String get workspaceUpload;

  /// No description provided for @workspaceUploadTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fayl qo\'shish'**
  String get workspaceUploadTitle;

  /// No description provided for @workspaceUploadScan.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni skanerlash'**
  String get workspaceUploadScan;

  /// No description provided for @workspaceUploadScanHint.
  ///
  /// In uz, this message translates to:
  /// **'Kamera bilan, PDF bo\'lib saqlanadi'**
  String get workspaceUploadScanHint;

  /// No description provided for @workspaceUploadGallery.
  ///
  /// In uz, this message translates to:
  /// **'Galereyadan'**
  String get workspaceUploadGallery;

  /// No description provided for @workspaceUploadGalleryHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir nechta rasm tanlash mumkin'**
  String get workspaceUploadGalleryHint;

  /// No description provided for @workspaceUploadFiles.
  ///
  /// In uz, this message translates to:
  /// **'Fayl tanlash'**
  String get workspaceUploadFiles;

  /// No description provided for @workspaceUploadFilesHint.
  ///
  /// In uz, this message translates to:
  /// **'Bir nechta fayl, har biri {mb} MB gacha'**
  String workspaceUploadFilesHint(int mb);

  /// No description provided for @workspaceScanName.
  ///
  /// In uz, this message translates to:
  /// **'Skan {date}'**
  String workspaceScanName(String date);

  /// No description provided for @workspaceUploading.
  ///
  /// In uz, this message translates to:
  /// **'Yuklanmoqda · {done} / {total}'**
  String workspaceUploading(int done, int total);

  /// No description provided for @workspaceUploadStop.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatish'**
  String get workspaceUploadStop;

  /// No description provided for @workspaceUploaded.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta fayl yuklandi}}'**
  String workspaceUploaded(int count);

  /// No description provided for @workspaceUploadFailed.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta fayl yuklanmadi}}'**
  String workspaceUploadFailed(int count);

  /// No description provided for @workspaceErrQuota.
  ///
  /// In uz, this message translates to:
  /// **'Xotira chegarasi to\'ldi. Keraksiz fayllarni o\'chirib, qayta urinib ko\'ring.'**
  String get workspaceErrQuota;

  /// No description provided for @workspaceErrType.
  ///
  /// In uz, this message translates to:
  /// **'Bu turdagi fayl qabul qilinmaydi'**
  String get workspaceErrType;

  /// No description provided for @workspaceErrTooBig.
  ///
  /// In uz, this message translates to:
  /// **'Fayl {mb} MB dan katta'**
  String workspaceErrTooBig(int mb);

  /// No description provided for @workspaceErrEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Fayl bo\'sh'**
  String get workspaceErrEmpty;

  /// No description provided for @workspaceErrStopped.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatildi'**
  String get workspaceErrStopped;

  /// No description provided for @workspaceErrPicker.
  ///
  /// In uz, this message translates to:
  /// **'Faylni tanlab bo\'lmadi. Qayta urinib ko\'ring.'**
  String get workspaceErrPicker;

  /// No description provided for @workspaceEmptyRoot.
  ///
  /// In uz, this message translates to:
  /// **'Hali fayl yo\'q'**
  String get workspaceEmptyRoot;

  /// No description provided for @workspaceEmptyRootText.
  ///
  /// In uz, this message translates to:
  /// **'Ish hujjatlarini shu yerda saqlang: skanerlang, galereyadan yoki telefondagi fayllardan yuklang.'**
  String get workspaceEmptyRootText;

  /// No description provided for @workspaceEmptyFolder.
  ///
  /// In uz, this message translates to:
  /// **'Papka bo\'sh'**
  String get workspaceEmptyFolder;

  /// No description provided for @workspaceEmptyFolderText.
  ///
  /// In uz, this message translates to:
  /// **'Fayl yuklang yoki ichida yangi papka yarating.'**
  String get workspaceEmptyFolderText;

  /// No description provided for @workspaceRecentEmpty.
  ///
  /// In uz, this message translates to:
  /// **'So\'nggi fayllar yo\'q'**
  String get workspaceRecentEmpty;

  /// No description provided for @workspaceRecentEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Eng oxirgi yuklangan 10 ta fayl shu yerda ko\'rinadi.'**
  String get workspaceRecentEmptyText;

  /// No description provided for @workspaceStarredEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Yulduzchali fayllar yo\'q'**
  String get workspaceStarredEmpty;

  /// No description provided for @workspaceStarredEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Muhim fayl va papkalarni «⋮» orqali yulduzcha bilan belgilang.'**
  String get workspaceStarredEmptyText;

  /// No description provided for @workspaceSearchEmpty.
  ///
  /// In uz, this message translates to:
  /// **'«{query}» bo\'yicha hech narsa topilmadi'**
  String workspaceSearchEmpty(String query);

  /// No description provided for @workspaceSearchEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa so\'z bilan qidirib ko\'ring.'**
  String get workspaceSearchEmptyText;

  /// No description provided for @workspaceForbiddenTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hali ochilmagan'**
  String get workspaceForbiddenTitle;

  /// No description provided for @workspaceForbiddenText.
  ///
  /// In uz, this message translates to:
  /// **'Fayllar bo\'limi hisobingiz tasdiqlangandan keyin ochiladi.'**
  String get workspaceForbiddenText;

  /// No description provided for @workspaceActions.
  ///
  /// In uz, this message translates to:
  /// **'Amallar'**
  String get workspaceActions;

  /// No description provided for @workspaceMenuShare.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get workspaceMenuShare;

  /// No description provided for @workspaceMenuComments.
  ///
  /// In uz, this message translates to:
  /// **'Izohlar'**
  String get workspaceMenuComments;

  /// No description provided for @workspaceMenuVersions.
  ///
  /// In uz, this message translates to:
  /// **'Versiyalar'**
  String get workspaceMenuVersions;

  /// No description provided for @workspaceMenuRename.
  ///
  /// In uz, this message translates to:
  /// **'Nomini o\'zgartirish'**
  String get workspaceMenuRename;

  /// No description provided for @workspaceMenuStar.
  ///
  /// In uz, this message translates to:
  /// **'Yulduzcha qo\'yish'**
  String get workspaceMenuStar;

  /// No description provided for @workspaceMenuUnstar.
  ///
  /// In uz, this message translates to:
  /// **'Yulduzchani olib tashlash'**
  String get workspaceMenuUnstar;

  /// No description provided for @workspaceMenuMove.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa papkaga ko\'chirish'**
  String get workspaceMenuMove;

  /// No description provided for @workspaceFolderName.
  ///
  /// In uz, this message translates to:
  /// **'Papka nomi'**
  String get workspaceFolderName;

  /// No description provided for @workspaceFileName.
  ///
  /// In uz, this message translates to:
  /// **'Fayl nomi'**
  String get workspaceFileName;

  /// No description provided for @workspaceCreate.
  ///
  /// In uz, this message translates to:
  /// **'Yaratish'**
  String get workspaceCreate;

  /// No description provided for @workspaceNameEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Nomni yozing'**
  String get workspaceNameEmpty;

  /// No description provided for @workspaceMoveTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qayerga ko\'chiramiz?'**
  String get workspaceMoveTitle;

  /// No description provided for @workspaceMoveTop.
  ///
  /// In uz, this message translates to:
  /// **'Eng yuqori daraja'**
  String get workspaceMoveTop;

  /// No description provided for @workspaceMoved.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» ko\'chirildi'**
  String workspaceMoved(String name);

  /// No description provided for @workspaceSelectMove.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'chirish'**
  String get workspaceSelectMove;

  /// No description provided for @workspaceMovedMany.
  ///
  /// In uz, this message translates to:
  /// **'{n, plural, other{{n} ta fayl ko\'chirildi}}'**
  String workspaceMovedMany(int n);

  /// No description provided for @workspaceMovedTo.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» «{folder}» papkasiga ko\'chirildi'**
  String workspaceMovedTo(String name, String folder);

  /// No description provided for @workspaceMoveNewFolderHint.
  ///
  /// In uz, this message translates to:
  /// **'Yaratib, shu papkaga ko\'chirish'**
  String get workspaceMoveNewFolderHint;

  /// No description provided for @workspaceMoveSomeFailed.
  ///
  /// In uz, this message translates to:
  /// **'{n, plural, other{{n} ta faylni ko\'chirib bo\'lmadi}}'**
  String workspaceMoveSomeFailed(int n);

  /// No description provided for @workspaceDropHere.
  ///
  /// In uz, this message translates to:
  /// **'Shu papkaga tashlang'**
  String get workspaceDropHere;

  /// No description provided for @workspaceDeleteTitle.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» o\'chirilsinmi?'**
  String workspaceDeleteTitle(String name);

  /// No description provided for @workspaceDeleteFileLead.
  ///
  /// In uz, this message translates to:
  /// **'Fayl butunlay o\'chadi. Buni qaytarib bo\'lmaydi.'**
  String get workspaceDeleteFileLead;

  /// No description provided for @workspaceDeleteFolderLead.
  ///
  /// In uz, this message translates to:
  /// **'Papka ichidagi hamma narsa bilan o\'chadi. Buni qaytarib bo\'lmaydi.'**
  String get workspaceDeleteFolderLead;

  /// No description provided for @workspaceDeleteInside.
  ///
  /// In uz, this message translates to:
  /// **'Ichida: {list}'**
  String workspaceDeleteInside(String list);

  /// No description provided for @workspaceFoldersCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta papka}}'**
  String workspaceFoldersCount(int count);

  /// No description provided for @workspaceFilesCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta fayl}}'**
  String workspaceFilesCount(int count);

  /// No description provided for @workspaceDeleted.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» o\'chirildi'**
  String workspaceDeleted(String name);

  /// No description provided for @workspaceActionFailed.
  ///
  /// In uz, this message translates to:
  /// **'Amalni bajarib bo\'lmadi'**
  String get workspaceActionFailed;

  /// No description provided for @workspaceOpenFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ochib bo\'lmadi'**
  String get workspaceOpenFailed;

  /// No description provided for @workspaceShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Faylni ulashib bo\'lmadi'**
  String get workspaceShareFailed;

  /// No description provided for @workspaceOpening.
  ///
  /// In uz, this message translates to:
  /// **'Ochilmoqda'**
  String get workspaceOpening;

  /// No description provided for @workspaceFileTitle.
  ///
  /// In uz, this message translates to:
  /// **'Fayl haqida'**
  String get workspaceFileTitle;

  /// No description provided for @workspaceFileAdded.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shilgan: {date}'**
  String workspaceFileAdded(String date);

  /// No description provided for @workspaceCommentsCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Hali izoh yo\'q} other{{count} ta izoh}}'**
  String workspaceCommentsCount(int count);

  /// No description provided for @workspaceCommentsHint.
  ///
  /// In uz, this message translates to:
  /// **'Fayl haqida eslatma yozing'**
  String get workspaceCommentsHint;

  /// No description provided for @workspaceCommentsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: qaysi sud majlisi uchun kerak yoki mijoz nimani so\'radi.'**
  String get workspaceCommentsEmptyText;

  /// No description provided for @workspaceCommentAdd.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shish'**
  String get workspaceCommentAdd;

  /// No description provided for @workspaceVersionsCount.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, =0{Hali versiya yo\'q} other{{count} ta versiya}}'**
  String workspaceVersionsCount(int count);

  /// No description provided for @workspaceVersionNumber.
  ///
  /// In uz, this message translates to:
  /// **'{number}-versiya'**
  String workspaceVersionNumber(int number);

  /// No description provided for @workspaceVersionUnnamed.
  ///
  /// In uz, this message translates to:
  /// **'Versiya'**
  String get workspaceVersionUnnamed;

  /// No description provided for @workspaceVersionAdd.
  ///
  /// In uz, this message translates to:
  /// **'Versiyani saqlash'**
  String get workspaceVersionAdd;

  /// No description provided for @workspaceVersionAddLead.
  ///
  /// In uz, this message translates to:
  /// **'Faylning hozirgi holati izoh bilan versiyalar tarixiga yoziladi.'**
  String get workspaceVersionAddLead;

  /// No description provided for @workspaceVersionNote.
  ///
  /// In uz, this message translates to:
  /// **'Izoh (ixtiyoriy)'**
  String get workspaceVersionNote;

  /// No description provided for @workspaceVersionSaved.
  ///
  /// In uz, this message translates to:
  /// **'Versiya saqlandi'**
  String get workspaceVersionSaved;

  /// No description provided for @workspaceVersionsEmptyText.
  ///
  /// In uz, this message translates to:
  /// **'Muhim o\'zgarishdan oldin versiyani saqlab qo\'ying.'**
  String get workspaceVersionsEmptyText;

  /// Fayl hajmi birliklari: bayt|kilobayt|megabayt|gigabayt (| bilan ajratilgan, tartib o'zgarmaydi)
  ///
  /// In uz, this message translates to:
  /// **'B|KB|MB|GB'**
  String get workspaceSizeUnits;

  /// No description provided for @workspaceScansFolder.
  ///
  /// In uz, this message translates to:
  /// **'Skanerlangan hujjatlar'**
  String get workspaceScansFolder;

  /// No description provided for @workspaceScansCount.
  ///
  /// In uz, this message translates to:
  /// **'{n} ta skan · faqat shu telefonda'**
  String workspaceScansCount(int n);

  /// No description provided for @workspaceScansEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatni kamera bilan skanerlang'**
  String get workspaceScansEmpty;

  /// No description provided for @workspaceEmptyShowAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini ko\'rish'**
  String get workspaceEmptyShowAll;

  /// No description provided for @workspaceClientFolderTag.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz papkasi'**
  String get workspaceClientFolderTag;

  /// No description provided for @workspaceClientsRootTag.
  ///
  /// In uz, this message translates to:
  /// **'Har bir mijozga alohida papka'**
  String get workspaceClientsRootTag;

  /// No description provided for @workspaceChatFiles.
  ///
  /// In uz, this message translates to:
  /// **'Chatdagi fayllar'**
  String get workspaceChatFiles;

  /// No description provided for @workspaceChatFilesFailed.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha o\'qib bo\'lmadi'**
  String get workspaceChatFilesFailed;

  /// No description provided for @workspaceChatFilesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Chatda hali fayl yo\'q'**
  String get workspaceChatFilesEmpty;

  /// No description provided for @workspaceChatVoices.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta ovozli}}'**
  String workspaceChatVoices(int count);

  /// No description provided for @workspaceChatDocs.
  ///
  /// In uz, this message translates to:
  /// **'Hujjatlar'**
  String get workspaceChatDocs;

  /// No description provided for @workspaceChatImages.
  ///
  /// In uz, this message translates to:
  /// **'Rasmlar'**
  String get workspaceChatImages;

  /// No description provided for @workspaceChatVoicesTab.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli'**
  String get workspaceChatVoicesTab;

  /// No description provided for @workspaceChatFilesNone.
  ///
  /// In uz, this message translates to:
  /// **'Bu turda fayl yo\'q'**
  String get workspaceChatFilesNone;

  /// No description provided for @workspaceChatFromClient.
  ///
  /// In uz, this message translates to:
  /// **'Mijoz yubordi'**
  String get workspaceChatFromClient;

  /// No description provided for @workspaceChatFromMe.
  ///
  /// In uz, this message translates to:
  /// **'Siz yubordingiz'**
  String get workspaceChatFromMe;

  /// No description provided for @workspaceChatVoiceNote.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli xabar'**
  String get workspaceChatVoiceNote;

  /// No description provided for @workspaceChatOpenChat.
  ///
  /// In uz, this message translates to:
  /// **'Chatni ochish'**
  String get workspaceChatOpenChat;

  /// No description provided for @workspaceChatTranscribing.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girilmoqda…'**
  String get workspaceChatTranscribing;

  /// No description provided for @workspaceChatTranscribe.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish'**
  String get workspaceChatTranscribe;

  /// No description provided for @workspaceSttConvert.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish'**
  String get workspaceSttConvert;

  /// No description provided for @workspaceSttSelected.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta tanlandi}}'**
  String workspaceSttSelected(int count);

  /// No description provided for @workspaceSttSelectAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasini tanlash'**
  String get workspaceSttSelectAll;

  /// No description provided for @workspaceSttSelectCancel.
  ///
  /// In uz, this message translates to:
  /// **'Tanlashni bekor qilish'**
  String get workspaceSttSelectCancel;

  /// No description provided for @workspaceSttSelectLimit.
  ///
  /// In uz, this message translates to:
  /// **'Bir vaqtda {max} tagacha fayl tanlash mumkin.'**
  String workspaceSttSelectLimit(int max);

  /// No description provided for @workspaceSttQueued.
  ///
  /// In uz, this message translates to:
  /// **'Navbatda'**
  String get workspaceSttQueued;

  /// No description provided for @workspaceSttProcessing.
  ///
  /// In uz, this message translates to:
  /// **'O\'girilmoqda'**
  String get workspaceSttProcessing;

  /// No description provided for @workspaceSttReady.
  ///
  /// In uz, this message translates to:
  /// **'Matn tayyor'**
  String get workspaceSttReady;

  /// No description provided for @workspaceSttFailed.
  ///
  /// In uz, this message translates to:
  /// **'Xato'**
  String get workspaceSttFailed;

  /// No description provided for @workspaceSttNotAudio.
  ///
  /// In uz, this message translates to:
  /// **'Audio emas'**
  String get workspaceSttNotAudio;

  /// No description provided for @workspaceSttHint.
  ///
  /// In uz, this message translates to:
  /// **'Uzun yozuvlar bir necha daqiqa olishi mumkin. Ilovani yopishingiz mumkin. Tayyor bo\'lgach xabar beramiz.'**
  String get workspaceSttHint;

  /// No description provided for @workspaceSttLangTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv qaysi tilda?'**
  String get workspaceSttLangTitle;

  /// No description provided for @workspaceSttLangAuto.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik'**
  String get workspaceSttLangAuto;

  /// No description provided for @workspaceSttLangUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get workspaceSttLangUz;

  /// No description provided for @workspaceSttLangRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get workspaceSttLangRu;

  /// No description provided for @workspaceSttLangRuHint.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv ruscha bo\'lsa, «Русский»ni tanlang.'**
  String get workspaceSttLangRuHint;

  /// No description provided for @workspaceSttSheetLead.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta yozuv matnga o\'giriladi.}}'**
  String workspaceSttSheetLead(int count);

  /// No description provided for @workspaceSttSent.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta yozuv navbatga qo\'shildi}}'**
  String workspaceSttSent(int count);

  /// No description provided for @workspaceSttAlreadyReady.
  ///
  /// In uz, this message translates to:
  /// **'Matn allaqachon tayyor'**
  String get workspaceSttAlreadyReady;

  /// No description provided for @workspaceSttSkipped.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{Audio bo\'lmagan {count} ta fayl matnga o\'girilmaydi.}}'**
  String workspaceSttSkipped(int count);

  /// No description provided for @workspaceSttRateTitle.
  ///
  /// In uz, this message translates to:
  /// **'Biroz kuting'**
  String get workspaceSttRateTitle;

  /// No description provided for @workspaceSttRateText.
  ///
  /// In uz, this message translates to:
  /// **'Bir soatda 60 tagacha faylni matnga o\'girish mumkin.'**
  String get workspaceSttRateText;

  /// No description provided for @workspaceSttRateWait.
  ///
  /// In uz, this message translates to:
  /// **'{time} dan keyin qayta urinib ko\'ring.'**
  String workspaceSttRateWait(String time);

  /// No description provided for @workspaceSttForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girish faqat tasdiqlangan advokat va yuristlarga ochiq.'**
  String get workspaceSttForbidden;

  /// No description provided for @workspaceSttFileForbidden.
  ///
  /// In uz, this message translates to:
  /// **'Bu faylga kirish huquqingiz yo\'q.'**
  String get workspaceSttFileForbidden;

  /// No description provided for @workspaceSttFileNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Fayl topilmadi. U o\'chirilgan bo\'lishi mumkin.'**
  String get workspaceSttFileNotFound;

  /// No description provided for @workspaceSttErrUnreadable.
  ///
  /// In uz, this message translates to:
  /// **'Fayl buzilgan yoki formati mos kelmaydi.'**
  String get workspaceSttErrUnreadable;

  /// No description provided for @workspaceSttErrTooLong.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv juda uzun. Eng ko\'pi bilan 4 soat bo\'lishi mumkin.'**
  String get workspaceSttErrTooLong;

  /// No description provided for @workspaceSttErrMissing.
  ///
  /// In uz, this message translates to:
  /// **'Fayl endi mavjud emas.'**
  String get workspaceSttErrMissing;

  /// No description provided for @workspaceSttErrStale.
  ///
  /// In uz, this message translates to:
  /// **'O\'girish juda uzoq davom etdi. Qayta urinib ko\'ring.'**
  String get workspaceSttErrStale;

  /// No description provided for @workspaceSttErrBusy.
  ///
  /// In uz, this message translates to:
  /// **'Xizmat hozir band. Birozdan keyin qayta urinib ko\'ring.'**
  String get workspaceSttErrBusy;

  /// No description provided for @workspaceSttErrFailed.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girib bo\'lmadi. Qayta urinib ko\'ring.'**
  String get workspaceSttErrFailed;

  /// No description provided for @workspaceSttMenuView.
  ///
  /// In uz, this message translates to:
  /// **'Matnni ko\'rish'**
  String get workspaceSttMenuView;

  /// No description provided for @workspaceSttTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv matni'**
  String get workspaceSttTitle;

  /// No description provided for @workspaceSttMachine.
  ///
  /// In uz, this message translates to:
  /// **'Matn avtomatik tayyorlandi. Unda xatolar bo\'lishi mumkin.'**
  String get workspaceSttMachine;

  /// No description provided for @workspaceSttCopied.
  ///
  /// In uz, this message translates to:
  /// **'Matn nusxalandi'**
  String get workspaceSttCopied;

  /// No description provided for @workspaceSttShareFailed.
  ///
  /// In uz, this message translates to:
  /// **'Matnni ulashib bo\'lmadi'**
  String get workspaceSttShareFailed;

  /// No description provided for @workspaceSttTabText.
  ///
  /// In uz, this message translates to:
  /// **'Matn'**
  String get workspaceSttTabText;

  /// No description provided for @workspaceSttTabTimes.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt bo\'yicha'**
  String get workspaceSttTabTimes;

  /// No description provided for @workspaceSttNoSpeech.
  ///
  /// In uz, this message translates to:
  /// **'Nutq topilmadi'**
  String get workspaceSttNoSpeech;

  /// No description provided for @workspaceSttNoSpeechText.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvda tanib olinadigan nutq yo\'q.'**
  String get workspaceSttNoSpeechText;

  /// No description provided for @workspaceSttNotRequested.
  ///
  /// In uz, this message translates to:
  /// **'Hali matnga o\'girilmagan'**
  String get workspaceSttNotRequested;

  /// No description provided for @workspaceSttNotRequestedText.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvni matnga o\'girsangiz, matn shu yerda chiqadi.'**
  String get workspaceSttNotRequestedText;

  /// No description provided for @workspaceSttQueuedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Navbatda turibdi'**
  String get workspaceSttQueuedTitle;

  /// No description provided for @workspaceSttProcessingTitle.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girilmoqda'**
  String get workspaceSttProcessingTitle;

  /// No description provided for @workspaceSttFailedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Matnga o\'girib bo\'lmadi'**
  String get workspaceSttFailedTitle;

  /// No description provided for @workspaceSttLangNameUz.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha'**
  String get workspaceSttLangNameUz;

  /// No description provided for @workspaceSttLangNameRu.
  ///
  /// In uz, this message translates to:
  /// **'Ruscha'**
  String get workspaceSttLangNameRu;

  /// No description provided for @workspaceSttExportTitle.
  ///
  /// In uz, this message translates to:
  /// **'Avtomatik tayyorlangan matn'**
  String get workspaceSttExportTitle;

  /// No description provided for @workspaceSttExportName.
  ///
  /// In uz, this message translates to:
  /// **'{name} matni'**
  String workspaceSttExportName(String name);

  /// No description provided for @workspaceSttSeek.
  ///
  /// In uz, this message translates to:
  /// **'{time} dan tinglash'**
  String workspaceSttSeek(String time);

  /// No description provided for @workspaceSttCaf.
  ///
  /// In uz, this message translates to:
  /// **'CAF yozuvi qabul qilinmaydi. Uni M4A yoki WAV qilib saqlang.'**
  String get workspaceSttCaf;

  /// No description provided for @workspaceSttOfferTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yozuvlar yuklandi'**
  String get workspaceSttOfferTitle;

  /// No description provided for @workspaceSttOfferText.
  ///
  /// In uz, this message translates to:
  /// **'{count, plural, other{{count} ta yozuvni matnga o\'girish mumkin.}}'**
  String workspaceSttOfferText(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'uz':
      {
        switch (locale.scriptCode) {
          case 'Cyrl':
            return AppLocalizationsUzCyrl();
          case 'Latn':
            return AppLocalizationsUzLatn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

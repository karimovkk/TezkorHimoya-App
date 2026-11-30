// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get aiTitle => 'Искусственный интеллект';

  @override
  String get aiNewChat => 'Новый чат';

  @override
  String get aiChatsTitle => 'Чаты';

  @override
  String get aiNoChats => 'Пока нет чатов';

  @override
  String get aiNoChatsHint =>
      'Напишите правовой вопрос. TH AI ответит со ссылками на закон.';

  @override
  String get aiGroupToday => 'Сегодня';

  @override
  String get aiGroupYesterday => 'Вчера';

  @override
  String get aiGroupWeek => 'На этой неделе';

  @override
  String get aiGroupOlder => 'Ранее';

  @override
  String get aiEmptyTitle => 'Чем могу помочь?';

  @override
  String get aiEmptyText =>
      'Спросите о своей ситуации, документе или деле. TH AI ответит со ссылками на закон.';

  @override
  String aiHi(String name) {
    return 'Здравствуйте, $name';
  }

  @override
  String get aiCapCites => 'Со ссылками на закон';

  @override
  String get aiCapPrivate => 'Личные данные скрываются';

  @override
  String get aiCapAlways => 'Отвечает 24/7';

  @override
  String get aiSuggestion1 => 'Меня вызвали на допрос. Какие у меня права?';

  @override
  String get aiSuggestion2 => 'Как составить договор аренды?';

  @override
  String get aiSuggestion3 => 'Мне 3 месяца не платят зарплату.';

  @override
  String get aiSuggestion4 => 'Хочу открыть ООО и защитить товарный знак.';

  @override
  String get aiInputHint => 'Написать TH AI…';

  @override
  String get aiSend => 'Отправить';

  @override
  String get aiDisclaimer =>
      'TH AI может ошибаться. Окончательное юридическое решение остаётся за адвокатом.';

  @override
  String get aiPrivacyNote =>
      'Личные данные (телефон, email, ПИНФЛ, паспорт) скрываются перед отправкой.';

  @override
  String get aiGuestDailyLimit =>
      'Вопросы для гостей закончились. Чтобы продолжить, зарегистрируйтесь или войдите.';

  @override
  String get aiGuestTotalLimit =>
      'Гостевые вопросы закончились. Зарегистрируйтесь, чтобы продолжить.';

  @override
  String get aiLimitReached =>
      'Гостевые вопросы закончились. Подтвердите номер телефона, чтобы продолжить.';

  @override
  String get aiGuestGateTitle => 'Гостевые вопросы закончились';

  @override
  String get aiGuestGateText =>
      'Зарегистрируйтесь, чтобы продолжить задавать вопросы.';

  @override
  String get aiGuestRegister => 'Регистрация';

  @override
  String get aiGuestLogin => 'Войти';

  @override
  String aiGuestRemaining(int count) {
    return 'Вопросов без регистрации осталось: $count';
  }

  @override
  String get aiSources => 'Источники';

  @override
  String get aiCheckedDocs => 'Проверенные документы';

  @override
  String aiMoreSources(int count) {
    return 'Ещё $count';
  }

  @override
  String get aiShowMore => 'Показать полностью';

  @override
  String get aiShowLess => 'Свернуть';

  @override
  String get aiOpenSource => 'Открыть статью';

  @override
  String get aiCreateDocRequest => 'Создать запрос документа';

  @override
  String get aiThinkingSub => 'На основе законодательства Узбекистана';

  @override
  String get aiElapsed => 'Прошло времени';

  @override
  String get aiSlow =>
      'Ответ готовится. На сложный вопрос это может занять больше минуты.';

  @override
  String get aiStepThinking => 'Анализ вопроса';

  @override
  String get aiStepSearching => 'Поиск по базе законодательства';

  @override
  String get aiStepReading => 'Изучение нормативных актов';

  @override
  String get aiStepSelecting => 'Подбор нужных статей';

  @override
  String get aiStepWriting => 'Составление ответа';

  @override
  String get aiStepVerifying => 'Проверка ответа по источникам';

  @override
  String get aiLabelBadge => 'Создано ИИ';

  @override
  String get aiLabelText =>
      'Это не юридическая консультация. Уточните у юриста.';

  @override
  String get aiNotSent => 'Не удалось получить ответ на вопрос.';

  @override
  String get aiHeroTitle => 'TH AI';

  @override
  String get aiHeroLead =>
      'Мгновенный ответ на правовой вопрос — со ссылками на статьи закона.';

  @override
  String get aiSuggestionsTitle => 'Частые вопросы';

  @override
  String get aiHistoryTitle => 'Недавние чаты';

  @override
  String get aiTyping => 'Пишет ответ…';

  @override
  String get aiScrollDown => 'Вниз';

  @override
  String get aiAskHints =>
      'Опишите ситуацию простыми словами — Tezkor Himoya поймёт и подскажет путь к решению\nОпишите ситуацию простыми словами — Tezkor Himoya поймёт\nОпишите ситуацию простыми словами\nОпишите ситуацию…\nЧто случилось?';

  @override
  String get aiWorkAskAi => 'Спросить TH AI';

  @override
  String get aiWorkQueueAi => 'TH AI: разобрать очередь';

  @override
  String get aiWorkAiMade => 'Подготовлено AI';

  @override
  String get aiWorkShare => 'Поделиться';

  @override
  String get aiWorkCaseTools => 'AI-инструменты';

  @override
  String get aiWorkCaseToolsSummary => 'Резюме, хронология, вопросы и другое';

  @override
  String get aiWorkCaseToolsLead =>
      'Только по материалам этого дела; персональные данные маскируются перед отправкой во внешний AI.';

  @override
  String get aiWorkCaseToolSummary => 'Резюме дела';

  @override
  String get aiWorkCaseToolChronology => 'Хронология';

  @override
  String get aiWorkCaseToolMissingDocs => 'Недостающие документы';

  @override
  String get aiWorkCaseToolQuestions => 'Вопросы клиенту';

  @override
  String get aiWorkCaseToolCompare => 'Сравнить версии';

  @override
  String get aiWorkCaseToolRunning => 'Готовится…';

  @override
  String aiWorkCaseToolApproved(String date) {
    return 'Подтверждено · $date';
  }

  @override
  String get aiWorkCaseToolDraft => 'Неподтверждённый результат';

  @override
  String get aiWorkCaseEditHint =>
      'Отредактируйте текст и подтвердите. Подтверждённый вариант сохраняется на телефоне.';

  @override
  String get aiWorkCaseApprove => 'Подтвердить';

  @override
  String get aiWorkCaseSaved => 'Результат подтверждён и сохранён';

  @override
  String get aiWorkCaseSaveError =>
      'Не удалось сохранить результат. Попробуйте ещё раз.';

  @override
  String get aiWorkCaseRegenerate => 'Подготовить заново';

  @override
  String get aiWorkCaseError => 'Не удалось получить результат AI.';

  @override
  String get aiWorkCaseErrDenied => 'AI-инструменты недоступны для этого дела.';

  @override
  String get aiWorkCaseErrRate =>
      'Слишком много запросов. Попробуйте чуть позже.';

  @override
  String get aiWorkCaseEmptyResult =>
      'AI вернул пустой результат. Подготовьте заново чуть позже.';

  @override
  String get aiWorkSearchOrders =>
      'Услуга, номер дела или клиент\nУслуга или клиент\nПоиск';

  @override
  String get aiWorkSearchUrgent =>
      'Клиент, номер дела, запрос или услуга\nКлиент, номер или услуга\nПоиск';

  @override
  String get aiWorkSearchDocs =>
      'Клиент, документ или услуга\nКлиент или документ\nПоиск';

  @override
  String get aiWorkSearchCases =>
      'Клиент, тип дела, номер или следующий шаг\nКлиент, тип дела или номер\nПоиск';

  @override
  String get aiWorkSearchClear => 'Очистить поиск';

  @override
  String get aiWorkFilters => 'Фильтры';

  @override
  String aiWorkFiltersCount(int n) {
    return 'Фильтры: $n';
  }

  @override
  String get aiWorkFilterReset => 'Сбросить фильтры';

  @override
  String get aiWorkFilterShow => 'Показать результаты';

  @override
  String get aiWorkOwner => 'Кто взял';

  @override
  String get aiWorkOwnerAll => 'Все';

  @override
  String get aiWorkOwnerFree => 'Не взятые';

  @override
  String get aiWorkOwnerMine => 'Взял я';

  @override
  String get aiWorkOwnerOthers => 'Взял другой адвокат';

  @override
  String get aiWorkKind => 'Тип услуги';

  @override
  String get aiWorkKindAll => 'Все типы';

  @override
  String get aiWorkPeriod => 'Период';

  @override
  String get aiWorkPeriodAll => 'За всё время';

  @override
  String get aiWorkPeriodToday => 'Сегодня';

  @override
  String get aiWorkPeriodWeek => 'Последние 7 дней';

  @override
  String get aiWorkPeriodMonth => 'Последние 30 дней';

  @override
  String get aiWorkSort => 'Сортировка';

  @override
  String get aiWorkSortAttention => 'По важности';

  @override
  String get aiWorkSortNew => 'Сначала новые';

  @override
  String get aiWorkSortOld => 'Сначала старые';

  @override
  String get aiWorkFlow => 'Тип работы';

  @override
  String get aiWorkFlowAll => 'Все';

  @override
  String get aiWorkDocType => 'Тип документа';

  @override
  String get aiWorkDocTypeAll => 'Все типы';

  @override
  String get aiWorkCaseStatus => 'Статус';

  @override
  String get aiWorkCaseStatusAll => 'Все статусы';

  @override
  String get aiWorkEmptyFiltered => 'По фильтру ничего не найдено';

  @override
  String get aiWorkEmptyFilteredText =>
      'Измените или сбросьте поиск и фильтры.';

  @override
  String get aiWorkDoneGroup => 'Завершённые';

  @override
  String get aiWorkCancelledGroup => 'Отменённые';

  @override
  String get aiWorkDocLate => 'Ждёт больше 24 часов';

  @override
  String get aiWorkReadOnly =>
      'Только просмотр: запросом управляет оператор Tezkor Himoya.';

  @override
  String get aiWorkSourceTitle => 'С чего открыть редактор?';

  @override
  String get aiWorkSourceLead =>
      'Выбранное откроется в редакторе. При смене источника текущая сессия редактора закрывается.';

  @override
  String get aiWorkSourceError =>
      'Не удалось сменить источник. Попробуйте ещё раз.';

  @override
  String get aiWorkSourceClaimFirst =>
      'Перед открытием редактора работу нужно взять из общей очереди.';

  @override
  String get aiWorkSourceDocxOnly => 'Источником может быть только файл .docx.';

  @override
  String get aiWorkSourceUploadHint => 'Загрузите свой файл .docx';

  @override
  String get aiWorkSourceTemplate => 'Чистый шаблон';

  @override
  String get aiWorkSourceBlank => 'Пустой документ';

  @override
  String get aiWorkSourceAiDraft => 'Черновик от ИИ';

  @override
  String get aiWorkSourceAttachment => 'Файл клиента';

  @override
  String get aiWorkSourceUpload => 'Загрузить свой файл';

  @override
  String get aiWorkSourceCurrent => 'Текущий источник';

  @override
  String get aiWorkSourceChanged => 'Источник редактора изменён';

  @override
  String get aiWorkSourceEntry => 'Источник редактора';

  @override
  String get aiWorkSourceEmpty =>
      'Других источников для этой работы нет. Можно загрузить свой файл.';

  @override
  String get authTitle => 'Вход';

  @override
  String get authLoginTitle => 'Вход в Tezkor Himoya';

  @override
  String get authLoginSubtitle => 'Войдите по номеру телефона';

  @override
  String get authLoginNote =>
      'Телефон и пароль используются только для безопасного входа.';

  @override
  String get authLoginFailed => 'Неверный телефон или пароль.';

  @override
  String authRetryIn(int seconds) {
    return 'Повторить через $seconds с';
  }

  @override
  String get authForgotPassword => 'Забыли пароль?';

  @override
  String get authNoAccount => 'Нет аккаунта?';

  @override
  String get authCreateAccount => 'Создать аккаунт';

  @override
  String get authHaveAccount => 'Уже есть аккаунт?';

  @override
  String get authGoLogin => 'Войти';

  @override
  String get authGuestAi => 'Спросить ИИ-помощника без регистрации';

  @override
  String get authServerError => 'Что-то пошло не так. Попробуйте чуть позже.';

  @override
  String get authTwoFaStartError =>
      'Не удалось начать подтверждение. Попробуйте войти ещё раз.';

  @override
  String get authLoginRequired =>
      'Аккаунт создан. В целях безопасности войдите с двухфакторным подтверждением.';

  @override
  String get authAccountCreated =>
      'Аккаунт создан. Войдите по номеру телефона и паролю.';

  @override
  String get authPhoneExists =>
      'Этот номер уже зарегистрирован. Войдите в аккаунт.';

  @override
  String get authTwoFaTitle => 'Двухфакторное подтверждение';

  @override
  String authTwoFaSubtitle(String phone) {
    return 'Введите код, отправленный на $phone';
  }

  @override
  String get authTwoFaTotpSubtitle =>
      'Введите 6-значный код из приложения-аутентификатора';

  @override
  String get authTwoFaVerify => 'Подтвердить и войти';

  @override
  String get authTwoFaTimedOut =>
      'Время подтверждения истекло. Войдите снова и введите новый код из приложения.';

  @override
  String get authTwoFaSignInAgain => 'Войти снова';

  @override
  String get authTwoFaMissing => 'Подтверждение не найдено. Войдите снова.';

  @override
  String get authOtpIncorrect => 'Неверный код. Попробуйте снова.';

  @override
  String get authOtpExpired => 'Срок кода истёк. Запросите новый.';

  @override
  String authOtpExpiresIn(String time) {
    return 'Код действует ещё $time';
  }

  @override
  String authOtpBlockedFor(String time) {
    return 'Ввести код снова можно через $time.';
  }

  @override
  String get authOtpBlockedTitle => 'Ввод кода временно заблокирован';

  @override
  String get authOtpBlockedOver => 'Блокировка снята';

  @override
  String get authOtpBlockedOverText =>
      'Запросите новый код. Старый больше не действует.';

  @override
  String get authOtpNewCode => 'Получить новый код';

  @override
  String get authOtpResend => 'Отправить код повторно';

  @override
  String authOtpResendIn(String time) {
    return 'Повторная отправка через $time';
  }

  @override
  String get authOtpResent =>
      'Новый код отправлен. Предыдущий код больше не действует.';

  @override
  String get authOtpResendError =>
      'Не удалось отправить код повторно. Попробуйте чуть позже.';

  @override
  String get authChannelPickerLabel =>
      'Где вы хотите получать код подтверждения?';

  @override
  String get authChannelPickerHint =>
      'Позже это можно изменить в настройках профиля.';

  @override
  String get authChannelTelegramBot => 'Telegram-бот Tezkor Himoya';

  @override
  String get authChannelTelegramBotDesc =>
      'Код придёт от Telegram-бота Tezkor Himoya Verification Codes.';

  @override
  String get authChannelSms => 'SMS';

  @override
  String get authChannelSmsDesc =>
      'Код придёт SMS-сообщением на этот номер телефона.';

  @override
  String get authChannelGateway => 'Telegram Verification Codes';

  @override
  String get authChannelGatewayDesc =>
      'Код придёт через официальный сервис подтверждения Telegram.';

  @override
  String get authSentToTelegramBot =>
      'Код отправлен в Telegram-бот Tezkor Himoya. Откройте бот и введите полученный 6-значный код.';

  @override
  String authSentToSms(String phone) {
    return 'Код отправлен SMS на номер $phone.';
  }

  @override
  String authSentToGateway(String phone) {
    return 'Код отправлен на номер $phone через Telegram Verification Codes.';
  }

  @override
  String authChannelUnavailable(String method) {
    return 'Не удалось отправить код через «$method»: сервис временно недоступен. Выберите другой способ или повторите попытку чуть позже.';
  }

  @override
  String get authOtherMethod => 'Получить код другим способом';

  @override
  String authSendVia(String method) {
    return 'Отправить через «$method»';
  }

  @override
  String get authOpenTelegram => 'Получить код в Telegram';

  @override
  String get authRoleClient => 'Клиент';

  @override
  String get authRoleLawyer => 'Юрист';

  @override
  String get authRoleAdvocate => 'Адвокат';

  @override
  String get authFirstName => 'Имя';

  @override
  String get authLastName => 'Фамилия';

  @override
  String get authRegion => 'Регион';

  @override
  String get authRegionTashkent => 'город Ташкент';

  @override
  String get authRegionSamarkand => 'Самарканд';

  @override
  String get authRegionFergana => 'Фергана';

  @override
  String get authRegionBukhara => 'Бухара';

  @override
  String get authRegionNamangan => 'Наманган';

  @override
  String get authRegionAndijan => 'Андижан';

  @override
  String get authRegionKashkadarya => 'Кашкадарья';

  @override
  String get authRegionKhorezm => 'Хорезм';

  @override
  String get authRegionJizzakh => 'Джизак';

  @override
  String get authRegionNavoi => 'Навои';

  @override
  String get authRegionKarakalpakstan => 'Республика Каракалпакстан';

  @override
  String get authRegionSyrdarya => 'Сырдарья';

  @override
  String get authRegionSurkhandarya => 'Сурхандарья';

  @override
  String get authRegionTashkentRegion => 'Ташкентская область';

  @override
  String get authPasswordHint => 'Используйте не менее 8 символов.';

  @override
  String get authStartError =>
      'Не удалось начать регистрацию. Попробуйте снова.';

  @override
  String get authVerifyTitle => 'Подтвердите телефон';

  @override
  String get authPendingTitle => 'Заявка отправлена';

  @override
  String get authPendingHint =>
      'Вы сможете войти после одобрения администратором.';

  @override
  String get authPendingToLogin => 'Перейти ко входу';

  @override
  String get authResetTitle => 'Сброс пароля';

  @override
  String get authResetSubtitle =>
      'Введите номер телефона. Мы отправим код подтверждения.';

  @override
  String get authResetNewPassword => 'Новый пароль';

  @override
  String get authResetDone => 'Пароль обновлён';

  @override
  String get authResetDoneText => 'Теперь вы можете войти с новым паролем.';

  @override
  String get authResetBackToLogin => 'Вернуться ко входу';

  @override
  String get authResetError => 'Не удалось выполнить. Попробуйте снова.';

  @override
  String get authStaffText =>
      'Это аккаунт сотрудника. Рабочее место сотрудников доступно только на веб-сайте. Откройте его в браузере.';

  @override
  String get authStaffOpenWeb => 'Открыть сайт';

  @override
  String get authSignOut => 'Выйти';

  @override
  String get authLoginHeadline => 'Войдите в аккаунт';

  @override
  String get authWelcomeTitle => 'Юридическая помощь всегда рядом';

  @override
  String get authWelcomeSubtitle =>
      'Адвокаты и юристы, ИИ-помощник и нужные документы в одном приложении.';

  @override
  String get authOr => 'или';

  @override
  String get authConsentDocsLoading => 'Загружаем документы…';

  @override
  String get authConsentMissing => 'Чтобы продолжить, примите документы.';

  @override
  String authChannelSubtitle(String phone) {
    return 'Отправим 6-значный код для подтверждения номера $phone.';
  }

  @override
  String get authOtpTitle => 'Введите код';

  @override
  String authRegisterStep(int step, int total) {
    return 'Шаг $step из $total';
  }

  @override
  String get authRegisterSubtitle => 'Номер телефона подтвердим кодом.';

  @override
  String get authProEntryTitle => 'Вы адвокат или юрист?';

  @override
  String get authProEntrySubtitle => 'Предлагайте свои услуги клиентам';

  @override
  String get authProAccountAdvocate => 'Аккаунт адвоката';

  @override
  String get authProAccountLawyer => 'Аккаунт юриста';

  @override
  String get authProChange => 'Изменить';

  @override
  String get authProSheetTitle => 'Кем вы работаете?';

  @override
  String authProSheetRule(String advocate, String lawyer) {
    return 'Если у вас есть лицензия адвоката, выберите «$advocate», если нет — «$lawyer».';
  }

  @override
  String get authProSheetNote =>
      'После регистрации заполните профиль и документы. Когда Tezkor Himoya их проверит, ваш профиль увидят клиенты.';

  @override
  String get authProStayClient => 'Продолжить как клиент';

  @override
  String authConsentAddedForPro(String terms) {
    return 'В раздел «$terms» добавлены документы для адвокатов и юристов. Ознакомьтесь и отметьте снова.';
  }

  @override
  String get authGetCode => 'Получить код';

  @override
  String authGetCodeIn(String time) {
    return 'Получить код через $time';
  }

  @override
  String get authOpeningLogin => 'Открываем страницу входа…';

  @override
  String get authConsentTitle => 'Я принимаю условия';

  @override
  String authConsentText(String docs) {
    return 'Я ознакомился(-лась) с документами: $docs — и принимаю их.';
  }

  @override
  String get authConsentAnd => ' и ';

  @override
  String get authRegisterDoneTitle => 'Аккаунт создан';

  @override
  String get authSigningIn => 'Входим в приложение…';

  @override
  String authResetCodeSent(String phone) {
    return 'Если номер $phone зарегистрирован, код отправлен способом, выбранным в вашем аккаунте.';
  }

  @override
  String get authResetPasswordTitle => 'Придумайте новый пароль';

  @override
  String get authResetPasswordSubtitle =>
      'Не короче 8 символов — такой, чтобы легко запомнить.';

  @override
  String get authResetRepeat => 'Повторите пароль';

  @override
  String get authResetMismatch => 'Пароли не совпадают';

  @override
  String get authRegionInvalid => 'Выберите регион из списка ещё раз.';

  @override
  String get calendarTitle => 'Календарь';

  @override
  String get calendarAddTooltip => 'Новое событие';

  @override
  String get calendarPrevMonth => 'Предыдущий месяц';

  @override
  String get calendarNextMonth => 'Следующий месяц';

  @override
  String get calendarToday => 'Сегодня';

  @override
  String calendarDayToday(String date) {
    return 'Сегодня, $date';
  }

  @override
  String calendarDayTomorrow(String date) {
    return 'Завтра, $date';
  }

  @override
  String get calendarWeekdays => 'Пн,Вт,Ср,Чт,Пт,Сб,Вс';

  @override
  String calendarCellEvents(int count) {
    return 'Событий: $count';
  }

  @override
  String get calendarDayEmpty => 'На этот день нет событий и задач.';

  @override
  String get calendarAddEvent => 'Добавить событие';

  @override
  String get calendarUpcoming => 'Ближайшие';

  @override
  String get calendarEmptyTitle => 'Пока нет событий';

  @override
  String get calendarEmptyText => 'Здесь появятся заседания, встречи и сроки.';

  @override
  String get calendarTypeHearing => 'Заседание';

  @override
  String get calendarTypeInvestigative => 'Следственное действие';

  @override
  String get calendarTypeMeeting => 'Встреча';

  @override
  String get calendarTypeFilingDeadline => 'Срок подачи документов';

  @override
  String get calendarTypeAppealDeadline => 'Срок апелляции';

  @override
  String get calendarTypeDeadline => 'Срок';

  @override
  String get calendarTypeOther => 'Событие';

  @override
  String get calendarReminderNone => 'Без напоминания';

  @override
  String get calendarReminderAtStart => 'В момент начала';

  @override
  String calendarReminderMinutes(int n) {
    return 'За $n мин.';
  }

  @override
  String calendarReminderHours(int n) {
    return 'За $n ч.';
  }

  @override
  String calendarReminderDays(int n) {
    return 'За $n дн.';
  }

  @override
  String get calendarStatusCancelled => 'Отменено';

  @override
  String get calendarStatusDone => 'Проведено';

  @override
  String get calendarActionIcs => 'Добавить в календарь телефона';

  @override
  String get calendarActionCase => 'Открыть дело';

  @override
  String get calendarActionDelete => 'Удалить';

  @override
  String get calendarDeleteTitle => 'Удалить событие?';

  @override
  String calendarDeleteText(String title) {
    return '«$title» будет удалено из календаря.';
  }

  @override
  String get calendarDeleted => 'Событие удалено';

  @override
  String get calendarDeleteFailed => 'Событие не удалено';

  @override
  String get calendarIcsFailed => 'Не удалось скачать файл .ics';

  @override
  String get calendarFormTitle => 'Новое событие';

  @override
  String get calendarGroupTime => 'Время';

  @override
  String get calendarGroupMore => 'Дополнительно';

  @override
  String get calendarFieldType => 'Тип';

  @override
  String get calendarFieldTitle => 'Название';

  @override
  String get calendarFieldTitleHint => 'Например, заседание по трудовому спору';

  @override
  String get calendarFieldDate => 'Дата';

  @override
  String get calendarFieldStart => 'Начало';

  @override
  String get calendarFieldEnd => 'Окончание';

  @override
  String get calendarFieldEndNone => 'Не указано';

  @override
  String get calendarEndClear => 'Убрать время окончания';

  @override
  String get calendarFieldLocation => 'Место';

  @override
  String get calendarFieldLocationHint => 'Суд или адрес';

  @override
  String get calendarFieldReminder => 'Напоминание';

  @override
  String get calendarFieldCase => 'Дело';

  @override
  String get calendarCaseNone => 'Без привязки к делу';

  @override
  String get calendarCaseSheet => 'Выберите дело';

  @override
  String get calendarCasesFailed => 'Не удалось загрузить список дел';

  @override
  String get calendarCreated => 'Событие добавлено';

  @override
  String get calendarErrTitle => 'Введите название события';

  @override
  String get calendarErrEnd => 'Окончание должно быть позже начала';

  @override
  String get calendarCalcTitle => 'Калькулятор сроков';

  @override
  String get calendarCalcKind => 'Тип срока';

  @override
  String get calendarCalcAppeal => 'Апелляция';

  @override
  String get calendarCalcDocument => 'Подача документов';

  @override
  String get calendarCalcComplaint => 'Жалоба';

  @override
  String get calendarCalcGeneral => 'Общий';

  @override
  String get calendarCalcRuleMonth => '1 месяц';

  @override
  String calendarCalcRuleDays(int n) {
    return '$n дней';
  }

  @override
  String get calendarCalcBaseDate => 'Базовая дата';

  @override
  String get calendarCalcBaseDateNote => 'Дата решения или документа';

  @override
  String get calendarCalcPickDate => 'Выберите дату';

  @override
  String get calendarCalcEventTitle => 'Название записи в календаре';

  @override
  String get calendarCalcEventTitleHint =>
      'Например, апелляция по делу Иванова';

  @override
  String get calendarCalcAdd => 'Добавить в календарь';

  @override
  String get calendarCalcAddNote => 'Напоминание за 1 день';

  @override
  String get calendarCalcSubmit => 'Рассчитать';

  @override
  String get calendarCalcResult => 'Крайний срок';

  @override
  String get calendarCalcAdded =>
      'Добавлено в календарь, напоминание запланировано.';

  @override
  String get calendarCalcNotAdded => 'В календарь не добавлено.';

  @override
  String get calendarCalcError => 'Не удалось рассчитать. Проверьте дату.';

  @override
  String get calendarCalcErrBase => 'Выберите базовую дату';

  @override
  String get calendarCalcShow => 'Показать в календаре';

  @override
  String get calendarCaseSelected => 'Выбранное дело';

  @override
  String get calendarEditTitle => 'Изменить событие';

  @override
  String get calendarFormLead =>
      'Добавьте в календарь заседание, встречу или срок.';

  @override
  String get calendarEditLead =>
      'После сохранения событие обновится в календаре.';

  @override
  String get calendarSectionType => 'Тип события';

  @override
  String get calendarQuickTomorrow => 'Завтра';

  @override
  String get calendarQuickWeek => 'Через неделю';

  @override
  String get calendarReminderCaption => 'За сколько до события напомнить';

  @override
  String calendarReminderChipMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n минуты',
      many: '$n минут',
      few: '$n минуты',
      one: '$n минута',
    );
    return '$_temp0';
  }

  @override
  String calendarReminderChipHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n часа',
      many: '$n часов',
      few: '$n часа',
      one: '$n час',
    );
    return '$_temp0';
  }

  @override
  String calendarReminderChipDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0';
  }

  @override
  String get calendarActionEdit => 'Изменить';

  @override
  String get calendarUpdated => 'Событие сохранено';

  @override
  String get calendarUpcomingMore => 'Показать ещё';

  @override
  String get calendarCalcToolLead =>
      'Рассчитайте срок апелляции, жалобы или подачи документа';

  @override
  String get calendarCalcHeroLead =>
      'Посчитаем последний день срока от даты решения или документа.';

  @override
  String calendarCalcRuleCaption(String rule) {
    return 'Срок: $rule';
  }

  @override
  String get calendarAddChoose => 'Что добавить?';

  @override
  String get calendarAddEventShort => 'Событие';

  @override
  String get calendarAddEventLead => 'Заседание, встреча или срок';

  @override
  String get calendarAddTask => 'Задача';

  @override
  String get calendarAddTaskLead => 'Для себя. Появится и в «Моих задачах»';

  @override
  String get calendarDayTasks => 'Задачи';

  @override
  String get calendarTaskCreated => 'Задача добавлена';

  @override
  String get calendarTaskFailed => 'Не удалось изменить задачу';

  @override
  String get calendarAdd => 'Добавить';

  @override
  String get calendarTaskDone => 'Выполнено';

  @override
  String get calendarTaskReopen => 'Открыть снова';

  @override
  String get callBackgroundTitle => 'Эффекты фона';

  @override
  String get callBackgroundBlurSection => 'Размытие';

  @override
  String get callBackgroundImageSection => 'Фон';

  @override
  String get callBackgroundNone => 'Нет';

  @override
  String get callBackgroundBlurLight => 'Слабое';

  @override
  String get callBackgroundBlurStrong => 'Сильное';

  @override
  String get callBackgroundStudio => 'Студия';

  @override
  String get callBackgroundOffice => 'Офис';

  @override
  String get callBackgroundBrand => 'Синий';

  @override
  String get callBackgroundWarm => 'Тёплый';

  @override
  String get callBackgroundOff => 'Выключены';

  @override
  String get callBackgroundBlurLightName => 'Слабое размытие';

  @override
  String get callBackgroundBlurStrongName => 'Сильное размытие';

  @override
  String callBackgroundImageName(String name) {
    return 'Фон: $name';
  }

  @override
  String get callBackgroundCameraOff => 'Фон включится вместе с камерой.';

  @override
  String get callBackgroundBackCamera =>
      'Фон работает только с фронтальной камерой.';

  @override
  String get callBackgroundFailed =>
      'Не удалось применить фон. Попробуйте ещё раз.';

  @override
  String get callBackgroundPrivate =>
      'Фон меняется на вашем телефоне. Собеседник не видит вашу комнату.';

  @override
  String get callBackgroundHint => 'Выберите размытие или фон.';

  @override
  String get callQualityVideoPaused =>
      'Слабый интернет, видео временно выключено';

  @override
  String get callQualityVideoBack =>
      'Связь восстановилась, видео снова включено';

  @override
  String callQualitySharing(String name) {
    return '$name показывает экран';
  }

  @override
  String callQualityScreenOf(String name) {
    return 'Экран: $name';
  }

  @override
  String callQualityCameraOf(String name) {
    return 'Камера: $name';
  }

  @override
  String get callQualityZoomReset => 'Исходный размер';

  @override
  String get callQualityLayoutGrid => 'Сетка';

  @override
  String get callQualityLayoutSpeaker => 'Докладчик';

  @override
  String get callQualityPin => 'Показать крупно';

  @override
  String get callQualityUnpin => 'Открепить';

  @override
  String get callQualityPinned => 'Закреплено';

  @override
  String get callRecordingStart => 'Записать';

  @override
  String get callRecordingStop => 'Остановить запись';

  @override
  String get callRecordingWaiting => 'Ждём ответа';

  @override
  String get callRecordingStartTitle => 'Записать встречу?';

  @override
  String get callRecordingLeadSeller =>
      'Записывается только звук. Запись хранится на вашем телефоне и не загружается в Tezkor Himoya. Сначала спросим согласие клиента.';

  @override
  String get callRecordingWebNote =>
      'Если клиент зашёл с сайта, согласие у него не спрашивается. Он только видит, что идёт запись.';

  @override
  String get callRecordingLeadClient =>
      'Записывается только звук. Запись хранится на вашем телефоне и не загружается в Tezkor Himoya. Запись начнётся после разрешения адвоката.';

  @override
  String get callRecordingLeadNoClient =>
      'Записывается только звук. Запись хранится на вашем телефоне. Все участники будут уведомлены.';

  @override
  String get callRecordingVideoNote => 'Видео не записывается.';

  @override
  String get callRecordingAskConsent => 'Запросить согласие';

  @override
  String get callRecordingAskPermission => 'Запросить разрешение';

  @override
  String get callRecordingStartNow => 'Начать запись';

  @override
  String get callRecordingWaitingConsent => 'Ждём согласия клиента';

  @override
  String get callRecordingWaitingPermission => 'Ждём разрешения адвоката';

  @override
  String get callRecordingWaitingLead =>
      'Записывается только звук. Без ответа запись не начнётся.';

  @override
  String callRecordingConsentTitle(String name) {
    return '$name хочет записать разговор';
  }

  @override
  String get callRecordingConsentLead =>
      'Записывается только звук. Запись хранится на его телефоне и не загружается в Tezkor Himoya. Поделиться ею может только он. Вы согласны?';

  @override
  String get callRecordingConsentYes => 'Согласен(на)';

  @override
  String get callRecordingConsentNo => 'Не согласен(на)';

  @override
  String callRecordingAskTitle(String name) {
    return '$name просит разрешение на запись';
  }

  @override
  String get callRecordingAskLead =>
      'Только звук. Запись хранится на его телефоне и не загружается в Tezkor Himoya; все участники будут уведомлены.';

  @override
  String get callRecordingAllow => 'Разрешить';

  @override
  String get callRecordingDeny => 'Отклонить';

  @override
  String callRecordingSeconds(int s) {
    return '$s с';
  }

  @override
  String get callRecordingRecording => 'Запись';

  @override
  String callRecordingByOthers(String names) {
    return '$names: идёт запись встречи';
  }

  @override
  String callRecordingStartedBy(String name) {
    return '$name начал(а) запись';
  }

  @override
  String callRecordingStoppedBy(String name) {
    return '$name остановил(а) запись';
  }

  @override
  String callRecordingConsentGiven(String name) {
    return '$name согласен(на), запись началась';
  }

  @override
  String callRecordingConsentRefused(String name) {
    return '$name не согласен(на), запись не ведётся';
  }

  @override
  String callRecordingRefusedStopped(String name) {
    return '$name не согласен(на). Запись остановлена и удалена';
  }

  @override
  String callRecordingRefusedDeleted(String name) {
    return '$name не согласен(на), запись удалена';
  }

  @override
  String callRecordingRefusedDeleteFailed(String name) {
    return '$name не согласен(на). Удалите запись в разделе «Записи встреч»';
  }

  @override
  String callRecordingAllowedBy(String name) {
    return '$name разрешил(а), запись началась';
  }

  @override
  String callRecordingDeniedBy(String name) {
    return '$name отклонил(а) запись';
  }

  @override
  String get callRecordingNoAnswer => 'Нет ответа, запись не началась';

  @override
  String get callRecordingWebClient =>
      'Клиент на сайте. Он только видит, что идёт запись';

  @override
  String get callRecordingNeedApprover =>
      'Нужно разрешение адвоката. Сейчас его нет во встрече';

  @override
  String get callRecordingNotifyFailed =>
      'Не удалось уведомить участников, запись не началась';

  @override
  String get callRecordingFailed => 'Не удалось записать. Попробуйте ещё раз.';

  @override
  String get callRecordingNoAudio => 'Звук не поступает, запись остановлена';

  @override
  String get callRecordingTooShort => 'Слишком короткая запись, не сохранена';

  @override
  String get callRecordingDiskFull =>
      'Память заполнена. Запись остановлена и сохранена';

  @override
  String get callRecordingLimit =>
      'Запись достигла 4 часов. Она остановлена и сохранена';

  @override
  String get callRecordingStopTitle => 'Остановить запись?';

  @override
  String get callRecordingStopLead => 'Запись сохранится на вашем телефоне.';

  @override
  String get callRecordingStopConfirm => 'Остановить и сохранить';

  @override
  String get callRecordingKeep => 'Продолжить';

  @override
  String get callRecordingSaved => 'Запись сохранена';

  @override
  String get callRecordingSavedWhere => 'В разделе «Записи встреч»';

  @override
  String callRecordingSavedAfterCall(String duration) {
    return 'Запись встречи сохранена · $duration';
  }

  @override
  String get callRecordingShare => 'Поделиться';

  @override
  String get callRecordingOpen => 'Открыть';

  @override
  String get callRecordingNewcomer => 'Эта встреча записывается';

  @override
  String get callRecordingA11y => 'Идёт запись';

  @override
  String get callRingMissed => 'Пропущенный звонок';

  @override
  String callRingMissedFrom(String name) {
    return 'Пропущенный звонок: $name';
  }

  @override
  String get callRingSupport => 'Служба поддержки Tezkor Himoya';

  @override
  String callRingMeetingMissed(String name) {
    return 'Встреча продолжается. Приглашение от $name.';
  }

  @override
  String get callRingMeetingMissedNoName =>
      'Встреча продолжается. Вы ещё не присоединились.';

  @override
  String callRoomTimeLeft(String time) {
    return 'Осталось $time';
  }

  @override
  String callRoomPausedTime(String time) {
    return 'Пауза · $time';
  }

  @override
  String get callRoomTimeWarning => 'До конца встречи 2 минуты';

  @override
  String get callRoomTimeWarningHost =>
      'До конца встречи 2 минуты. Продлить можно в «Ещё».';

  @override
  String get callRoomTimeUp => 'Время встречи истекло';

  @override
  String get callRoomLiveLeft => 'осталось';

  @override
  String get callRoomLivePaused => 'пауза';

  @override
  String get callRoomPausedShort => 'Пауза';

  @override
  String get callRoomMore => 'Ещё';

  @override
  String callRoomPeopleCount(int n) {
    return 'Участники · $n';
  }

  @override
  String get callRoomPeopleTitle => 'Участники';

  @override
  String get callRoomInvite => 'Добавить участника';

  @override
  String callRoomPause(int n) {
    return 'Пауза · $n мин';
  }

  @override
  String get callRoomPauseHint =>
      'Время не идёт, микрофон и камера выключаются';

  @override
  String get callRoomResume => 'Продолжить';

  @override
  String get callRoomResumeHint => 'Таймер снова пойдёт';

  @override
  String callRoomFreeExtend(int n) {
    return '+$n мин к встрече';
  }

  @override
  String get callRoomFreeExtendHint => 'Только один раз';

  @override
  String get callRoomEndAll => 'Завершить для всех';

  @override
  String get callRoomEndAllHint => 'Встреча закроется для всех участников';

  @override
  String get callRoomLeave => 'Выйти самому';

  @override
  String get callRoomLeaveHint => 'Встреча продолжится для остальных';

  @override
  String get callRoomPausedToast => 'Встреча приостановлена, время не идёт.';

  @override
  String get callRoomExtendedToast => 'Встреча продлена.';

  @override
  String get callRoomFreeUsed => 'Дополнительные минуты уже использованы.';

  @override
  String get callRoomActionGone => 'Это действие вам недоступно.';

  @override
  String get callRoomPauseError => 'Не удалось приостановить встречу.';

  @override
  String get callRoomResumeError => 'Не удалось продолжить встречу.';

  @override
  String get callRoomExtendError => 'Не удалось продлить.';

  @override
  String get callRoomHost => 'Организатор';

  @override
  String get callRoomStatusLive => 'На связи';

  @override
  String get callRoomStatusInvited => 'Приглашён';

  @override
  String get callRoomStatusLeft => 'Вышел';

  @override
  String get callRoomStatusDeclined => 'Отклонил';

  @override
  String get callRoomStatusRemoved => 'Удалён';

  @override
  String get callRoomStatusSpeaking => 'Говорит';

  @override
  String callRoomYouSuffix(String name) {
    return '$name (вы)';
  }

  @override
  String get callRoomMute => 'Заглушить';

  @override
  String get callRoomUnmute => 'Включить звук';

  @override
  String get callRoomRemove => 'Удалить';

  @override
  String callRoomRemoveTitle(String name) {
    return 'Удалить $name из встречи?';
  }

  @override
  String get callRoomRemoveLead => 'Вернуться в эту встречу будет нельзя.';

  @override
  String get callRoomPeopleEmpty => 'Пока никто не присоединился';

  @override
  String get callRoomMicOn => 'Микрофон включён';

  @override
  String get callRoomActionFailed =>
      'Не удалось выполнить. Попробуйте ещё раз.';

  @override
  String get callRoomInviteTitle => 'Добавить участника';

  @override
  String get callRoomInviteSearch => 'Имя, телефон или Tezkor Himoya ID';

  @override
  String get callRoomInviteStart =>
      'Кого пригласить? Введите имя, телефон или Tezkor Himoya ID.';

  @override
  String get callRoomInviteEmpty => 'Никто не найден';

  @override
  String get callRoomInviteSend => 'Отправить приглашение';

  @override
  String callRoomInviteSendN(int n) {
    return 'Отправить приглашение · $n';
  }

  @override
  String get callRoomInviteSent => 'Приглашение отправлено';

  @override
  String get callRoomInviteFailed => 'Приглашение не отправлено';

  @override
  String callRoomInviteFailedN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n приглашения не отправлены',
      many: '$n приглашений не отправлено',
      few: '$n приглашения не отправлены',
      one: '$n приглашение не отправлено',
    );
    return '$_temp0';
  }

  @override
  String get callRoomRoleClient => 'Ваш клиент';

  @override
  String get callRoomRoleAdvokat => 'Адвокат';

  @override
  String get callRoomRoleYurist => 'Юрист';

  @override
  String get callRoomRoleOperator => 'Сотрудник Tezkor Himoya';

  @override
  String get callRoomChatTitle => 'Чат встречи';

  @override
  String get callRoomChatNote =>
      'Сообщения видны только во время этого звонка и не сохраняются.';

  @override
  String get callRoomChatEmpty =>
      'Сообщений пока нет. Пишите прямо во встрече.';

  @override
  String get callRoomChatHint => 'Напишите сообщение…';

  @override
  String get callRoomChatContacts =>
      'Контактные данные (телефон, почта, ссылки, Telegram) отправлять нельзя. Общение только внутри Tezkor Himoya.';

  @override
  String get callRoomChatFailed =>
      'Сообщение не отправлено. Попробуйте ещё раз.';

  @override
  String get callRoomRoomChat => 'Открыть чат комнаты';

  @override
  String get callRoomRoomChatHint => 'Файлы и история переписки сохраняются';

  @override
  String callRoomUnread(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n новых сообщения',
      many: '$n новых сообщений',
      few: '$n новых сообщения',
      one: '$n новое сообщение',
    );
    return '$_temp0';
  }

  @override
  String get callRoomExtendPaused => 'Встреча на паузе. Сначала продолжите её';

  @override
  String get callsTitle => 'Звонок';

  @override
  String get callsSomeone => 'Кто-то';

  @override
  String get callsIncomingAudio => 'Входящий звонок';

  @override
  String get callsIncomingVideo => 'Входящий видеозвонок';

  @override
  String get callsIncomingMeet => 'Приглашение на видеовстречу';

  @override
  String get callsIncomingMeetAudio => 'Приглашение на аудиовстречу';

  @override
  String get callsAccept => 'Принять';

  @override
  String get callsDecline => 'Отклонить';

  @override
  String get callsConnecting => 'Соединение…';

  @override
  String get callsRinging => 'Вызов…';

  @override
  String get callsWaitingOthers => 'Ожидаем остальных участников…';

  @override
  String get callsLive => 'На связи';

  @override
  String get callsReconnecting => 'Восстанавливаем связь…';

  @override
  String get callsEnded => 'Звонок завершён';

  @override
  String get callsError => 'Проблема соединения';

  @override
  String get callsMicMute => 'Выключить микрофон';

  @override
  String get callsMicUnmute => 'Включить микрофон';

  @override
  String get callsCamOn => 'Включить камеру';

  @override
  String get callsCamOff => 'Выключить камеру';

  @override
  String get callsCamUpgrade => 'Включить видео';

  @override
  String get callsSwitchCam => 'Сменить камеру';

  @override
  String get callsSpeakerOn => 'Включить громкую связь';

  @override
  String get callsSpeakerOff => 'Выключить громкую связь';

  @override
  String get callsEnd => 'Завершить';

  @override
  String get callsEndConfirm => 'Завершить звонок?';

  @override
  String get callsMicDenied =>
      'Доступ к микрофону не разрешён. Включите микрофон для Tezkor Himoya в настройках телефона.';

  @override
  String get callsCamDenied =>
      'Доступ к камере не разрешён. Включите камеру для Tezkor Himoya в настройках телефона.';

  @override
  String get callsMicOff => 'Микрофон выключен';

  @override
  String callsDeclinedBy(String name) {
    return '$name отклонил(а) звонок';
  }

  @override
  String callsEmptyEnding(int s) {
    return 'Собеседник вышел. Встреча завершится через $s с';
  }

  @override
  String get callsYou => 'Вы';

  @override
  String get callsModeAudio => 'Аудио';

  @override
  String get callsModeVideo => 'Видео';

  @override
  String get callsUpgradedToVideo => 'Звонок переключён в видеорежим.';

  @override
  String get callsCamOffState => 'Камера выключена';

  @override
  String callsNoAnswer(String name) {
    return '$name отклонил(а) звонок. Завершите звонок и попробуйте позже или напишите в чат.';
  }

  @override
  String get callsPaused =>
      'Встреча приостановлена, время не идёт. Микрофон и камера включатся снова, когда встреча продолжится.';

  @override
  String get callsResumed => 'Встреча продолжается.';

  @override
  String get callsMutedByHost => 'Организатор отключил ваш микрофон';

  @override
  String get callsLiveAudio => 'Аудиозвонок';

  @override
  String get callsLiveVideo => 'Видеозвонок';

  @override
  String get callsDropped =>
      'Связь прервалась. Звонок ещё идёт, можно подключиться снова.';

  @override
  String get callsBackToCall => 'Вернуться к звонку';

  @override
  String callsBackToCallTime(String time) {
    return 'Вернуться к звонку · $time';
  }

  @override
  String get callsKindAudio => 'Tezkor Himoya · аудиозвонок';

  @override
  String get callsKindVideo => 'Tezkor Himoya · видеозвонок';

  @override
  String get callsMessage => 'Сообщение';

  @override
  String get callsNoCamera => 'Без камеры';

  @override
  String get callsMute => 'Без звука';

  @override
  String get callsSpeaker => 'Динамик';

  @override
  String get callsAudioOut => 'Звук';

  @override
  String get callsChat => 'Чат';

  @override
  String get callsMinimize => 'Свернуть';

  @override
  String callsEndedTime(String time) {
    return 'Звонок завершён · $time';
  }

  @override
  String get callsNoReply => 'Нет ответа';

  @override
  String get callsRejected => 'Отклонено';

  @override
  String get callsLost => 'Связь прервалась';

  @override
  String get callsCantConnect => 'Не удалось подключиться';

  @override
  String get callsReconnect => 'Подключиться снова';

  @override
  String get callsReconnectingHint => 'Звонок не прервался, подождите';

  @override
  String get callsRouteTitle => 'Куда выводить звук?';

  @override
  String get callsRouteHeadset => 'Наушники';

  @override
  String get callsEndsCurrent => 'текущий завершится';

  @override
  String callsJoined(String name) {
    return '$name теперь в звонке';
  }

  @override
  String callsLeft(String name) {
    return '$name больше не в звонке';
  }

  @override
  String get callsDroppedHint => 'Звонок ещё идёт, можно подключиться снова.';

  @override
  String get callsUnlock => 'Разблокировать';

  @override
  String get callsReplyTitle => 'Ответить сообщением';

  @override
  String get callsReplyHint => 'Звонок будет отклонён, сообщение уйдёт в чат';

  @override
  String get callsReplyBusy => 'Не могу сейчас говорить.';

  @override
  String get callsReplyLater => 'Перезвоню позже.';

  @override
  String get callsReplyWrite => 'Напишите, пожалуйста, в чат.';

  @override
  String get callsReplyCustom => 'Другое сообщение…';

  @override
  String get chatTitle => 'Сообщения';

  @override
  String get chatRoomTitle => 'Приватный чат';

  @override
  String get chatSecured => 'Защищено Tezkor Himoya';

  @override
  String get chatConnecting => 'Подключение…';

  @override
  String get chatReconnecting => 'Переподключение…';

  @override
  String chatParticipants(int count) {
    return 'Участников: $count';
  }

  @override
  String get chatSearchHint => 'Поиск чата';

  @override
  String get chatFilterAll => 'Все';

  @override
  String get chatFilterUnread => 'Непрочитанные';

  @override
  String get chatListNoMatch =>
      'Ничего не найдено. Попробуйте другое имя или номер.';

  @override
  String get chatUnreadEmpty => 'Непрочитанных нет. Все разговоры прочитаны.';

  @override
  String get chatNoMessages => 'Сообщений пока нет';

  @override
  String get chatOpenToRead => 'Откройте чат, чтобы прочитать';

  @override
  String get chatHiddenMessage => 'Скрытое сообщение';

  @override
  String get chatYouPrefix => 'Вы:';

  @override
  String chatRoomFallback(int n) {
    return 'Чат #$n';
  }

  @override
  String chatUnreadCount(int n) {
    return 'Непрочитанных: $n';
  }

  @override
  String get chatToday => 'Сегодня';

  @override
  String get chatYesterday => 'Вчера';

  @override
  String get chatVoiceNote => 'Голосовое сообщение';

  @override
  String get chatCallStarted => 'Начался видеозвонок';

  @override
  String get chatFileGeneric => 'Файл';

  @override
  String get chatImageGeneric => 'Фото';

  @override
  String get chatPlaceholder => 'Напишите сообщение…';

  @override
  String get chatCaptionHint => 'Добавьте подпись (необязательно)…';

  @override
  String get chatSend => 'Отправить';

  @override
  String get chatSafetyNote =>
      'Обмен номерами, Telegram и внешними ссылками заблокирован. Держите всё в Tezkor Himoya.';

  @override
  String get chatAttach => 'Прикрепить файл';

  @override
  String get chatAttachMedia => 'Фото или видео';

  @override
  String get chatAttachDoc => 'Документ или файл';

  @override
  String get chatAttachSending => 'Отправляется…';

  @override
  String get chatAttachLoading => 'Загрузка…';

  @override
  String get chatAttachFailed =>
      'Не удалось отправить файл. Попробуйте ещё раз.';

  @override
  String chatAttachTooBig(int mb) {
    return 'Размер файла — не больше $mb МБ.';
  }

  @override
  String get chatAttachType =>
      'Такой файл отправить нельзя. Можно PDF, Word, Excel, текст, фото, аудио, видео MP4/MOV или ZIP.';

  @override
  String chatAttachQuota(String quota, String used) {
    return 'Место для файлов закончилось: занято $used из $quota.';
  }

  @override
  String get chatAttachBroken => 'Файл повреждён, его нельзя отправить.';

  @override
  String get chatAttachDownload => 'Скачать';

  @override
  String chatTrayTitle(int n) {
    return 'Готово файлов: $n';
  }

  @override
  String get chatTrayClear => 'Очистить';

  @override
  String get chatImageOpen => 'Открыть изображение';

  @override
  String get chatReply => 'Ответить';

  @override
  String chatReplyingTo(String name) {
    return 'Ответ: $name';
  }

  @override
  String get chatReplyCancel => 'Отменить ответ';

  @override
  String get chatCopy => 'Копировать';

  @override
  String get chatCopied => 'Текст скопирован';

  @override
  String get chatRetrySend => 'Отправить снова';

  @override
  String get chatDiscard => 'Убрать';

  @override
  String get chatSendFailed => 'Не отправлено';

  @override
  String get chatBlocked => 'Это сообщение заблокировано.';

  @override
  String get chatHiddenContent => 'Текст сообщения скрыт';

  @override
  String get chatHiddenQuote => 'Скрытое сообщение';

  @override
  String get chatUnknownSender => 'Участник';

  @override
  String get chatNoticeSystem => 'Системное сообщение';

  @override
  String get chatNoticeResult => 'Результат';

  @override
  String get chatFinished => 'Чат завершён. Новые сообщения отправлять нельзя';

  @override
  String get chatReadOnly =>
      'Чат закрыт. Историю можно читать, но новые сообщения, файлы и звонки недоступны';

  @override
  String get chatPrivateRoom => 'Этот чат вам недоступен';

  @override
  String get chatWsSessionExpired =>
      'Сессия истекла, сообщение не отправлено. Войдите снова.';

  @override
  String get chatWsForbidden =>
      'У вас нет прав отправлять сообщения в этот чат.';

  @override
  String get chatWsSendFailed => 'Сообщение не отправлено. Повторите попытку.';

  @override
  String get chatAudioCall => 'Аудиозвонок';

  @override
  String get chatVideoCall => 'Видеозвонок';

  @override
  String get chatCallFailed => 'Не удалось начать звонок. Попробуйте снова.';

  @override
  String get chatIncomingCall => 'Входящий звонок';

  @override
  String get chatCallJoin => 'Присоединиться';

  @override
  String get chatCallDismiss => 'Отклонить';

  @override
  String get chatCallLineStarted => 'Звонок начался';

  @override
  String get chatCallLineEnded => 'Звонок завершён';

  @override
  String get chatCallOver => 'Звонок уже завершён';

  @override
  String get chatCallMissed => 'Пропущенный звонок';

  @override
  String get chatCallBack => 'Перезвонить';

  @override
  String get chatCallAccept => 'Принять';

  @override
  String get chatCallNoAnswer => 'Без ответа';

  @override
  String chatCallMinutes(int n) {
    return '$n мин';
  }

  @override
  String chatCallSeconds(int n) {
    return '$n сек';
  }

  @override
  String get chatCancellationDiscussion => 'Обсуждение отмены';

  @override
  String get chatNotAvailable =>
      'Сообщения станут доступны после подтверждения вашего профиля.';

  @override
  String get chatRoleClient => 'Клиент';

  @override
  String get chatRoleSeller => 'Специалист';

  @override
  String get chatRoleAdvokat => 'Адвокат';

  @override
  String get chatRoleYurist => 'Юрист';

  @override
  String get chatRoleDuty => 'Дежурный адвокат';

  @override
  String get chatRoleOperator => 'Оператор';

  @override
  String get chatStatusClosed => 'Закрыт';

  @override
  String get chatKindUrgent => 'Срочный адвокат';

  @override
  String get chatKindOrder => 'Заказы';

  @override
  String get chatKindCase => 'Дела';

  @override
  String get chatKindOther => 'Другие';

  @override
  String get chatWorkId => 'Номер дела';

  @override
  String get chatServiceTrafficAccidentConsultation => 'Консультация по ДТП';

  @override
  String get chatServiceExpressVideoConsultation =>
      'Экспресс-видеоконсультация';

  @override
  String get chatServiceVideoConsultation => 'Видеоконсультация с адвокатом';

  @override
  String get chatServiceChatConsultation => 'Консультация в чате';

  @override
  String get chatServiceSecondOpinionSingle => 'Второе мнение — один адвокат';

  @override
  String get chatServiceSecondOpinionGroup =>
      'Второе мнение — группа адвокатов';

  @override
  String get chatServiceUrgentConsultation => 'Срочная консультация';

  @override
  String get chatUrgentStatusOpenPool => 'В очереди';

  @override
  String get chatUrgentStatusClaimed => 'Взято в работу';

  @override
  String get chatUrgentStatusScheduled => 'Запланировано';

  @override
  String get chatUrgentStatusInProgress => 'В работе';

  @override
  String get chatUrgentStatusMeetingActive => 'Идёт встреча';

  @override
  String get chatUrgentStatusCompleted => 'Завершено';

  @override
  String get chatUrgentStatusCancelled => 'Отменено';

  @override
  String get chatUrgentStatusExpired => 'Истекло';

  @override
  String get chatComplete => 'Завершить чат';

  @override
  String get chatCompleteConfirm =>
      'Завершить чат? После завершения отправка новых сообщений будет недоступна.';

  @override
  String get chatCompleteSummary => 'Итог';

  @override
  String get chatCompleteSummaryHint => 'Групповая чат-консультация завершена.';

  @override
  String get chatCompleteSubmit => 'Завершить';

  @override
  String get chatCompletedOk => 'Чат завершён';

  @override
  String get chatCompleteFailed => 'Не удалось завершить чат';

  @override
  String get chatRateWork => 'Оцените работу';

  @override
  String get chatRateLead =>
      'Оставить оценку можно в течение 15 минут после завершения.';

  @override
  String get chatListEmptyTitle => 'Пока нет переписок';

  @override
  String get chatListEmptyText =>
      'Начните, заказав услугу или выбрав специалиста.';

  @override
  String get chatEmptyTitle => 'Начните разговор';

  @override
  String get chatEmptyText =>
      'Это начало вашего приватного защищённого разговора.';

  @override
  String get chatFindSpecialist => 'Найти специалиста';

  @override
  String get chatScrollDown => 'К последним сообщениям';

  @override
  String get chatCallEndCurrentTitle => 'Текущий звонок завершится';

  @override
  String get chatCallEndCurrentText =>
      'Одновременно возможен только один звонок. Если начать новый, текущий разговор завершится.';

  @override
  String get chatCallEndCurrentConfirm => 'Завершить и позвонить';

  @override
  String get chatMessageTitle => 'Сообщение';

  @override
  String get chatCompleteSummaryHelp =>
      'Необязательно. Итог останется у клиента как результат.';

  @override
  String get chatCompleteBusy => 'Завершаем…';

  @override
  String get chatMenuPin => 'Закрепить';

  @override
  String get chatMenuUnpin => 'Открепить';

  @override
  String get chatMenuMute => 'Без звука';

  @override
  String get chatMenuUnmute => 'Включить звук';

  @override
  String get chatMenuRead => 'Отметить прочитанным';

  @override
  String get chatMenuArchive => 'В архив';

  @override
  String get chatMenuUnarchive => 'Вернуть из архива';

  @override
  String get chatMenuDelete => 'Удалить чат';

  @override
  String get chatMenuSelect => 'Выбрать';

  @override
  String get chatSwipeMute => 'Без звука';

  @override
  String get chatSwipeUnmute => 'Со звуком';

  @override
  String get chatSwipeDelete => 'Удалить';

  @override
  String get chatSwipeArchive => 'Архив';

  @override
  String get chatSwipeUnarchive => 'Вернуть';

  @override
  String get chatSwipeRead => 'Прочитано';

  @override
  String get chatSwipePin => 'Закрепить';

  @override
  String get chatSwipeUnpin => 'Открепить';

  @override
  String get chatMuteTitle => 'Без звука';

  @override
  String get chatMuteLead =>
      'Новые сообщения из этого чата не увеличат общий счётчик. Чат останется в списке.';

  @override
  String get chatMuteHour => 'На 1 час';

  @override
  String get chatMute8h => 'На 8 часов';

  @override
  String get chatMuteDay => 'На 1 день';

  @override
  String get chatMuteForever => 'Навсегда';

  @override
  String get chatMuted => 'Звук чата выключен';

  @override
  String get chatUnmuted => 'Звук чата включён';

  @override
  String get chatPinFull => 'Можно закрепить не больше 5 чатов';

  @override
  String get chatArchived => 'Чат перенесён в архив';

  @override
  String get chatUnarchived => 'Чат возвращён из архива';

  @override
  String get chatUndo => 'Отменить';

  @override
  String get chatArchiveTitle => 'Архив';

  @override
  String get chatArchiveEmpty =>
      'Архив пуст. Смахните чат влево или зажмите его, чтобы перенести в архив.';

  @override
  String chatArchiveCount(int count) {
    return '$count чат(ов)';
  }

  @override
  String chatSelectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get chatSelectDone => 'Готово';

  @override
  String get chatMarkedRead => 'Отмечено прочитанным';

  @override
  String get chatMenuDeleteForMe => 'Удалить у меня';

  @override
  String get chatDeleteMineTitle => 'Удалить сообщение?';

  @override
  String get chatDeleteMineLead =>
      'Сообщение скроется только на этом телефоне. Собеседник продолжит его видеть.';

  @override
  String get chatMessageDeleted => 'Сообщение удалено';

  @override
  String get chatVoiceSlideCancel => 'Влево — отмена';

  @override
  String get chatVoiceHoldHint =>
      'Удерживайте кнопку, чтобы записать голосовое';

  @override
  String get chatMenuForward => 'Переслать в другой чат';

  @override
  String get chatMenuPinMessage => 'Закрепить сообщение';

  @override
  String get chatMenuUnpinMessage => 'Открепить';

  @override
  String get chatPinnedMessage => 'Закреплённое сообщение';

  @override
  String get chatForwardTitle => 'В какой чат переслать?';

  @override
  String get chatForwarded => 'Сообщение отправлено';

  @override
  String get chatForwardOpen => 'Открыть';

  @override
  String get chatForwardNone => 'Пересылать можно только текстовые сообщения';

  @override
  String get chatForwardNoRooms => 'Нет другого открытого чата для отправки';

  @override
  String chatSelectedMessages(int count) {
    return 'Выбрано: $count';
  }

  @override
  String chatDeleteMineTitleMany(int count) {
    return 'Удалить сообщения ($count)?';
  }

  @override
  String get chatEdited => 'изменено';

  @override
  String get chatMessageDeletedPlaceholder => 'Сообщение удалено';

  @override
  String get chatMenuEdit => 'Изменить';

  @override
  String get chatMenuDelete2 => 'Удалить';

  @override
  String get chatDeleteForEveryone => 'Удалить у всех';

  @override
  String get chatDeleteForMe => 'Удалить только у меня';

  @override
  String get chatDeleteChooseLead =>
      '«У всех» — собеседник тоже не увидит. «Только у меня» — скроется на ваших устройствах.';

  @override
  String get chatEditing => 'Редактирование';

  @override
  String get chatEditSaved => 'Сообщение изменено';

  @override
  String get chatEditFailed => 'Не удалось изменить';

  @override
  String get chatDeleteFailed => 'Не удалось удалить';

  @override
  String get chatTyping => 'печатает…';

  @override
  String chatTypingNamed(String name) {
    return '$name печатает…';
  }

  @override
  String get chatPresenceOnline => 'в сети';

  @override
  String chatPresenceSeenAt(String time) {
    return 'был(а) в $time';
  }

  @override
  String chatPresenceSeenYesterday(String time) {
    return 'был(а) вчера в $time';
  }

  @override
  String get chatPresenceRecently => 'был(а) недавно';

  @override
  String get chatPresenceThisWeek => 'был(а) на этой неделе';

  @override
  String get chatPresenceLongAgo => 'был(а) давно';

  @override
  String get chatAiSuggest => 'Варианты ответа TH AI';

  @override
  String get chatAiSuggestLoading => 'TH AI готовит варианты ответа…';

  @override
  String get chatAiSuggestHint =>
      'Выберите вариант — он появится в поле ввода, отредактируйте и отправьте.';

  @override
  String get chatAiSuggestClose => 'Закрыть';

  @override
  String get chatAttachRecents => 'Недавние';

  @override
  String get chatAttachGallery => 'Галерея';

  @override
  String get chatAttachFile => 'Файл';

  @override
  String get chatAttachScanShort => 'Сканер';

  @override
  String get chatAttachAskDoc => 'Запросить документ';

  @override
  String chatAttachSendN(int n) {
    return 'Отправить · $n';
  }

  @override
  String get chatAttachNoAccessTitle => 'Нет доступа к фото';

  @override
  String get chatAttachNoAccessText =>
      'Чтобы отправить фото, разрешите доступ к галерее в Настройках.';

  @override
  String get chatAttachOpenGallery => 'Открыть галерею';

  @override
  String get chatAttachMorePhotos => 'Выбрать ещё фото';

  @override
  String get chatAttachEmpty => 'В галерее нет фото';

  @override
  String chatAttachLimit(int n) {
    return 'За раз не больше $n';
  }

  @override
  String get chatAttachSelected => 'Выбрано';

  @override
  String get chatProfileOpen => 'О собеседнике';

  @override
  String get chatProfileCall => 'Звонок';

  @override
  String get chatProfileVideo => 'Видео';

  @override
  String get chatProfileMore => 'Ещё';

  @override
  String get chatProfileRole => 'Кто';

  @override
  String get chatProfileOrder => 'Заказ';

  @override
  String get chatProfileRequest => 'Запрос';

  @override
  String get chatProfileSecurity => 'Безопасность';

  @override
  String get chatProfileSecuredNote =>
      'Номера телефонов и ссылки в чате не отправляются';

  @override
  String get chatProfileFinished => 'Чат завершён';

  @override
  String get chatProfileLawyerPage => 'Открыть профиль';

  @override
  String get chatProfileClientCard => 'Карточка клиента';

  @override
  String get chatProfileMembers => 'Участники';

  @override
  String get chatProfileYouTag => 'вы';

  @override
  String get chatSharedMedia => 'Медиа';

  @override
  String get chatSharedFiles => 'Файлы';

  @override
  String get chatSharedVoice => 'Голосовые';

  @override
  String get chatSharedEmpty => 'В этом чате пока нет фото, файлов и голосовых';

  @override
  String get chatSearchInChat => 'Поиск в чате';

  @override
  String chatSearchCount(int index, int count) {
    return '$index из $count';
  }

  @override
  String get chatSearchNone => 'Ничего не найдено';

  @override
  String get chatSearchOlder => 'Раньше';

  @override
  String get chatSearchNewer => 'Позже';

  @override
  String get chatProfileCase => 'ДЕЛО';

  @override
  String get chatToolsCamera => 'Камера';

  @override
  String get chatToolsScan => 'Сканировать документ';

  @override
  String get chatToolsScanFile => 'Скан документа';

  @override
  String get chatToolsCameraDeniedTitle => 'Нет доступа к камере';

  @override
  String get chatToolsCameraDeniedText =>
      'Чтобы сделать фото, разрешите приложению Tezkor Himoya доступ к камере в настройках телефона.';

  @override
  String get chatToolsNoCamera => 'На этом телефоне нет камеры';

  @override
  String get chatToolsMenu => 'Действия с чатом';

  @override
  String get chatToolsAutoDelete => 'Автоудаление';

  @override
  String get chatToolsTtlOff => 'Выключено';

  @override
  String get chatToolsTtl24h => '24 часа';

  @override
  String get chatToolsTtl7d => '7 дней';

  @override
  String get chatToolsTtl30d => '30 дней';

  @override
  String get chatToolsTtlOffDone => 'Автоудаление выключено';

  @override
  String get chatToolsTtl24hDone => 'Сообщения будут удаляться через 24 часа';

  @override
  String get chatToolsTtl7dDone => 'Сообщения будут удаляться через 7 дней';

  @override
  String get chatToolsTtl30dDone => 'Сообщения будут удаляться через 30 дней';

  @override
  String get chatToolsSettingsFailed => 'Не удалось сохранить настройку';

  @override
  String get chatToolsDelete => 'Удалить чат';

  @override
  String get chatToolsDeleteTitle => 'Удалить чат?';

  @override
  String get chatToolsDeleteText =>
      'Чат исчезнет из вашего списка. Сообщения 30 дней хранятся в архиве.';

  @override
  String get chatToolsDeleted => 'Чат удалён';

  @override
  String get chatToolsDeleteFailed => 'Не удалось удалить чат';

  @override
  String chatToolsNewMessages(int count) {
    return 'Новых: $count';
  }

  @override
  String get chatToolsQuoteOpen => 'Перейти к исходному сообщению';

  @override
  String get chatToolsQuoteMissing =>
      'Исходное сообщение не найдено. Возможно, его удалили';

  @override
  String get commonAppName => 'Tezkor Himoya';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonConfirm => 'Подтвердить';

  @override
  String get commonSave => 'Сохранить';

  @override
  String get commonClose => 'Закрыть';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonNext => 'Далее';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonContinue => 'Продолжить';

  @override
  String get commonSend => 'Отправить';

  @override
  String get commonDelete => 'Удалить';

  @override
  String get commonEdit => 'Изменить';

  @override
  String get commonAdd => 'Добавить';

  @override
  String get commonSearch => 'Поиск';

  @override
  String get commonFilter => 'Фильтр';

  @override
  String get commonApply => 'Применить';

  @override
  String get commonReset => 'Сбросить';

  @override
  String get commonAll => 'Все';

  @override
  String get commonYes => 'Да';

  @override
  String get commonNo => 'Нет';

  @override
  String get commonOk => 'Хорошо';

  @override
  String get commonLoading => 'Загрузка…';

  @override
  String get commonLoadMore => 'Загрузить ещё';

  @override
  String get commonEmpty => 'Ничего не найдено';

  @override
  String get commonNone => 'Нет';

  @override
  String get commonUntitled => 'Без названия';

  @override
  String get commonRequired => 'Заполните это поле';

  @override
  String get commonComingSoon => 'Эта возможность скоро заработает.';

  @override
  String get commonCopy => 'Копировать';

  @override
  String get commonCopied => 'Скопировано';

  @override
  String get commonDetails => 'Подробнее';

  @override
  String get commonOpen => 'Открыть';

  @override
  String get commonDownload => 'Скачать';

  @override
  String get commonAttachFile => 'Прикрепить файл';

  @override
  String get commonFile => 'Файл';

  @override
  String get commonPhone => 'Номер телефона';

  @override
  String get commonPassword => 'Пароль';

  @override
  String get commonPhoneInvalid => 'Введите номер полностью (9 цифр)';

  @override
  String get commonPasswordTooShort =>
      'Пароль должен содержать не менее 8 символов';

  @override
  String get commonOffline =>
      'Телефон не подключён к интернету. Включите Wi‑Fi или мобильный интернет и попробуйте снова.';

  @override
  String get commonOfflineTitle => 'Нет подключения к интернету';

  @override
  String get commonServerError => 'Произошла ошибка. Попробуйте ещё раз.';

  @override
  String get commonServiceUnavailable =>
      'Сервис временно недоступен. Повторите попытку чуть позже.';

  @override
  String get commonRateLimited =>
      'Слишком много попыток. Повторите чуть позже.';

  @override
  String get commonForbidden => 'Нет прав для этого действия.';

  @override
  String get commonNotFound => 'Данные не найдены.';

  @override
  String get commonConflict => 'Статус изменился, данные обновлены.';

  @override
  String get commonLoginRequired => 'Войдите в систему, чтобы продолжить.';

  @override
  String get commonFileTooBig => 'Файл больше допустимого размера.';

  @override
  String get commonUnsupportedFile =>
      'Тип файла не поддерживается или файл повреждён.';

  @override
  String get commonContactBlocked =>
      'Нельзя указывать контакты вне платформы. Продолжайте общение внутри системы.';

  @override
  String commonRequestId(String id) {
    return 'ID запроса: $id';
  }

  @override
  String get commonAccessChanged =>
      'Ваши права изменились. Недоступные действия скрыты.';

  @override
  String get commonPageClosed => 'Этот раздел закрыт для вашего аккаунта.';

  @override
  String get commonSessionExpired =>
      'Сессия завершена из-за долгого бездействия. Войдите снова.';

  @override
  String get commonOtpChannelUnavailable =>
      'Не удалось отправить код подтверждения: выбранный способ временно недоступен. Повторите попытку чуть позже.';

  @override
  String get commonFeatureUnavailable =>
      'Эта возможность пока не включена для вашего аккаунта.';

  @override
  String commonWaitSeconds(int seconds) {
    return 'Повторите через $seconds сек.';
  }

  @override
  String get commonOpenFailed => 'Не удалось открыть файл.';

  @override
  String get commonLinkFailed => 'Не удалось открыть ссылку.';

  @override
  String get commonDiscardTitle => 'Не сохранять изменения?';

  @override
  String get commonDiscardText => 'Введённые данные не будут сохранены.';

  @override
  String get commonDiscardConfirm => 'Закрыть без сохранения';

  @override
  String get commonDiscardCancel => 'Продолжить';

  @override
  String get commonVerified => 'Проверен';

  @override
  String get commonStatusActive => 'Активно';

  @override
  String get commonStatusCompleted => 'Завершено';

  @override
  String get commonStatusCancelled => 'Отменено';

  @override
  String get commonStatusPending => 'Ожидание';

  @override
  String get commonErrCategoryNotFound =>
      'Эта категория больше недоступна. Выберите другую.';

  @override
  String get commonErrSubcategoryNotFound =>
      'Эта подкатегория больше недоступна. Выберите другую.';

  @override
  String get commonErrSubcategoryMismatch =>
      'Эта подкатегория относится к другой категории. Выберите подкатегорию заново.';

  @override
  String get commonErrExperienceDatesInvalid =>
      'Дата окончания не может быть раньше даты начала.';

  @override
  String get commonErrExperienceFutureDate => 'Дата не может быть в будущем.';

  @override
  String get commonErrEvidenceTooLarge =>
      'Файл больше 20 МБ. Выберите файл поменьше.';

  @override
  String get commonErrEvidenceType =>
      'Такой тип файла не принимается. Загрузите PDF, JPEG, PNG, WebP, DOC или DOCX.';

  @override
  String get commonUseWebTitle => 'Используйте веб-сайт';

  @override
  String get commonLanguageUz => 'O\'zbekcha';

  @override
  String get commonLanguageRu => 'Русский';

  @override
  String get commonLanguageEn => 'English';

  @override
  String get commonLanguage => 'Язык приложения';

  @override
  String get commonMenu => 'Меню';

  @override
  String get commonSupport => 'Поддержка';

  @override
  String commonUserId(String id) {
    return 'ID $id';
  }

  @override
  String get commonMenuDocuments => 'Составить документ';

  @override
  String get commonMenuServicesGroup => 'Услуги';

  @override
  String get commonMenuAccountGroup => 'Аккаунт';

  @override
  String get commonMenuHelpGroup => 'Помощь и документы';

  @override
  String commonAppVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get commonErrPeopleSearchClosed =>
      'Поиск людей закрыт для вашего аккаунта.';

  @override
  String get commonErrCallNeedsActiveOrder =>
      'Звонки и встречи доступны только в чате активного заказа. В них участвует только клиент этого заказа.';

  @override
  String get commonErrInviteOrderClientOnly =>
      'Пригласить можно только клиента этого заказа.';

  @override
  String get commonErrRegionInvalid => 'Выберите область из списка ещё раз.';

  @override
  String get commonImageEditDone => 'Готово';

  @override
  String get commonImageEditUndo => 'Отменить';

  @override
  String get commonImageEditRedo => 'Повторить';

  @override
  String get commonImageEditCrop => 'Обрезать';

  @override
  String get commonImageEditRotate => 'Повернуть';

  @override
  String get commonImageEditDraw => 'Рисовать';

  @override
  String get commonImageEditRedact => 'Скрыть';

  @override
  String get commonImageEditFailed => 'Не удалось изменить фото';

  @override
  String get commonImageEditAction => 'Изменить';

  @override
  String get commonProAiApproval =>
      'Эта возможность для подтверждённых адвокатов и юристов.';

  @override
  String get commonProAiReadOnly =>
      'Чат завершён. Новые варианты не готовятся.';

  @override
  String get commonProAiMessage =>
      'Для этого сообщения нельзя подготовить варианты.';

  @override
  String get commonProAiOrder => 'Заказ не найден.';

  @override
  String get commonProAiInvalid =>
      'Не удалось выполнить запрос. Обновите приложение.';

  @override
  String get commonProAiFailed =>
      'TH AI сейчас не ответил. Попробуйте ещё раз.';

  @override
  String get commonProcessing => 'Отправляем…';

  @override
  String get commonDoneTitle => 'Готово!';

  @override
  String get commonDoneNice => 'Отлично!';

  @override
  String get coreKitReadMore => 'Подробнее';

  @override
  String get coreKitReadLess => 'Свернуть';

  @override
  String coreKitNowAt(String time) {
    return 'сейчас $time';
  }

  @override
  String get coreKitStepDone => 'выполнено';

  @override
  String get coreKitStepCurrent => 'текущий шаг';

  @override
  String get coreKitHour => 'Час';

  @override
  String get coreKitMinute => 'Минута';

  @override
  String get coreKitDay => 'День';

  @override
  String get coreKitMonth => 'Месяц';

  @override
  String get coreKitYear => 'Год';

  @override
  String get coreKitMonths =>
      'Январь,Февраль,Март,Апрель,Май,Июнь,Июль,Август,Сентябрь,Октябрь,Ноябрь,Декабрь';

  @override
  String get docFilesPdf => 'PDF';

  @override
  String get docFilesWord => 'Документ Word';

  @override
  String get docFilesUntitled => 'Документ';

  @override
  String get docFilesShare => 'Поделиться';

  @override
  String get docFilesShareFailed => 'Не удалось открыть окно «Поделиться».';

  @override
  String get docFiltersCategory => 'Направление';

  @override
  String docFiltersValue(String name, String value) {
    return '$name: $value';
  }

  @override
  String get docRequestsAsk => 'Запросить документ';

  @override
  String get docRequestsAskTitle => 'Запросить документ у клиента';

  @override
  String docRequestsAskLead(String name) {
    return '$name получит уведомление в приложении и отправит документ сканом или файлом.';
  }

  @override
  String get docRequestsClient => 'Клиент';

  @override
  String get docRequestsWhich => 'Какой документ нужен?';

  @override
  String get docRequestsPresetPassport => 'Копия паспорта';

  @override
  String get docRequestsPresetLease => 'Договор аренды';

  @override
  String get docRequestsPresetEmployment => 'Трудовой договор';

  @override
  String get docRequestsPresetCourt => 'Решение суда';

  @override
  String get docRequestsPresetOther => 'Другой документ';

  @override
  String get docRequestsTitleLabel => 'Название';

  @override
  String get docRequestsTitleHint => 'Например: свидетельство о браке';

  @override
  String get docRequestsTitleRequired => 'Укажите название документа';

  @override
  String get docRequestsNoteLabel => 'Комментарий';

  @override
  String get docRequestsNoteHelper =>
      'Необязательно. Клиент увидит его вместе с запросом.';

  @override
  String get docRequestsNoteHint =>
      'Например: чтобы были чётко видны обе стороны';

  @override
  String get docRequestsAlreadyAsked =>
      'Этот документ уже запрошен, клиент ещё не отправил';

  @override
  String get docRequestsAskAgain => 'Запросить снова';

  @override
  String get docRequestsSend => 'Отправить запрос';

  @override
  String get docRequestsSent => 'Запрос отправлен';

  @override
  String get docRequestsSentLead =>
      'Когда клиент отправит документ, здесь появится «Отправлен».';

  @override
  String get docRequestsSectionTitle => 'Документы клиента';

  @override
  String get docRequestsSectionEmpty =>
      'Запрашивайте у клиента паспорт, договор и другие документы здесь.';

  @override
  String get docRequestsSectionNone => 'Пока не запрашивали';

  @override
  String docRequestsSummaryWaiting(int count) {
    return 'Ожидают: $count';
  }

  @override
  String docRequestsSummarySent(int count) {
    return 'Отправлено: $count';
  }

  @override
  String get docRequestsAll => 'Все';

  @override
  String get docRequestsSellerMenu => 'Документы от клиентов';

  @override
  String get docRequestsFilterPending => 'Ожидают';

  @override
  String get docRequestsFilterSent => 'Отправлены';

  @override
  String get docRequestsFilterAll => 'Все';

  @override
  String get docRequestsNew => 'Новый запрос';

  @override
  String get docRequestsPickClient => 'Выберите клиента';

  @override
  String get docRequestsNoClients =>
      'Клиентов пока нет. Запросите документ со страницы заказа';

  @override
  String get docRequestsClientUnavailable =>
      'Этому клиенту нельзя отправить запрос';

  @override
  String get docRequestsSellerEmpty =>
      'Здесь появятся документы, запрошенные у клиентов';

  @override
  String get docRequestsSellerEmptyTab => 'В этом разделе пока нет документов';

  @override
  String get docRequestsWaitingClient => 'Ждём, когда клиент отправит';

  @override
  String get docRequestsStepRequested => 'Запрошен';

  @override
  String get docRequestsStepSent => 'Отправлен';

  @override
  String get docRequestsStepWaiting => 'Ожидается';

  @override
  String docRequestsAskedAt(String date) {
    return 'Запрошен: $date';
  }

  @override
  String docRequestsStatusA11y(String status) {
    return 'Статус: $status';
  }

  @override
  String docRequestsFrom(String name) {
    return 'Запросил(а) $name';
  }

  @override
  String get docRequestsFromYourLawyer => 'Запросил ваш адвокат';

  @override
  String get docRequestsNote => 'Комментарий';

  @override
  String get docRequestsClosed => 'Закрыт';

  @override
  String get docRequestsMenu => 'Запрошенные документы';

  @override
  String get docRequestsToSend => 'Нужно отправить';

  @override
  String get docRequestsSentSection => 'Отправленные';

  @override
  String get docRequestsClosedSection => 'Закрытые';

  @override
  String get docRequestsEmptyTitle => 'Запрошенных документов нет';

  @override
  String get docRequestsEmptyText =>
      'Если адвокат или юрист запросит документ, он появится здесь.';

  @override
  String get docRequestsUnavailable =>
      'Эта функция пока недоступна. Попробуйте позже.';

  @override
  String get docRequestsUpload => 'Загрузить документ';

  @override
  String get docRequestsHow => 'Как отправить?';

  @override
  String get docRequestsSourceScan => 'Сканировать';

  @override
  String get docRequestsSourceScanHint =>
      'Края выравниваются сами, получится PDF';

  @override
  String get docRequestsSourceGallery => 'Фото из галереи';

  @override
  String get docRequestsSourceGalleryHint => 'Готовое фото документа';

  @override
  String get docRequestsSourceFiles => 'Выбрать файл';

  @override
  String docRequestsSourceFilesHint(int mb) {
    return 'PDF, Word или фото, до $mb МБ';
  }

  @override
  String get docRequestsPreview => 'Просмотреть';

  @override
  String get docRequestsPickAnother => 'Выбрать другой';

  @override
  String get docRequestsSendFile => 'Отправить';

  @override
  String get docRequestsSendCheck =>
      'Проверьте файл перед отправкой. Отправленный файл нельзя отозвать.';

  @override
  String docRequestsUploading(int percent) {
    return 'Загружено $percent%';
  }

  @override
  String get docRequestsUploaded => 'Документ отправлен';

  @override
  String get docRequestsUploadedLead =>
      'Запросивший специалист увидит его в приложении.';

  @override
  String get docRequestsView => 'Открыть';

  @override
  String get docRequestsPhoto => 'Фото';

  @override
  String get docRequestsAttentionOne => 'У вас запросили документ';

  @override
  String docRequestsAttentionMany(int count) {
    return 'У вас запросили документы: $count';
  }

  @override
  String docRequestsAttentionOneFrom(String name) {
    return '$name запросил(а) у вас документ';
  }

  @override
  String docRequestsAttentionManyFrom(String name, int count) {
    return '$name запросил(а) у вас документы: $count';
  }

  @override
  String get docRequestsOpenList => 'Посмотреть все';

  @override
  String get docRequestsScanPending => 'Файл проходит проверку безопасности';

  @override
  String get docRequestsFileBlocked => 'Файл не прошёл проверку безопасности';

  @override
  String get docRequestsOpenFailed => 'Не удалось открыть файл';

  @override
  String get docRequestsErrSellerOnly =>
      'Запрашивать документы могут только подтверждённые адвокаты и юристы';

  @override
  String docRequestsErrTooMany(int sec) {
    return 'Слишком много попыток. Повторите через $sec с';
  }

  @override
  String get docRequestsErrGone => 'Запрос не найден. Возможно, его отменили';

  @override
  String get docRequestsErrAlreadySent =>
      'Документ по этому запросу уже отправлен';

  @override
  String get docRequestsErrQuota =>
      'У адвоката закончилось место для документов. Отправьте позже';

  @override
  String docRequestsErrTooBig(int mb) {
    return 'Файл должен быть не больше $mb МБ';
  }

  @override
  String get docRequestsErrType =>
      'Такой файл отправить нельзя. Выберите PDF, Word или фото';

  @override
  String get docRequestsErrBroken =>
      'Не удалось прочитать файл. Выберите другой';

  @override
  String get docRequestsErrEmpty => 'Файл пустой. Выберите другой';

  @override
  String get docRequestsErrNoScanner =>
      'На этом телефоне нет сканера. Выберите файл или фото';

  @override
  String get docRequestsErrScanner => 'Не удалось открыть сканер';

  @override
  String get docRequestsErrPicker => 'Не удалось выбрать файл';

  @override
  String get docViewerModePages => 'Лист';

  @override
  String docViewerModePagesAt(int page, int total) {
    return 'Лист · $page/$total';
  }

  @override
  String get docViewerModeReading => 'Чтение';

  @override
  String get docViewerModeLabel => 'Вид документа';

  @override
  String docViewerPageCounter(int page, int total) {
    return '$page / $total';
  }

  @override
  String docViewerPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String docViewerPageOf(int page, int total) {
    return 'Страница $page из $total';
  }

  @override
  String get docViewerEmpty => 'В документе нет текста';

  @override
  String get docViewerPageError => 'Не удалось показать страницу';

  @override
  String get docViewerFileErrorTitle => 'Не удалось открыть файл';

  @override
  String get docViewerFileUnsupported =>
      'Файл такого типа нельзя показать в приложении.';

  @override
  String get docViewerFileEncrypted => 'Файл защищён паролем.';

  @override
  String get docViewerFileDamaged =>
      'Файл повреждён или загружен не полностью.';

  @override
  String get docViewerFileTooLarge =>
      'Документ слишком большой для просмотра в приложении.';

  @override
  String get docViewerFileShareHint =>
      'Чтобы открыть его в другом приложении, нажмите «Поделиться».';

  @override
  String get documentsTitle => 'Юридические документы';

  @override
  String get documentsMyDocuments => 'Мои юридические документы';

  @override
  String get documentsSearchHint => 'Поиск: заявление, договор…';

  @override
  String get documentsAllLanguages => 'Все языки';

  @override
  String documentsTemplatesCount(int n) {
    return 'Шаблонов: $n';
  }

  @override
  String get documentsCatCivil => 'Гражданские';

  @override
  String get documentsCatEconomic => 'Экономические';

  @override
  String get documentsCatAdministrative => 'Административные';

  @override
  String get documentsCatCriminal => 'Уголовные';

  @override
  String get documentsLangUzCyrl => 'Узбекский (кириллица)';

  @override
  String get documentsLangUzLatn => 'Узбекский (латиница)';

  @override
  String get documentsLangRu => 'Русский';

  @override
  String get documentsLangEn => 'Английский';

  @override
  String documentsNoMatch(String q) {
    return 'По запросу «$q» ничего не найдено';
  }

  @override
  String get documentsNoMatchText =>
      'Попробуйте другое слово или смените направление.';

  @override
  String get documentsEmptyCategory => 'В этом направлении пока нет шаблонов';

  @override
  String get documentsEmptyCategoryText =>
      'Выберите другое направление или ищите по всему каталогу.';

  @override
  String get documentsClearSearch => 'Очистить поиск';

  @override
  String get documentsLoadMoreFailed => 'Не удалось загрузить. Повторить';

  @override
  String get documentsTemplateMissing => 'Шаблон не найден';

  @override
  String get documentsTemplateMissingText =>
      'Этот документ удалён или сейчас недоступен. Выберите другой в каталоге.';

  @override
  String get documentsPreviewError => 'Не удалось показать образец';

  @override
  String get documentsTabManual => 'Заполнил сам';

  @override
  String get documentsTabAi => 'С помощью ИИ';

  @override
  String get documentsTabLawyer => 'С адвокатом';

  @override
  String get documentsEmpty => 'Пока нет документов';

  @override
  String get documentsEmptyText =>
      'Здесь появятся ваши запросы и готовые документы.';

  @override
  String get documentsBrowse => 'Смотреть шаблоны';

  @override
  String get documentsChatOpen => 'Чат с адвокатом';

  @override
  String get documentsChatNotYet =>
      'Как только адвокат возьмёт работу, вы сможете переписываться здесь.';

  @override
  String get documentsChatLoadError =>
      'Не удалось открыть чат. Попробуйте ещё раз.';

  @override
  String get documentsMeetingActive => 'Встреча идёт';

  @override
  String get documentsStepReady => 'Готово';

  @override
  String get documentsReadyToast => 'Ваш документ готов. Его можно скачать.';

  @override
  String get documentsStatusQuestionnaire => 'Заполняются данные';

  @override
  String get documentsStatusReadyToGenerate => 'Готов к созданию';

  @override
  String get documentsStatusLawyerReviewRequested =>
      'Отправлено адвокату на проверку';

  @override
  String get documentsStatusOpenPool => 'Ожидает адвоката';

  @override
  String get documentsStatusClaimed => 'Адвокат взял в работу';

  @override
  String get documentsStatusLawyerReview => 'Адвокат рассматривает';

  @override
  String get documentsStatusPendingReview => 'Ожидает проверки';

  @override
  String get documentsStatusInReview => 'Готовится';

  @override
  String get documentsStatusReview => 'На рассмотрении';

  @override
  String get documentsStatusFileReady => 'Документ готов';

  @override
  String get documentsStatusRated => 'Оценено';

  @override
  String get documentsStatusClosed => 'Закрыто';

  @override
  String get documentsStatusRejected => 'Отклонено';

  @override
  String get documentsStatusCancelled => 'Отменено';

  @override
  String get documentsNoAccess => 'У вас нет доступа к этому запросу.';

  @override
  String get documentsNotFound => 'Запрос не найден.';

  @override
  String get documentsCheckStatus => 'Проверить статус';

  @override
  String get documentsGeneratingTitle => 'Документ формируется';

  @override
  String get documentsGeneratingSub =>
      'Документ откроется здесь, как только будет готов. Эту страницу можно закрыть.';

  @override
  String get documentsLawyerReviewSub =>
      'Дежурные адвокаты рассматривают ваш запрос. Как только кто-то возьмёт его в работу, мы сообщим.';

  @override
  String get documentsLawyerReviewStatus => 'Ожидается дежурный адвокат';

  @override
  String get documentsClaimedTitle => 'Адвокат взял запрос в работу';

  @override
  String get documentsClaimedSub =>
      'Адвокат готовит ваш документ. При необходимости он свяжется с вами. Готовый документ откроется здесь.';

  @override
  String get documentsStillPending =>
      'Документ ещё не готов. Проверьте чуть позже.';

  @override
  String get documentsStatusFailed => 'Не удалось проверить статус';

  @override
  String get documentsClosedTitle => 'Запрос закрыт';

  @override
  String get documentsClosedText => 'Этот запрос закрыт или отменён.';

  @override
  String get documentsReady => 'Ваш документ готов';

  @override
  String get documentsFileGeneric => 'Готовый документ';

  @override
  String get documentsKeptInCabinet => 'Документ сохраняется в кабинете.';

  @override
  String get documentsFileError =>
      'Не удалось получить файл. Повторите попытку.';

  @override
  String get documentsMeetingStarted =>
      'Адвокат начал встречу. Примите звонок.';

  @override
  String get documentsMyDocumentsSub => 'Статус заявок и готовые файлы';

  @override
  String get documentsCatalogLanguage => 'Язык документа';

  @override
  String get documentsCatalogSearchShort => 'Поиск документа';

  @override
  String get documentsFlowCase => 'ДЕЛО';

  @override
  String get documentsFlowLawyer => 'Адвокат';

  @override
  String get documentsFlowAssigning => 'Назначается';

  @override
  String get documentsFlowStepAnswers => 'Ответы';

  @override
  String get documentsFlowStepRequest => 'Запрос';

  @override
  String get documentsFlowStepWork => 'В работе';

  @override
  String documentsFlowStepN(int n) {
    return 'Этап $n из 4';
  }

  @override
  String get documentsFlowGeneratingShort =>
      'Откроется здесь, как только будет готов';

  @override
  String get documentsFlowLawyerWaitShort =>
      'Работу возьмёт первый свободный адвокат';

  @override
  String get documentsFlowClaimedShort => 'Адвокат готовит ваш документ';

  @override
  String get documentsFlowEmptyMode => 'Таких документов пока нет';

  @override
  String get documentsFlowEmptyModeText => 'Выберите другой тип.';

  @override
  String get documentsFlowFilterLabel => 'Способ подготовки';

  @override
  String documentsFlowReadyAt(String date) {
    return 'Готов · $date';
  }

  @override
  String get documentsRequestTitle => 'Документ';

  @override
  String documentsRequestCreatedAt(String date) {
    return 'Создан: $date';
  }

  @override
  String get documentsDoneView => 'Посмотреть документ';

  @override
  String get documentsCategoriesTitle => 'Направления';

  @override
  String get documentsShare => 'Поделиться';

  @override
  String get documentsShareFailed => 'Не удалось открыть окно «Поделиться».';

  @override
  String get documentsViewerOpen => 'Посмотреть документ';

  @override
  String documentsViewerCaption(String pages) {
    return 'Полный образец · $pages';
  }

  @override
  String get documentsViewerCaptionShort => 'Полный образец';

  @override
  String get documentsViewerSample => 'Образец';

  @override
  String get documentsFlowStepAccept => 'Принятие';

  @override
  String get documentsFeatureOff =>
      'Эта возможность пока не включена в вашем аккаунте.';

  @override
  String get homeAiSend => 'Получить ответ';

  @override
  String get homeAiOpen => 'Полный AI-чат';

  @override
  String get homeServicesTitle => 'Услуги';

  @override
  String get homeSvcAiTitle => 'Искусственный интеллект';

  @override
  String get homeAreasTitle => 'Выберите сферу вашей проблемы или вопроса';

  @override
  String get homeWorksTitle => 'Дела в работе';

  @override
  String homeWorksStep(int n) {
    return '$n/4';
  }

  @override
  String get homeWorksChat => 'Открыть чат';

  @override
  String get homeWorksEmpty => 'Пока нет дел в работе';

  @override
  String get homeWorksEmptyText => 'Здесь появятся ваши заказы.';

  @override
  String get homeWorksEmptyCta => 'Найти специалиста';

  @override
  String get homeWorksCase => 'ДЕЛО';

  @override
  String get homeWorksSpecialist => 'Специалист';

  @override
  String get homeWorksAssigning => 'Назначается';

  @override
  String get homeTrackRequest => 'Запрос';

  @override
  String get homeTrackAccept => 'Принятие';

  @override
  String get homeTrackWork => 'В работе';

  @override
  String get homeTrackDone => 'Готово';

  @override
  String get homeStageRequest => 'Запрос принят';

  @override
  String get homeStageMatching => 'Подбирается специалист';

  @override
  String get homeStageAccept => 'Ждём, когда специалист примет заказ';

  @override
  String get homeStageWork => 'Специалист работает';

  @override
  String get homeStageDone => 'Результат готов';

  @override
  String get homeAreaLaborSub => 'Увольнение, зарплата';

  @override
  String get homeAreaFamilySub => 'Брак, алименты, опека';

  @override
  String get homeAreaPropertySub => 'Аренда, купля-продажа';

  @override
  String get homeAreaTrafficSub => 'Страховка, возмещение ущерба';

  @override
  String get homeAreaBusinessSub => 'Предприятие, договор, налоги';

  @override
  String get homeAreaInheritanceSub => 'Завещание, оформление наследства';

  @override
  String get homeAreaCriminalSub => 'Защита, следствие';

  @override
  String get homeAreaConsumerSub => 'Возврат товара, услуги';

  @override
  String get homeCatBiznesOchishVaKompaniya => 'Открытие бизнеса и компании';

  @override
  String get homeCatBrendIntellektualMulkVaInternet =>
      'Бренд, интеллектуальная собственность и интернет';

  @override
  String get homeCatDavlatOrganlariBilanNizolar => 'Споры с госорганами';

  @override
  String get homeCatHujjatVaArizalar => 'Документы и заявления';

  @override
  String get homeCatIqtisodBiznesVaQardorilikaOidIshlar =>
      'Экономика, бизнес и задолженность';

  @override
  String get homeCatJinoyatIshlari => 'Уголовные дела';

  @override
  String get homeCatLegalDocAdministrative => 'Административные';

  @override
  String get homeCatLegalDocCriminal => 'Уголовные';

  @override
  String get homeCatMamuriyIshlar => 'Административные дела';

  @override
  String get homeCatMehnatQonunchiligi => 'Трудовое право';

  @override
  String get homeCatMeros => 'Наследство';

  @override
  String get homeCatOilaVaNikoh => 'Семья и брак';

  @override
  String get homeCatQarzPulVaUndirish => 'Долги, деньги и взыскание';

  @override
  String get homeCatShartnomalar => 'Договоры';

  @override
  String get homeCatSoliqVaBojxona => 'Налоги и таможня';

  @override
  String get homeCatSudVaNizolar => 'Суды и споры';

  @override
  String get homeCatTadbirkorlikVaBiznesHimoyasi =>
      'Защита предпринимателей и бизнеса';

  @override
  String get homeCatUyJoyVaKochmasMulk => 'Жильё и недвижимость';

  @override
  String get homeCatXorijVizaVaMigratsiya => 'Зарубежье, визы и миграция';

  @override
  String get homeCatZararVaIstemolchiHuquqlari => 'Ущерб и права потребителей';

  @override
  String get homeLegalBusiness => 'Бизнес и налоги';

  @override
  String get homeLegalConsumer => 'Права потребителей';

  @override
  String get homeLegalCriminal => 'Уголовные дела';

  @override
  String get homeLegalFamily => 'Семейное право';

  @override
  String get homeLegalInheritance => 'Наследство';

  @override
  String get homeLegalLabor => 'Трудовое право';

  @override
  String get homeLegalProperty => 'Недвижимость';

  @override
  String get homeLegalTraffic => 'ДТП';

  @override
  String get homeRegionAndijan => 'Андижан';

  @override
  String get homeRegionBukhara => 'Бухара';

  @override
  String get homeRegionFergana => 'Фергана';

  @override
  String get homeRegionJizzakh => 'Джизак';

  @override
  String get homeRegionKashkadarya => 'Кашкадарья';

  @override
  String get homeRegionKhorezm => 'Хорезм';

  @override
  String get homeRegionNamangan => 'Наманган';

  @override
  String get homeRegionNavoi => 'Навои';

  @override
  String get homeRegionSamarkand => 'Самарканд';

  @override
  String get homeRegionTashkent => 'город Ташкент';

  @override
  String get homeRegionKarakalpakstan => 'Республика Каракалпакстан';

  @override
  String get homeRegionSyrdarya => 'Сырдарья';

  @override
  String get homeRegionSurkhandarya => 'Сурхандарья';

  @override
  String get homeRegionTashkentRegion => 'Ташкентская область';

  @override
  String get homeRoleAdvokat => 'Адвокат';

  @override
  String get homeRoleOrganization => 'Адвокатское бюро';

  @override
  String get homeRoleYurist => 'Юрист';

  @override
  String get homeSpecAdministrative => 'Административные дела';

  @override
  String get homeSpecCivil => 'Гражданские дела';

  @override
  String get homeSpecCriminal => 'Уголовные дела';

  @override
  String get homeSpecEconomic => 'Экономические дела';

  @override
  String get homeSpecFamily => 'Семейные дела';

  @override
  String get homeSpecIp => 'Интеллектуальная собственность';

  @override
  String get homeSpecLabor => 'Трудовые споры';

  @override
  String get homeSpecMigration => 'Миграция и гражданство';

  @override
  String get homeSpecRealEstate => 'Недвижимость';

  @override
  String get homeSpecTax => 'Налоговые споры';

  @override
  String get homeQuickLawyers => 'Специалисты';

  @override
  String get homeAiHints =>
      'Опишите ситуацию простыми словами — Tezkor Himoya поймёт и подскажет путь к решению\nОпишите ситуацию простыми словами — Tezkor Himoya поймёт\nОпишите ситуацию простыми словами\nОпишите ситуацию…\nЧто случилось?';

  @override
  String get homeSeeAll => 'Все';

  @override
  String get homeBannersLabel => 'Баннеры';

  @override
  String get homeBannerLawyers => 'Найдите надёжных адвокатов и юристов';

  @override
  String get homeBannerAi => 'ИИ-помощник на основе законов';

  @override
  String get homeServiceUrgent => 'Дежурный адвокат';

  @override
  String get homeServiceDocs => 'Составить документ';

  @override
  String get homeServiceAll => 'Услуги';

  @override
  String get homeServiceSos => 'Срочная помощь';

  @override
  String get homeBadgeNew => 'новое';

  @override
  String get homeBadge247 => '24/7';

  @override
  String get homeTourTitle => 'Коротко расскажу вам об этом приложении';

  @override
  String get homeTourText =>
      'Задать вопрос и найти нужную услугу можно в пару касаний.';

  @override
  String get homeTourStart => 'Покажите';

  @override
  String get homeTourAiText =>
      'Напишите свою проблему или вопрос искусственному интеллекту Tezkor Himoya AI — он даст профессиональный ответ на основе законодательства Узбекистана, а при необходимости подберёт подходящий вид юридической услуги и специалиста (адвоката или юриста).';

  @override
  String get homeTourServicesText =>
      'Раздел «Услуги» — здесь вы легко найдёте около 200 юридических и адвокатских услуг под вашу проблему. Каждая услуга стандартизирована, её качество контролирует компания «Tezkor Himoya».';

  @override
  String get homeTourTrafficText =>
      'Раздел «ДТП» — если вы попали в дорожно-транспортное происшествие, здесь вы узнаете, как поможет дежурный адвокат. Он объяснит, что делать на месте и какие документы оформить, и защитит ваши права.';

  @override
  String get homeTourUrgentText =>
      'Раздел «Срочный дежурный адвокат» работает 24/7: в любое время вы получаете юридическую помощь дистанционно — можно поговорить с адвокатом по видео или аудио, написать в чат или получить второе мнение.';

  @override
  String get homeTourSosText =>
      'Раздел «Срочная помощь» (SOS) — если вас задержали, вызвали в полицию, проводят обыск или идёт суд, отсюда вы позвоните на наш телефон доверия.';

  @override
  String get homeTourNext => 'Далее';

  @override
  String get homeTourDone => 'Понятно';

  @override
  String get homeTourLater => 'Посмотрю позже';

  @override
  String get homeServiceMyDocs => 'Мои юридические документы';

  @override
  String get langNameUz => 'O\'zbekcha';

  @override
  String get langNameUzLatn => 'Özbekça';

  @override
  String get langNameUzCyrl => 'Ўзбекча';

  @override
  String get langNameRu => 'Русский';

  @override
  String get langNameEn => 'English';

  @override
  String get langBadgeOld => 'старый';

  @override
  String get langBadgeNew => 'новый';

  @override
  String get langHintUz => 'Действующая латиница';

  @override
  String langHintUzLatn(String letters) {
    return 'Новая латиница: $letters';
  }

  @override
  String get langHintUzCyrl => 'Кириллица';

  @override
  String get launchQuickAi => 'Спросить AI';

  @override
  String get launchQuickAiSub => 'Опишите ситуацию';

  @override
  String get launchQuickSos => 'Срочная помощь';

  @override
  String get launchQuickSosSub => 'Дежурный адвокат 24/7';

  @override
  String get launchQuickOrders => 'Мои заказы';

  @override
  String get launchQuickChats => 'Сообщения';

  @override
  String get launchQuickRequests => 'Заказы';

  @override
  String get launchQuickCases => 'Мои дела';

  @override
  String get launchQuickProfile => 'Профиль';

  @override
  String get launchQuickOnboarding => 'Пройти проверку';

  @override
  String get lawyerAiHints =>
      'Напишите вопрос по делу или закону, TH AI поможет\nНапишите вопрос по делу или закону\nСпросите о деле или законе\nНапишите вопрос…';

  @override
  String get lawyerAiOpen => 'Открыть TH AI';

  @override
  String get lawyerAiStop => 'Остановить';

  @override
  String get lawyerAiTitle => 'TH AI';

  @override
  String get lawyerAiTagline => 'Помощник по делам и клиентам';

  @override
  String get lawyerAiThinking => 'Готовлю ответ…';

  @override
  String get lawyerAiElapsed => 'Прошло времени';

  @override
  String get lawyerAiNewChat => 'Новый чат';

  @override
  String get lawyerAiIntroTitle => 'С чего начнём сегодня?';

  @override
  String get lawyerAiIntroText =>
      'Готовлю анализ и черновики по делам, срокам и запросам клиентов.';

  @override
  String get lawyerAiSuggest => 'Готовые вопросы';

  @override
  String get lawyerAiPromptPrioritize => 'Расставьте приоритеты в моих делах';

  @override
  String get lawyerAiPromptDeadlines => 'Покажите ближайшие сроки';

  @override
  String get lawyerAiDisclaimer =>
      'Ответ TH AI не является окончательным юридическим решением';

  @override
  String get lawyerAiLimited => 'Ограниченный режим: ответ может быть упрощён.';

  @override
  String get lawyerAiPartial => 'Часть данных не загрузилась.';

  @override
  String get lawyerAiEmptyAnswer => 'TH AI не вернул текстовый ответ.';

  @override
  String lawyerAiOpenTo(String title) {
    return 'Открыть: $title';
  }

  @override
  String get lawyerAiBasedOn => 'Основано на:';

  @override
  String get lawyerAiDraft => 'Черновик';

  @override
  String get lawyerAiShowAll => 'Показать полностью';

  @override
  String get lawyerAiShowLess => 'Свернуть';

  @override
  String get lawyerAiNotSent => 'Ответ не получен';

  @override
  String get lawyerAiStopped =>
      'Запрос остановлен. Вопрос сохранён, его можно отправить снова.';

  @override
  String get lawyerAiErrTimeout =>
      'Ответ ждали слишком долго. Попробуйте ещё раз чуть позже.';

  @override
  String get lawyerAiErrRate =>
      'Слишком много запросов. Попробуйте чуть позже.';

  @override
  String get lawyerAiErrFailed =>
      'TH AI сейчас не смог ответить. Попробуйте чуть позже.';

  @override
  String get lawyerAiErrMode => 'TH AI пока не настроен. Напишите в поддержку.';

  @override
  String get lawyerAiErrOther =>
      'Не удалось выполнить запрос. Попробуйте снова.';

  @override
  String get lawyerAiWriteSupport => 'Написать в поддержку';

  @override
  String get lawyerAiUnavailableTitle => 'TH AI пока недоступен';

  @override
  String get lawyerAiUnavailableText =>
      'Этот помощник не включён для вашего аккаунта. Если есть вопросы, напишите в поддержку.';

  @override
  String get lawyerAiCtxOrder => 'Заказ';

  @override
  String get lawyerAiCtxCase => 'Дело';

  @override
  String get lawyerAiCtxDocument => 'Запрос документа';

  @override
  String get lawyerAiCtxChat => 'Чат с клиентом';

  @override
  String get lawyerAiCtxMeeting => 'Встреча';

  @override
  String get lawyerAiCtxChecklist => 'Чек-лист';

  @override
  String get lawyerAiCtxEditor => 'Редактор документа';

  @override
  String get lawyerAiCtxQueue => 'Очередь заказов';

  @override
  String lawyerAiCtxLabel(String type, String title) {
    return '$type · $title';
  }

  @override
  String get lawyerAiCtxDetached => 'Контекст убран, вопросы общие';

  @override
  String get lawyerAiDetach => 'Убрать контекст';

  @override
  String get lawyerAiAttach => 'Вернуть контекст';

  @override
  String get lawyerAiMenu => 'Ещё';

  @override
  String get lawyerAiPromptSummarizeRequest => 'Кратко изложите запрос клиента';

  @override
  String get lawyerAiPromptMissingFacts =>
      'Найдите недостающие факты и доказательства';

  @override
  String get lawyerAiPromptWorkPlan => 'Составьте план работы';

  @override
  String get lawyerAiPromptFactTimeline => 'Постройте хронологию фактов';

  @override
  String get lawyerAiPromptEvidenceMap => 'Сопоставьте факты и доказательства';

  @override
  String get lawyerAiPromptContradictions => 'Найдите противоречия и риски';

  @override
  String get lawyerAiPromptReviewDraft => 'Проверьте черновик документа';

  @override
  String get lawyerAiPromptClientReply => 'Подготовьте ответ клиенту';

  @override
  String get lawyerAiPromptMeetingAgenda => 'Подготовьте повестку встречи';

  @override
  String get lawyerAiPromptMeetingSummary => 'Подведите итоги встречи';

  @override
  String get lawyerAiPromptScopeReview =>
      'Проверьте объём и дополнительные работы';

  @override
  String get lawyerAiPromptCompletionCheck =>
      'Проверьте готовность к завершению';

  @override
  String get lawyerAiPromptHandoffPack => 'Подготовьте пакет для передачи дела';

  @override
  String get lawyerAiActionUntitled => 'Черновик AI';

  @override
  String get lawyerAiActionPreview => 'Предложение AI';

  @override
  String get lawyerAiActionTypeSaveDraft => 'Черновик';

  @override
  String get lawyerAiActionTypeSaveNote => 'Заметка';

  @override
  String get lawyerAiActionTypeSaveWorkPlan => 'План работы';

  @override
  String get lawyerAiActionTypeSaveTimeline => 'Хронология';

  @override
  String get lawyerAiActionTypeSaveEvidenceMap => 'Карта доказательств';

  @override
  String get lawyerAiActionTypeSaveMeetingSummary => 'Итоги встречи';

  @override
  String get lawyerAiActionTypeDraftClientReply => 'Черновик ответа клиенту';

  @override
  String get lawyerAiActionTypeDraftComplaint => 'Черновик жалобы';

  @override
  String get lawyerAiActionTypeDraftDocument => 'Черновик документа';

  @override
  String get lawyerAiActionTypeCreateHandoff => 'Пакет передачи';

  @override
  String lawyerAiActionRelated(String title) {
    return 'Связано: $title';
  }

  @override
  String get lawyerAiActionManual =>
      'AI не выполняет это действие. Сделайте это в соответствующем разделе.';

  @override
  String get lawyerAiActionSave => 'Сохранить как черновик';

  @override
  String get lawyerAiActionSaving => 'Сохраняем…';

  @override
  String get lawyerAiActionSaved => 'Черновик сохранён';

  @override
  String get lawyerAiActionViewDrafts => 'Открыть черновики';

  @override
  String get lawyerAiActionNotExecuted =>
      'Не выполнено. AI не может выполнить это действие. Сделайте это сами в соответствующем разделе.';

  @override
  String get lawyerAiActionConfirmRequired =>
      'Для сохранения нужно подтверждение.';

  @override
  String get lawyerAiActionConfirm => 'Подтвердить';

  @override
  String get lawyerAiActionConfirmTitle => 'Подтвердите сохранение черновика';

  @override
  String get lawyerAiActionConfirmText =>
      'Текст будет сохранён только как черновик. Ничего не будет отправлено или выполнено.';

  @override
  String get lawyerAiActionError => 'Черновик не сохранён. Попробуйте ещё раз.';

  @override
  String get lawyerAiErrNotFound =>
      'Выбранное дело не найдено или нет доступа. Уберите контекст и попробуйте снова.';

  @override
  String get lawyerAiErrContent => 'Нет текста для сохранения.';

  @override
  String get lawyerAiAiMade => 'Подготовлено AI';

  @override
  String get lawyerAiRate => 'Оценить';

  @override
  String lawyerAiRated(int rating) {
    return 'Ваша оценка: $rating/5';
  }

  @override
  String get lawyerAiFeedbackTitle => 'Как вам ответ?';

  @override
  String get lawyerAiFeedbackLead =>
      'Ваша оценка помогает улучшать ответы TH AI.';

  @override
  String lawyerAiFeedbackStar(int n) {
    return '$n из 5';
  }

  @override
  String get lawyerAiFeedbackUseful => 'Полезно';

  @override
  String get lawyerAiFeedbackComment =>
      'Комментарий (необязательно, без личных данных)';

  @override
  String get lawyerAiFeedbackSend => 'Отправить';

  @override
  String get lawyerAiFeedbackSent => 'Спасибо! Отзыв отправлен.';

  @override
  String get lawyerAiFeedbackError => 'Оценка не отправлена. Попробуйте снова.';

  @override
  String get lawyerAiFeedbackPick => 'Выберите оценку';

  @override
  String get lawyerAiDrafts => 'Черновики';

  @override
  String lawyerAiDraftsFor(String title) {
    return 'Черновики: $title';
  }

  @override
  String get lawyerAiDraftsAll => 'Все ваши черновики AI';

  @override
  String get lawyerAiDraftsEmptyCtx => 'Для этого дела черновиков нет';

  @override
  String get lawyerAiDraftsEmpty => 'Черновиков пока нет';

  @override
  String get lawyerAiDraftsEmptyHint =>
      'Черновики, предложенные AI, можно сохранить в чате после подтверждения.';

  @override
  String get lawyerAiDraftsUntitled => 'Черновик без названия';

  @override
  String get lawyerAiDraftStatusDraft => 'Черновик';

  @override
  String get lawyerAiDraftStatusSaved => 'Сохранено';

  @override
  String get lawyerAiDraftStatusCompleted => 'Завершено';

  @override
  String get lawyerAiDraftStatusArchived => 'В архиве';

  @override
  String get lawyerAiDraftStatusDeleted => 'Удалено';

  @override
  String get lawyerAiShare => 'Поделиться';

  @override
  String get lawyerAiTextTitle => 'Анализ по тексту';

  @override
  String get lawyerAiTextCard =>
      'Вставьте материалы дела или текст документа. TH AI проанализирует их';

  @override
  String get lawyerAiTextLead =>
      'Вставьте обстоятельства дела, факты или текст документа и выберите инструмент.';

  @override
  String get lawyerAiTextLabel => 'Материалы дела или вопрос';

  @override
  String lawyerAiTextMin(int n) {
    return 'Введите не менее $n символов';
  }

  @override
  String get lawyerAiTextTools => 'Инструменты';

  @override
  String get lawyerAiTextAsk => 'Отправить как вопрос';

  @override
  String get lawyerAiTextAnswer => 'Ответ';

  @override
  String get lawyerAiTextPrivacy =>
      'Конфиденциальность: номера телефонов, адреса email, ПИНФЛ и номера паспортов скрываются перед отправкой в AI.';

  @override
  String get lawyerAiToolSummarize => 'Краткое изложение';

  @override
  String get lawyerAiToolChronology => 'Хронология';

  @override
  String get lawyerAiToolCompare => 'Сравнение';

  @override
  String get lawyerAiToolContradictions => 'Противоречия';

  @override
  String get lawyerAiToolMissing => 'Недостающие документы';

  @override
  String get lawyerAiToolDeadlines => 'Сроки';

  @override
  String get lawyerAiToolQuestions => 'Список вопросов';

  @override
  String get lawyerAiToolDraft => 'Черновик ответа';

  @override
  String get lawyerAiPageTitle => 'Искусственный интеллект';

  @override
  String get lawyerAiRecentDrafts => 'Недавние черновики';

  @override
  String get lawyerAiSeeAll => 'Все';

  @override
  String get lawyerTemplatesTitle => 'Шаблоны документов';

  @override
  String get lawyerTemplatesLead =>
      'Готовые шаблоны: ищите, выбирайте направление и открывайте нужный файл.';

  @override
  String get lawyerTemplatesSearchHints =>
      'Название, например, заявление или договор\nВведите название документа\nПоиск';

  @override
  String get lawyerTemplatesSearchClear => 'Очистить поиск';

  @override
  String get lawyerTemplatesAreas => 'Направление';

  @override
  String lawyerTemplatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шаблона',
      many: '$count шаблонов',
      few: '$count шаблона',
      one: '$count шаблон',
    );
    return '$_temp0';
  }

  @override
  String get lawyerTemplatesCatCivil => 'Гражданские';

  @override
  String get lawyerTemplatesCatEconomic => 'Экономические';

  @override
  String get lawyerTemplatesCatAdministrative => 'Административные';

  @override
  String get lawyerTemplatesCatCriminal => 'Уголовные';

  @override
  String get lawyerTemplatesLangUzCyrl => 'Узбекский (кириллица)';

  @override
  String get lawyerTemplatesLangUzLatn => 'Узбекский (латиница)';

  @override
  String get lawyerTemplatesLangRu => 'Русский';

  @override
  String get lawyerTemplatesLangEn => 'Английский';

  @override
  String get lawyerTemplatesDocx => 'DOCX';

  @override
  String lawyerTemplatesMore(int count, int left) {
    return 'Ещё $count · осталось $left';
  }

  @override
  String get lawyerTemplatesMoreFailed => 'Не удалось загрузить продолжение';

  @override
  String get lawyerTemplatesEmpty => 'Шаблонов пока нет';

  @override
  String get lawyerTemplatesEmptyText =>
      'Доступные шаблоны документов появятся здесь.';

  @override
  String lawyerTemplatesNoMatch(String query) {
    return 'По запросу «$query» ничего не найдено';
  }

  @override
  String get lawyerTemplatesNoMatchText =>
      'Попробуйте другое слово или смените направление.';

  @override
  String get lawyerTemplatesOpenFailed => 'Не удалось открыть файл шаблона';

  @override
  String get lawyerTemplatesNoFile => 'У этого шаблона пока нет файла';

  @override
  String get lawyerTemplatesOpening => 'Открывается';

  @override
  String get lawyerTemplatesSubtitle => 'Шаблон';

  @override
  String get lawyerTemplatesShare => 'Поделиться';

  @override
  String get lawyerTemplatesShareFailed => 'Не удалось поделиться файлом';

  @override
  String get lawyersTitle => 'Адвокаты и юристы';

  @override
  String get lawyersSearchClear => 'Очистить';

  @override
  String get lawyersAiThinking => 'AI подбирает подходящих специалистов';

  @override
  String lawyersAiFound(int n) {
    return 'AI нашёл подходящих специалистов: $n';
  }

  @override
  String get lawyersAiNone =>
      'AI не нашёл подходящих специалистов по этому запросу';

  @override
  String get lawyersAiDisclaimer =>
      'Этот поиск только помогает подобрать адвоката или юриста и не является юридической консультацией.';

  @override
  String get lawyersAiSuggested => 'Подходящие услуги:';

  @override
  String lawyersAiMatch(int pct) {
    return 'Совпадение $pct%';
  }

  @override
  String get lawyersAiPick => 'Выбор AI';

  @override
  String lawyersCount(int n) {
    return 'Специалистов: $n';
  }

  @override
  String get lawyersServiceAutoSeller =>
      'Tezkor Himoya подберёт подходящего специалиста';

  @override
  String get lawyersAreaNoServices => 'В этом направлении пока нет услуг';

  @override
  String get lawyersAreaNoServicesText =>
      'Выберите другое направление или посмотрите всех специалистов.';

  @override
  String get lawyersEmpty => 'Подходящих специалистов нет';

  @override
  String get lawyersEmptyText => 'Измените или сбросьте фильтры.';

  @override
  String get lawyersEmptyTextAi =>
      'Попробуйте обычные фильтры или попросите помощи у оператора.';

  @override
  String get lawyersLoadMore => 'Показать ещё';

  @override
  String get lawyersFilters => 'Фильтры';

  @override
  String get lawyersFiltersReset => 'Сбросить фильтры';

  @override
  String lawyersFiltersShow(int n) {
    return 'Показать результаты: $n';
  }

  @override
  String get lawyersFilterRegion => 'Регион';

  @override
  String get lawyersFilterAllRegions => 'Все регионы';

  @override
  String get lawyersFilterSellerType => 'Тип специалиста';

  @override
  String get lawyersFilterArea => 'Направление';

  @override
  String get lawyersFilterAllAreas => 'Все направления';

  @override
  String get lawyersFilterExperience => 'Опыт';

  @override
  String lawyersFilterExpN(int n) {
    return '$n+ лет';
  }

  @override
  String get lawyersFilterRating => 'Рейтинг';

  @override
  String get lawyersFilterAny => 'Любой';

  @override
  String get lawyersFilterLanguage => 'Языки';

  @override
  String get lawyersKindAll => 'Все';

  @override
  String get lawyersRoleAdvokat => 'Адвокат';

  @override
  String get lawyersRoleYurist => 'Юрист';

  @override
  String get lawyersRoleOrganization => 'Адвокатское бюро';

  @override
  String get lawyersCardNewSeller => 'Пока без оценок';

  @override
  String lawyersCardReviews(int count) {
    return 'Оценок: $count';
  }

  @override
  String lawyersCardExperience(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Опыт $n года',
      many: 'Опыт $n лет',
      few: 'Опыт $n года',
      one: 'Опыт $n год',
    );
    return '$_temp0';
  }

  @override
  String lawyersCardServicesMore(int n) {
    return '+$n';
  }

  @override
  String get lawyersCardBusy => 'Сейчас занят';

  @override
  String get lawyersCardDetails => 'Подробнее';

  @override
  String get lawyersOnlineNow => 'Онлайн, сейчас в сети';

  @override
  String get lawyersVerifiedTitle => 'Специалист, проверенный Tezkor Himoya';

  @override
  String get lawyersVerifiedDescription =>
      'Этот знак означает, что специалист прошёл 4-этапную проверку Tezkor Himoya.';

  @override
  String get lawyersDetailNotFound => 'Специалист не найден';

  @override
  String get lawyersDetailNotFoundText => 'Профиль удалён или ссылка неверна.';

  @override
  String get lawyersDetailBack => 'Все специалисты';

  @override
  String get lawyersDetailNoBio => 'Специалист пока ничего о себе не написал.';

  @override
  String get lawyersServicesTitle => 'Услуги';

  @override
  String get lawyersServicesLead =>
      'Выберите услугу, чтобы узнать о ней подробнее.';

  @override
  String get lawyersServicesEmpty => 'Услуги пока не добавлены.';

  @override
  String lawyersDeliveryDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'За $n дня',
      many: 'За $n дней',
      few: 'За $n дня',
      one: 'За $n день',
    );
    return '$_temp0';
  }

  @override
  String lawyersDeliveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'За $n часа',
      many: 'За $n часов',
      few: 'За $n часа',
      one: 'За $n час',
    );
    return '$_temp0';
  }

  @override
  String get lawyersReviewsTitle => 'Отзывы клиентов';

  @override
  String get lawyersReviewsEmpty => 'Отзывов пока нет';

  @override
  String get lawyersReviewsEmptyText => 'Отзывы появятся после первых заказов.';

  @override
  String get lawyersReviewAnonymous => 'Клиент';

  @override
  String get lawyersReviewSellerReply => 'Ответ специалиста';

  @override
  String get lawyersStatAdvocacy => 'Адвокатский стаж';

  @override
  String get lawyersStatPrior => 'Опыт до адвокатуры';

  @override
  String lawyersStatYears(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n года',
      many: '$n лет',
      few: '$n года',
      one: '$n год',
    );
    return '$_temp0';
  }

  @override
  String get lawyersStatRating => 'Рейтинг';

  @override
  String get lawyersStatExperience => 'Опыт';

  @override
  String get lawyersStatCases => 'Ведённые дела';

  @override
  String get lawyersStatSuccess => 'Успешные дела';

  @override
  String get lawyersStatCompleted => 'Выполненные заказы';

  @override
  String get lawyersPrivateChatOpen => 'Открыть чат';

  @override
  String get lawyersAchievementsTitle => 'Профессиональные достижения';

  @override
  String get lawyersAchievementsVerified => 'Подтверждено Tezkor Himoya';

  @override
  String lawyersAchievementsVerifiedOn(String date) {
    return 'Подтверждено Tezkor Himoya · $date';
  }

  @override
  String get lawyersShowMore => 'Показать ещё';

  @override
  String get lawyersRatingTitle => 'Как считается рейтинг';

  @override
  String get lawyersRatingLead =>
      'Учитываются только завершённые услуги. Каждый фактор оценивается из 100 баллов.';

  @override
  String lawyersRatingReviews(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n оценок',
      few: '$n оценки',
      one: '$n оценка',
    );
    return '$_temp0';
  }

  @override
  String get lawyersRatingUnratedWhy => 'Недостаточно реальных оценок';

  @override
  String get lawyersRatingRanking => 'Балл для места в списке';

  @override
  String get lawyersRatingFactorClientReviews => 'Оценки клиентов';

  @override
  String get lawyersRatingFactorCompletion => 'Завершённые заказы';

  @override
  String get lawyersRatingFactorAcceptance => 'Доля принятых';

  @override
  String get lawyersRatingFactorResponse => 'Скорость ответа';

  @override
  String get lawyersRatingFactorExperience => 'Подтверждённый опыт';

  @override
  String get lawyersRatingFactorAchievements => 'Подтверждённые достижения';

  @override
  String get lawyersRatingFactorOther => 'Другой фактор';

  @override
  String get lawyersRatingCompleted => 'Завершённые заказы';

  @override
  String get lawyersRatingResponse => 'Среднее время ответа';

  @override
  String lawyersRatingMinutes(int n) {
    return '$n мин';
  }

  @override
  String lawyersRatingHours(String n) {
    return '$n ч';
  }

  @override
  String get lawyersRatingExperience => 'Подтверждённый опыт';

  @override
  String lawyersRatingYears(int n) {
    return '$n г.';
  }

  @override
  String get lawyersRatingNoExperience => 'Пока не подтверждён';

  @override
  String lawyersRatingCalculatedAt(String date) {
    return 'Рассчитан: $date';
  }

  @override
  String get lawyersServiceSeller => 'Специалист';

  @override
  String get lawyersServiceStale =>
      'Специалист больше не оказывает эту услугу.';

  @override
  String get lawyersLangUz => 'Узбекский';

  @override
  String get lawyersLangRu => 'Русский';

  @override
  String get lawyersLangEn => 'Английский';

  @override
  String get lawyersRegionSamarkand => 'Самарканд';

  @override
  String get lawyersLegalLabor => 'Трудовое право';

  @override
  String get lawyersLegalFamily => 'Семейное право';

  @override
  String get lawyersLegalProperty => 'Недвижимость';

  @override
  String get lawyersLegalTraffic => 'ДТП';

  @override
  String get lawyersLegalBusiness => 'Бизнес и налоги';

  @override
  String get lawyersLegalInheritance => 'Наследство';

  @override
  String get lawyersLegalCriminal => 'Уголовные дела';

  @override
  String get lawyersLegalConsumer => 'Права потребителей';

  @override
  String get lawyersSpecCriminal => 'Уголовные дела';

  @override
  String get lawyersSpecEconomic => 'Экономические дела';

  @override
  String get lawyersSpecCivil => 'Гражданские дела';

  @override
  String get lawyersSpecFamily => 'Семейные дела';

  @override
  String get lawyersSpecLabor => 'Трудовые споры';

  @override
  String get lawyersSpecAdministrative => 'Административные дела';

  @override
  String get lawyersSpecTax => 'Налоговые споры';

  @override
  String get lawyersSpecIp => 'Интеллектуальная собственность';

  @override
  String get lawyersSpecMigration => 'Миграция и гражданство';

  @override
  String get lawyersSpecRealEstate => 'Недвижимость';

  @override
  String get lawyersCatOilaVaNikoh => 'Семья и брак';

  @override
  String get lawyersCatUyJoyVaKochmasMulk => 'Жильё и недвижимость';

  @override
  String get lawyersCatQarzPulVaUndirish => 'Долги, деньги и взыскание';

  @override
  String get lawyersCatSudVaNizolar => 'Суды и споры';

  @override
  String get lawyersCatJinoyatIshlari => 'Уголовные дела';

  @override
  String get lawyersCatMamuriyIshlar => 'Административные дела';

  @override
  String get lawyersCatMehnatQonunchiligi => 'Трудовое право';

  @override
  String get lawyersCatBiznesOchishVaKompaniya => 'Открытие бизнеса и компании';

  @override
  String get lawyersCatShartnomalar => 'Договоры';

  @override
  String get lawyersCatSoliqVaBojxona => 'Налоги и таможня';

  @override
  String get lawyersCatHujjatVaArizalar => 'Документы и заявления';

  @override
  String get lawyersCatDavlatOrganlariBilanNizolar => 'Споры с госорганами';

  @override
  String get lawyersCatMeros => 'Наследство';

  @override
  String get lawyersCatZararVaIstemolchiHuquqlari =>
      'Ущерб и права потребителей';

  @override
  String get lawyersCatTadbirkorlikVaBiznesHimoyasi =>
      'Защита предпринимателей и бизнеса';

  @override
  String get lawyersCatBrendIntellektualMulkVaInternet =>
      'Бренд, интеллектуальная собственность и интернет';

  @override
  String get lawyersCatXorijVizaVaMigratsiya => 'Зарубежье, визы и миграция';

  @override
  String get lawyersCatIqtisodBiznesVaQardorilikaOidIshlar =>
      'Экономика, бизнес и задолженность';

  @override
  String get lawyersCatLegalDocCriminal => 'Уголовные';

  @override
  String get lawyersCatLegalDocAdministrative => 'Административные';

  @override
  String get lawyersSearchShort =>
      'Проблема, услуга или имя\nУслуга или имя\nПоиск';

  @override
  String get lawyersAboutTitle => 'О специалисте';

  @override
  String get lawyersReadMore => 'Читать далее';

  @override
  String get lawyersReadLess => 'Свернуть';

  @override
  String lawyersCardServicesCount(int n) {
    return 'Услуг: $n';
  }

  @override
  String get lawyersAllSpecialists => 'Все специалисты';

  @override
  String get lawyersLangKaa => 'Каракалпакский';

  @override
  String get lawyersLangTr => 'Турецкий';

  @override
  String get lawyersLangAr => 'Арабский';

  @override
  String get lawyersSpecialistsTitle => 'Специалисты';

  @override
  String get lawyersDutyLawyer => 'Срочный дежурный адвокат';

  @override
  String get lawyersDutyBadge => '24/7';

  @override
  String get lawyersCategoriesEmpty => 'Направлений пока нет';

  @override
  String get lawyersCategorySpecialists => 'Специалисты';

  @override
  String get lawyersServiceTermTitle => 'Срок оказания услуги';

  @override
  String get lawyersServiceDocsTitle => 'Документы для получения услуги';

  @override
  String lawyersServiceDocsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n документов',
      few: '$n документа',
      one: '$n документ',
    );
    return '$_temp0';
  }

  @override
  String get lawyersServiceDocsNone => 'Не требуются';

  @override
  String get lawyersServiceAbout => 'Подробнее об услуге';

  @override
  String get lawyersServiceAboutTitle => 'Об услуге';

  @override
  String get lawyersServiceFormat => 'Формат';

  @override
  String get lawyersServiceFormatOnline => 'Онлайн';

  @override
  String get lawyersServiceFormatOffline => 'Офлайн (лично)';

  @override
  String get lawyersServiceFormatHybrid => 'Онлайн или офлайн';

  @override
  String get lawyersServiceExecutor => 'Исполнитель';

  @override
  String get lawyersServiceExecLawyer => 'Юрист';

  @override
  String get lawyersServiceExecAdvocate => 'Адвокат';

  @override
  String get lawyersServiceExecAny => 'Юрист или адвокат';

  @override
  String get lawyersServiceExecCallCenter => 'Дежурный юрист';

  @override
  String get lawyersServiceExecAi => 'TH AI';

  @override
  String get lawyersServiceExecConstructor => 'Вы сами, по готовому шаблону';

  @override
  String get lawyersServiceExecClient => 'Вы сами, по инструкции';

  @override
  String get lawyersServiceExecMulti => 'Несколько специалистов';

  @override
  String get lawyersServiceSellerNote => 'Комментарий специалиста';

  @override
  String get lawyersServiceAdvokatOnly => 'Только адвокат';

  @override
  String lawyersServiceDays(String value) {
    return 'За $value дн.';
  }

  @override
  String get lawyersServiceGone => 'Эта услуга сейчас недоступна.';

  @override
  String get lawyersServiceReviewsTitle => 'Оценка и отзывы о специалисте';

  @override
  String get lawyersServiceOffersTitle => 'Специалисты по этой услуге';

  @override
  String get lawyersServiceShare => 'Поделиться';

  @override
  String lawyersServiceShareText(String service, String name) {
    return '$service — $name (Tezkor Himoya)';
  }

  @override
  String get lawyersCatalogAutoPick => 'Специалиста подберёт Tezkor Himoya';

  @override
  String get legalTitle => 'Правовые документы';

  @override
  String get legalIndexSubtitle =>
      'Действующие документы, которые регулируют использование платформы Tezkor Himoya.';

  @override
  String legalVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get legalEmpty => 'Пока нет опубликованных документов.';

  @override
  String get legalNotFound =>
      'Этот документ больше не действует или перемещён.';

  @override
  String get legalLoadError => 'Не удалось загрузить список документов.';

  @override
  String legalFallbackNote(String language) {
    return 'Документ показан на узбекском языке: перевод на $language язык ещё не опубликован.';
  }

  @override
  String get legalFallbackShort => 'На узбекском';

  @override
  String get legalLangRu => 'русский';

  @override
  String get legalLangEn => 'английский';

  @override
  String get legalDocTerms => 'Условия использования';

  @override
  String get legalDocPrivacy => 'Политика конфиденциальности';

  @override
  String get legalDocOffer => 'Пользовательское соглашение';

  @override
  String get legalDocCookie => 'Политика cookie';

  @override
  String get legalDocRemoteAssistance => 'Согласие на удалённую помощь';

  @override
  String get legalDocRules => 'Правила платформы';

  @override
  String get legalDocPersonalData =>
      'Согласие на обработку персональных данных';

  @override
  String get legalTermsHint =>
      'Здесь собраны основные документы об использовании Tezkor Himoya. Нажмите на документ, чтобы прочитать его.';

  @override
  String legalTermsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count документа',
      many: '$count документов',
      few: '$count документа',
      one: '$count документ',
    );
    return '$_temp0';
  }

  @override
  String get legalGateTitle => 'Примите правовые документы';

  @override
  String get legalGateTitleUpdated => 'Правовые документы обновлены';

  @override
  String get legalGateText =>
      'Чтобы продолжить пользоваться Tezkor Himoya, ознакомьтесь с действующими версиями документов ниже и примите их.';

  @override
  String get legalGateAccept => 'Принять и продолжить';

  @override
  String get legalGateLogout => 'Выйти';

  @override
  String get legalGateSos => 'Нужна срочная помощь? SOS';

  @override
  String get legalGateEmpty =>
      'Список документов для принятия ещё не загружен.';

  @override
  String get legalGateAgree =>
      'Я ознакомлен(а) с документами выше и согласен(на) с ними';

  @override
  String get meetingsTitle => 'Встречи';

  @override
  String get meetingsNew => 'Новая встреча';

  @override
  String get meetingsFilterActive => 'Идут';

  @override
  String get meetingsFilterScheduled => 'Запланированные';

  @override
  String get meetingsFilterPast => 'Прошедшие';

  @override
  String get meetingsHistory => 'История звонков';

  @override
  String get meetingsEmptyTitle => 'Встреч пока нет';

  @override
  String get meetingsEmptyText =>
      'Здесь появятся встречи, которые вы начали или на которые вас пригласили.';

  @override
  String get meetingsEmptyActive => 'Сейчас активных встреч нет.';

  @override
  String get meetingsEmptyScheduled => 'Запланированных встреч нет.';

  @override
  String get meetingsEmptyPast => 'Здесь появятся завершённые встречи.';

  @override
  String get meetingsUnavailableTitle => 'Встречи пока недоступны';

  @override
  String get meetingsUnavailableText => 'Попробуйте ещё раз чуть позже.';

  @override
  String get meetingsClosed =>
      'Встречи откроются после проверки вашего аккаунта.';

  @override
  String get meetingsUntitled => 'Встреча без названия';

  @override
  String get meetingsHostedByYou => 'Вы организатор';

  @override
  String meetingsHostedBy(String name) {
    return 'Организатор: $name';
  }

  @override
  String meetingsParticipants(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n участника',
      many: '$n участников',
      few: '$n участника',
      one: '$n участник',
    );
    return '$_temp0';
  }

  @override
  String get meetingsJoin => 'Войти';

  @override
  String get meetingsRejoin => 'Вернуться';

  @override
  String get meetingsStateLive => 'Идёт';

  @override
  String meetingsSince(String time) {
    return 'с $time';
  }

  @override
  String meetingsOpensAt(String time) {
    return 'Откроется в $time';
  }

  @override
  String meetingsOpensOn(String date) {
    return 'Откроется $date';
  }

  @override
  String meetingsStartsInMin(int n) {
    return 'через $n мин';
  }

  @override
  String meetingsStartsInHour(int n) {
    return 'через $n ч';
  }

  @override
  String meetingsStartsInDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'через $n дня',
      many: 'через $n дней',
      few: 'через $n дня',
      one: 'через $n день',
    );
    return '$_temp0';
  }

  @override
  String get meetingsJoinClosed => 'Сейчас присоединиться нельзя';

  @override
  String get meetingsReady => 'Время начала наступило';

  @override
  String get meetingsEnded => 'Завершена';

  @override
  String meetingsEndedFor(String duration) {
    return 'Завершена · $duration';
  }

  @override
  String get meetingsCancelled => 'Отменена';

  @override
  String get meetingsExpired => 'Истекла';

  @override
  String get meetingsMissed => 'Пропущена';

  @override
  String get meetingsResumeTitle => 'Встреча ещё идёт. Вернуться?';

  @override
  String get meetingsResumeAction => 'Вернуться';

  @override
  String get meetingsJoinFailed =>
      'Не удалось подключиться к встрече. Попробуйте ещё раз.';

  @override
  String get meetingsVideo => 'Видео';

  @override
  String get meetingsAudio => 'Аудио';

  @override
  String get meetingsNewLead =>
      'Создайте видеовстречу с несколькими участниками и пригласите людей.';

  @override
  String get meetingsNameLabel => 'Название встречи';

  @override
  String get meetingsNameHint => 'напр., Консультация по делу';

  @override
  String meetingsNameAuto(String title) {
    return 'Если не указать: $title';
  }

  @override
  String get meetingsPeopleLabel => 'Участники';

  @override
  String get meetingsPeopleAdd => 'Добавить участника';

  @override
  String get meetingsPeopleMore => 'Добавить ещё';

  @override
  String get meetingsPeopleNeed => 'Выберите минимум 1 участника.';

  @override
  String meetingsPeopleRemove(String name) {
    return 'Убрать: $name';
  }

  @override
  String get meetingsSellerHint =>
      'Вы будете организатором. Ищите по имени или телефону среди своих клиентов, адвокатов и юристов.';

  @override
  String get meetingsOrderCallsHint =>
      'Звонок клиенту начинайте из чата заказа.';

  @override
  String meetingsLimit(int n) {
    return 'Встреча длится до $n минут';
  }

  @override
  String get meetingsStart => 'Начать встречу';

  @override
  String meetingsDefaultTitle(String name) {
    return 'Видеовстреча с $name';
  }

  @override
  String meetingsDefaultTitleMore(String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Видеовстреча с $name и ещё $n участниками',
      many: 'Видеовстреча с $name и ещё $n участниками',
      few: 'Видеовстреча с $name и ещё $n участниками',
      one: 'Видеовстреча с $name и ещё $n участником',
    );
    return '$_temp0';
  }

  @override
  String get meetingsDefaultTitleNoName => 'Видеовстреча';

  @override
  String get meetingsNoPermission => 'Нет права открывать встречи.';

  @override
  String get meetingsBackendMissing => 'Эта возможность пока не включена.';

  @override
  String get meetingsStartFailed => 'Встреча не началась';

  @override
  String get meetingsPickTitle => 'Выберите участников';

  @override
  String get meetingsPickSearch => 'Имя, телефон или ID';

  @override
  String get meetingsPickHint => 'Введите имя, телефон или Tezkor Himoya ID.';

  @override
  String get meetingsPickEmpty => 'Никто не найден';

  @override
  String get meetingsPeopleSearchClosed =>
      'Поиск людей для вашего аккаунта закрыт.';

  @override
  String get meetingsPickDone => 'Готово';

  @override
  String meetingsPickDoneCount(int n) {
    return 'Готово · $n';
  }

  @override
  String get meetingsPickSelected => 'Выбран';

  @override
  String get meetingsRoleClient => 'Клиент';

  @override
  String get meetingsRoleAdvokat => 'Адвокат';

  @override
  String get meetingsRoleYurist => 'Юрист';

  @override
  String get meetingsRoleOperator => 'Оператор';

  @override
  String get meetingsLogOutgoing => 'Исходящий';

  @override
  String get meetingsLogAnswered => 'Принятый';

  @override
  String get meetingsLogDeclined => 'Отклонённый';

  @override
  String get meetingsLogMissed => 'Пропущенный';

  @override
  String get meetingsLogRinging => 'Идёт сейчас';

  @override
  String get meetingsLogToday => 'Сегодня';

  @override
  String get meetingsLogYesterday => 'Вчера';

  @override
  String get meetingsLogEmptyTitle => 'Звонков пока нет';

  @override
  String get meetingsLogEmptyText => 'Здесь появятся ваши звонки и встречи.';

  @override
  String get meetingsLogOpenChat => 'Открыть чат';

  @override
  String get meetingsJoining => 'Подключаемся к встрече…';

  @override
  String get meetingsJoinEndedTitle => 'Встреча завершена';

  @override
  String get meetingsJoinEndedText => 'Эта встреча уже завершена или отменена.';

  @override
  String get meetingsJoinNotFound => 'Встреча не найдена или недоступна вам.';

  @override
  String meetingsDurSec(int n) {
    return '$n сек';
  }

  @override
  String meetingsDurMin(int n) {
    return '$n мин';
  }

  @override
  String meetingsDurHour(int n) {
    return '$n ч';
  }

  @override
  String get navWorkspaceScanner => 'Сканер документов';

  @override
  String get newOrderArrivedTitle => 'Вам пришёл новый заказ';

  @override
  String get newOrderOfferTitle => 'Новый заказ для вас';

  @override
  String newOrderSoonTitle(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'На ответ осталось $minutes минут',
      few: 'На ответ осталось $minutes минуты',
      one: 'На ответ осталась $minutes минута',
    );
    return '$_temp0';
  }

  @override
  String get newOrderLater => 'Позже';

  @override
  String newOrderOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ещё $count новых заказов',
      few: 'Ещё $count новых заказа',
      one: 'Ещё $count новый заказ',
    );
    return '$_temp0';
  }

  @override
  String get newOrderGoneTitle => 'Ответ больше не нужен';

  @override
  String get newOrderGoneText => 'Заказ решён в другом месте';

  @override
  String get newOrderBannerTitle => 'Новый заказ';

  @override
  String get newOrderBannerOpen => 'Открыть';

  @override
  String get newOrderUrgentTitle => 'Вам назначен срочный запрос';

  @override
  String get newOrderUrgentText => 'Откройте и свяжитесь с клиентом';

  @override
  String get newOrderDocTitle => 'Новый запрос документа';

  @override
  String get newOrderDocText => 'Выполняет тот, кто возьмёт первым';

  @override
  String get newOrderLiveAccepted => 'Заказ принят';

  @override
  String get newOrderLiveDeclined => 'Заказ отклонён';

  @override
  String get newOrderLiveTaken => 'Заказ взял другой специалист';

  @override
  String get newOrderLiveReassigned => 'Заказ передан другому специалисту';

  @override
  String get newOrderRevokedText => 'Отвечать на этот заказ больше не нужно.';

  @override
  String get newOrderLiveCancelled => 'Заказ отменён';

  @override
  String get newOrderLiveClosed => 'Ответ больше не нужен';

  @override
  String newOrderLiveMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count заказов',
      few: '+$count заказа',
      one: '+$count заказ',
    );
    return '$_temp0';
  }

  @override
  String get newOrderLiveAnswer => 'Ответить';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get notificationsSettings => 'Настройки уведомлений';

  @override
  String get notificationsMarkAll => 'Отметить все';

  @override
  String get notificationsMarkShown => 'Показанные — прочитано';

  @override
  String get notificationsEmpty =>
      'Нет уведомлений.\nОбновления по вашим делам появятся здесь.';

  @override
  String get notificationsNoMatch =>
      'В этом разделе уведомлений нет.\nВыберите другой раздел.';

  @override
  String notificationsUnreadCount(int count) {
    return 'Непрочитанных: $count';
  }

  @override
  String get notificationsCatAll => 'Все';

  @override
  String get notificationsCatOrders => 'Заказы';

  @override
  String get notificationsCatChat => 'Сообщения';

  @override
  String get notificationsCatDocuments => 'Документы';

  @override
  String get notificationsCatSystem => 'Tezkor Himoya';

  @override
  String notificationsVia(String list) {
    return 'через $list';
  }

  @override
  String get notificationsChannelInApp => 'В приложении';

  @override
  String get notificationsChannelPush => 'Push';

  @override
  String get notificationsChannelTelegram => 'Telegram';

  @override
  String get notificationsChannelEmail => 'Email';

  @override
  String get notificationsChannelSms => 'SMS';

  @override
  String get notificationsChannelSecureChat => 'Защищённый чат';

  @override
  String get notificationsChannelMeetingInvite => 'Приглашение на встречу';

  @override
  String get notificationsDeliveryDelivered => 'Доставлено';

  @override
  String get notificationsDeliveryPending => 'Ожидает доставки';

  @override
  String get notificationsDeliveryFailed => 'Не доставлено';

  @override
  String get notificationsDeliveryUnknown => 'Статус неизвестен';

  @override
  String get notificationsChatBlocked => 'Сообщение отправлено на модерацию.';

  @override
  String get notificationsPrefsChannels => 'Каналы';

  @override
  String get notificationsPrefsChannelsLead => 'Куда присылать уведомления';

  @override
  String get notificationsPrefsTopics => 'Темы';

  @override
  String get notificationsPrefsTopicsLead => 'О чём сообщать';

  @override
  String get notificationsPrefPush => 'Push';

  @override
  String get notificationsPrefSms => 'SMS';

  @override
  String get notificationsPrefTelegram => 'Telegram';

  @override
  String get notificationsPrefEmail => 'Email';

  @override
  String get notificationsPrefOrders => 'Заказы';

  @override
  String get notificationsPrefMessages => 'Сообщения';

  @override
  String get notificationsPrefTelegramHint => 'Telegram не подключён';

  @override
  String get notificationsPrefSmsHint =>
      'SMS используется только как резервный канал для критичных событий.';

  @override
  String get notificationsPrefSaveFailed => 'Не удалось сохранить';

  @override
  String get notificationsEvServiceRequestRejectedTitle =>
      'Запрос на услугу отменён';

  @override
  String notificationsEvServiceRequestRejectedBody(String service) {
    return '«$service»: запрос отменён.';
  }

  @override
  String get notificationsEvMarketplaceNewOrderTitle => 'Новый заказ';

  @override
  String notificationsEvMarketplaceNewOrderBody(String body) {
    return 'Новое дело: $body';
  }

  @override
  String get notificationsEvServiceRequestApprovedTitle =>
      'Услуга активирована';

  @override
  String notificationsEvServiceRequestApprovedBody(String service) {
    return '«$service»: заказ подтверждён, чат открыт.';
  }

  @override
  String get notificationsEvServiceRequestSentTitle =>
      'Запрос на услугу отправлен';

  @override
  String notificationsEvServiceRequestSentBody(String service) {
    return '«$service»: запрос получен.';
  }

  @override
  String get notificationsEvOrderCreatedTitle => 'Заказ создан';

  @override
  String notificationsEvOrderCreatedBody(
    String service,
    String order,
    String status,
  ) {
    return 'Создан заказ $order по услуге «$service». Статус: $status.';
  }

  @override
  String get notificationsEvOrderAssignedTitle => 'Новый заказ';

  @override
  String notificationsEvOrderAssignedBody(String service, String order) {
    return 'Вам поступил новый заказ: «$service» ($order).';
  }

  @override
  String get notificationsEvOrderAcceptedTitle => 'Заказ принят';

  @override
  String notificationsEvOrderAcceptedBody(String order) {
    return 'Исполнитель принял ваш заказ $order.';
  }

  @override
  String get notificationsEvOrderDeclinedTitle => 'Заказ отклонён';

  @override
  String notificationsEvOrderDeclinedBody(String order) {
    return 'Исполнитель отклонил ваш заказ $order. Вы можете выбрать другого специалиста.';
  }

  @override
  String get notificationsEvOrderStatusChangedTitle => 'Статус заказа обновлён';

  @override
  String notificationsEvOrderStatusChangedBody(String order, String status) {
    return 'Статус заказа $order: $status.';
  }

  @override
  String get notificationsEvDocumentRequestCreatedTitle =>
      'Запрос документа создан';

  @override
  String notificationsEvDocumentRequestCreatedBody(String doc, String status) {
    return 'Запрос «$doc» принят. Статус: $status.';
  }

  @override
  String get notificationsEvDocumentRequestFileReadyTitle => 'Документ готов';

  @override
  String notificationsEvDocumentRequestFileReadyBody(String doc) {
    return 'Документ «$doc» готов. Его можно скачать.';
  }

  @override
  String get notificationsEvContractSignatureOtpTitle => 'Код для подписания';

  @override
  String get notificationsEvContractSignatureOtpBody =>
      'Отправлен код подтверждения для подписания договора.';

  @override
  String get notificationsEvSecureChatMessageTitle => 'Новое сообщение';

  @override
  String get notificationsEvMeetingInviteTitle => 'Приглашение на видеовстречу';

  @override
  String notificationsEvMeetingInviteBody(String caller) {
    return '$caller приглашает вас на встречу.';
  }

  @override
  String get notificationsEvCallMissedTitle => 'Пропущенный звонок';

  @override
  String notificationsEvCallMissedBodyAudio(String caller) {
    return 'Аудиозвонок от $caller.';
  }

  @override
  String notificationsEvCallMissedBodyVideo(String caller) {
    return 'Видеозвонок от $caller.';
  }

  @override
  String get notificationsEvMeetingInProgressTitle => 'Встреча идёт';

  @override
  String get notificationsEvMeetingInProgressBody =>
      'Вы ещё не присоединились.';

  @override
  String get notificationsEvCalendarEventCreatedTitle =>
      'Событие добавлено в календарь';

  @override
  String notificationsEvCalendarEventCreatedBody(String eventTitle) {
    return '«$eventTitle» добавлено в ваш календарь.';
  }

  @override
  String get notificationsEvCalendarEventUpdatedTitle =>
      'Событие календаря обновлено';

  @override
  String notificationsEvCalendarEventUpdatedBody(
    String eventTitle,
    String status,
  ) {
    return '«$eventTitle» обновлено. Статус: $status.';
  }

  @override
  String get notificationsEvUrgentAdvokatGroupAssignedTitle =>
      'Вас выбрали для группового совещания';

  @override
  String get notificationsEvSosRequestTitle => 'SOS-запрос';

  @override
  String notificationsEvSosRequestBody(String sos) {
    return 'Новый SOS-запрос: $sos.';
  }

  @override
  String get notificationsEvSellerRegisterApprovedTitle => 'Заявка одобрена';

  @override
  String get notificationsEvSellerRegisterApprovedBody =>
      'Ваш профиль подтверждён администратором. Теперь доступны все возможности кабинета.';

  @override
  String get notificationsEvSellerRegisterRejectedTitle => 'Заявка отклонена';

  @override
  String notificationsEvSellerRegisterRejectedBody(String reason) {
    return 'Ваша заявка отклонена. Причина: $reason';
  }

  @override
  String get notificationsOrderStatusNew => 'Новый';

  @override
  String get notificationsOrderStatusWaitingInfo => 'Ожидаются сведения';

  @override
  String get notificationsOrderStatusWaitingDocs => 'Ожидаются документы';

  @override
  String get notificationsOrderStatusPending => 'Ждём ответа исполнителя';

  @override
  String get notificationsOrderStatusCancellationReview =>
      'Отмена на рассмотрении';

  @override
  String get notificationsOrderStatusSellerSelection => 'Подбор исполнителя';

  @override
  String get notificationsOrderStatusSentToSeller => 'Отправлен исполнителю';

  @override
  String get notificationsOrderStatusAccepted => 'Принят';

  @override
  String get notificationsOrderStatusStarted => 'Работа начата';

  @override
  String get notificationsOrderStatusInProgress => 'В работе';

  @override
  String get notificationsOrderStatusResultReady => 'Результат готов';

  @override
  String get notificationsOrderStatusQualityCheck => 'На проверке качества';

  @override
  String get notificationsOrderStatusDelivered => 'Передан';

  @override
  String get notificationsOrderStatusClientConfirmation =>
      'Ждёт вашего подтверждения';

  @override
  String get notificationsOrderStatusCompleted => 'Завершён';

  @override
  String get notificationsOrderStatusRated => 'Оценён';

  @override
  String get notificationsOrderStatusLost => 'Не состоялся';

  @override
  String get notificationsOrderStatusCancelled => 'Отменён';

  @override
  String get notificationsOrderStatusDeclined => 'Отклонён';

  @override
  String get notificationsOrderStatusResolutionRequired => 'Ожидает решения';

  @override
  String get notificationsOrderStatusReassigned =>
      'Передан другому специалисту';

  @override
  String get notificationsOrderStatusClosed => 'Закрыт';

  @override
  String get notificationsToday => 'Сегодня';

  @override
  String get notificationsYesterday => 'Вчера';

  @override
  String get notificationsEarlier => 'Ранее';

  @override
  String get notificationsTgConnect => 'Подключить';

  @override
  String get notificationsTgHintClient =>
      'Не подключён. Важные уведомления придут в Telegram, даже когда приложение закрыто.';

  @override
  String get notificationsTgHintSeller =>
      'Не подключён. О новых заказах и сроке ответа вы узнаете в Telegram, даже когда приложение закрыто.';

  @override
  String get notificationsTgLinkedBadge => 'Подключён';

  @override
  String get notificationsTgRelink => 'Привязать другой аккаунт Telegram';

  @override
  String get notificationsTgLinkTitle => 'Нажмите «Start» в боте';

  @override
  String get notificationsTgLinkText =>
      'Откройте ссылку и нажмите «Start» в боте Tezkor Himoya. Аккаунт привяжется автоматически.';

  @override
  String get notificationsTgRelinkHint =>
      'Нажмите «Start» в боте из другого аккаунта Telegram, затем нажмите «Готово».';

  @override
  String get notificationsTgOpen => 'Открыть в Telegram';

  @override
  String get notificationsTgCopy => 'Скопировать ссылку';

  @override
  String get notificationsTgCopied => 'Ссылка скопирована';

  @override
  String get notificationsTgOtherDevice =>
      'Если Telegram на другом устройстве, скопируйте ссылку и откройте её там.';

  @override
  String notificationsTgTimeLeft(String time) {
    return 'Ссылка действует ещё $time';
  }

  @override
  String get notificationsTgWaiting => 'Ждём подтверждения из Telegram';

  @override
  String get notificationsTgExpiredTitle => 'Срок действия ссылки истёк';

  @override
  String get notificationsTgExpiredText =>
      'Получите новую ссылку. Она действует 10 минут.';

  @override
  String get notificationsTgRegenerate => 'Получить новую ссылку';

  @override
  String get notificationsTgCancel => 'Отмена';

  @override
  String get notificationsTgDone => 'Готово';

  @override
  String get notificationsTgLinkedMsg => 'Аккаунт Telegram привязан';

  @override
  String get notificationsTgErrStart =>
      'Не удалось получить ссылку. Попробуйте снова.';

  @override
  String get notificationsTgErrUnavailable =>
      'Telegram-бот пока недоступен. Попробуйте позже.';

  @override
  String notificationsTgRetryIn(String time) {
    return 'Повторить можно через $time';
  }

  @override
  String get notificationsSearchHint => 'Поиск по уведомлениям';

  @override
  String get notificationsSearchClear => 'Очистить поиск';

  @override
  String get notificationsSearchEmptyTitle => 'Подходящих уведомлений нет';

  @override
  String get notificationsSearchEmptyText =>
      'Попробуйте другое слово или очистите поиск.';

  @override
  String get notificationsSearchLoadedOnly =>
      'Поиск идёт по загруженным уведомлениям. Чтобы найти старые, нажмите «Загрузить ещё» внизу.';

  @override
  String get notificationsTgOpenFailed =>
      'Не удалось открыть Telegram. Скопируйте ссылку и откройте её в Telegram.';

  @override
  String get notificationsTgConnectFull => 'Подключить Telegram';

  @override
  String get notificationsEvTranscriptionCallReadyTitle => 'Текст звонка готов';

  @override
  String get notificationsEvTranscriptionCallReadyBody =>
      'Запись звонка расшифрована.';

  @override
  String get notificationsEvTranscriptionFileReadyTitle => 'Текст файла готов';

  @override
  String get notificationsEvTranscriptionFileReadyBody => 'Файл расшифрован.';

  @override
  String get notificationsEvTranscriptionCallFailedTitle =>
      'Не удалось расшифровать звонок';

  @override
  String get notificationsEvTranscriptionFileFailedTitle =>
      'Не удалось расшифровать файл';

  @override
  String get notificationsEvTranscriptionFailedBody => 'Попробуйте ещё раз.';

  @override
  String get orderLiveHeadline => 'Заказ';

  @override
  String get orderLiveStepRequest => 'Запрос';

  @override
  String get orderLiveStepAccepted => 'Принят';

  @override
  String get orderLiveStepWork => 'В работе';

  @override
  String get orderLiveStepResult => 'Результат';

  @override
  String get orderLiveLeft => 'осталось';

  @override
  String get orderLiveAwaiting => 'Ждём ответа специалиста';

  @override
  String get orderLiveReassigning => 'Подбираем другого специалиста';

  @override
  String get orderLiveResolving => 'Этим занимается оператор Tezkor Himoya';

  @override
  String get orderLiveAccepted => 'Специалист принял заказ';

  @override
  String get orderLiveStarting => 'Работа скоро начнётся';

  @override
  String orderLiveStartingWith(String name) {
    return '$name · скоро начнёт работу';
  }

  @override
  String get orderLiveOpenChat => 'Открыть чат';

  @override
  String get orderLiveWorking => 'Специалист работает';

  @override
  String get orderLiveDueLeft => 'до сдачи';

  @override
  String get orderLivePaused => 'Работа временно приостановлена';

  @override
  String get orderLiveChoose => 'Выберите, как продолжить';

  @override
  String get orderLiveChooseHint => 'Специалист не смог принять';

  @override
  String get orderLiveChooseOver => 'Время на выбор истекло';

  @override
  String get orderLiveChooseOverHint => 'Оператор свяжется с вами';

  @override
  String get orderLiveReview => 'Запрос на отмену рассматривается';

  @override
  String get orderLiveRate => 'Оцените работу';

  @override
  String get orderLiveRateAction => 'Оценить';

  @override
  String get orderLiveDone => 'Работа завершена';

  @override
  String get orderLiveCancelled => 'Заказ отменён';

  @override
  String orderLiveMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count заказов',
      few: '+$count заказа',
      one: '+$count заказ',
    );
    return '$_temp0';
  }

  @override
  String get ordersTitle => 'Заказы';

  @override
  String get ordersTabAll => 'Все';

  @override
  String get ordersTabActive => 'Активные';

  @override
  String get ordersTabCompleted => 'Завершённые';

  @override
  String get ordersPhaseInProgress => 'В работе';

  @override
  String get ordersPhaseReview => 'Отмена на рассмотрении';

  @override
  String get ordersPhaseCompleted => 'Завершён';

  @override
  String get ordersPhaseRated => 'Оценён';

  @override
  String get ordersPhaseCancelled => 'Отменён';

  @override
  String get ordersPhaseAccepting => 'Ждём, когда специалист примет заказ';

  @override
  String get ordersPhaseClosed => 'Заказ закрыт';

  @override
  String get ordersLeadClosed =>
      'Заказ закрыл оператор Tezkor Himoya. Если есть вопросы, напишите в поддержку.';

  @override
  String get ordersStepRequest => 'Запрос';

  @override
  String get ordersStepAccept => 'Принятие';

  @override
  String get ordersStepWork => 'В работе';

  @override
  String get ordersStepDone => 'Готово';

  @override
  String ordersStepCount(int n) {
    return '$n/4';
  }

  @override
  String get ordersStageTextMatching => 'Подбирается специалист';

  @override
  String get ordersStageTextWork => 'Специалист работает';

  @override
  String get ordersEmptyText =>
      'Здесь появятся ваши заказы. Здесь же можно следить за каждым этапом.';

  @override
  String get ordersEmptyTab => 'В этом разделе заказов нет';

  @override
  String get ordersOpenChat => 'Открыть чат';

  @override
  String get ordersViewChat => 'Посмотреть чат';

  @override
  String get ordersChatReadOnly =>
      'Заказ завершён. Чат доступен только для чтения.';

  @override
  String get ordersCancel => 'Отменить';

  @override
  String get ordersCancelTitle => 'Отмена заказа';

  @override
  String get ordersCancelLead =>
      'Заказ будет отменён. Это действие нельзя отменить.';

  @override
  String get ordersReason => 'Причина';

  @override
  String get ordersReasonHint => 'Например: передумал';

  @override
  String get ordersCancelConfirm => 'Да, отменить';

  @override
  String get ordersCancelling => 'Отмена…';

  @override
  String get ordersKeep => 'Назад';

  @override
  String get ordersMissingTitle => 'Заказ не найден';

  @override
  String get ordersMissingText =>
      'Этого заказа нет в вашем списке. Вернитесь к списку и выберите заказ снова.';

  @override
  String get ordersBackToList => 'Мои заказы услуг';

  @override
  String get ordersFactsTitle => 'О заказе';

  @override
  String get ordersFactSellerPhone => 'Телефон специалиста';

  @override
  String get ordersPhoneHidden => 'Откроется позже';

  @override
  String get ordersPhoneServiceClosed => 'Услуга завершена. Номер скрыт.';

  @override
  String get ordersFactChannel => 'Связь';

  @override
  String get ordersFactTime => 'Удобное время';

  @override
  String get ordersFactNote => 'Ваш комментарий';

  @override
  String get ordersFactContactSpeed => 'Скорость связи';

  @override
  String get ordersChannelChat => 'Чат';

  @override
  String get ordersChannelAudio => 'Аудиозвонок';

  @override
  String get ordersChannelVideo => 'Видеозвонок';

  @override
  String get ordersChannelMeeting => 'Встреча';

  @override
  String get ordersAwaitingOver =>
      'Специалист не ответил вовремя. Заказом займётся оператор Tezkor Himoya.';

  @override
  String get ordersReplacementTitle => 'Заказ передан другому специалисту';

  @override
  String get ordersReplacementPrivacy =>
      'Новый специалист не увидит прежний чат.';

  @override
  String get ordersReplacementChatLater =>
      'Когда специалист примет заказ, откроются новый чат и звонки.';

  @override
  String get ordersStartWaitClient => 'Ждём, когда специалист начнёт работу';

  @override
  String get ordersDeadlinePaused => 'Срок приостановлен';

  @override
  String get ordersDeadlinePausedText =>
      'Пока запрос на отмену рассматривается, время не идёт.';

  @override
  String ordersDueOn(String date) {
    return 'Сдать до: $date';
  }

  @override
  String get ordersOverdue => 'Срок истёк';

  @override
  String get ordersResultTitle => 'Результат работы';

  @override
  String get ordersResultFile => 'Файл результата';

  @override
  String get ordersResultDownload => 'Скачать';

  @override
  String get ordersResultFailed =>
      'Не удалось скачать файл. Попробуйте ещё раз.';

  @override
  String get ordersRatingTitle => 'Оцените работу';

  @override
  String get ordersRatingLead =>
      'Оценка доступна 15 минут после завершения. Оценка 1–2 отправляется в отдел качества как жалоба.';

  @override
  String ordersRatingGiven(int n) {
    return 'Ваша оценка: $n / 5';
  }

  @override
  String get ordersRatingThanks => 'Спасибо! Оценка принята.';

  @override
  String get ordersRatingComplaintMade =>
      'Ваша низкая оценка передана в отдел качества. Оператор свяжется с вами.';

  @override
  String get ordersRatingClosed => 'Время на оценку (15 минут) истекло.';

  @override
  String get ordersRatingError =>
      'Не удалось отправить оценку. Попробуйте ещё раз.';

  @override
  String ordersRatingStar(int n) {
    return '$n из 5';
  }

  @override
  String get ordersRatingLabel1 => 'Очень плохо';

  @override
  String get ordersRatingLabel2 => 'Плохо';

  @override
  String get ordersRatingLabel3 => 'Средне';

  @override
  String get ordersRatingLabel4 => 'Хорошо';

  @override
  String get ordersRatingLabel5 => 'Отлично';

  @override
  String get ordersRatingCommentLabel => 'Отзыв';

  @override
  String get ordersRatingLowHint =>
      'Комментарий уйдёт в отдел качества вместе с жалобой.';

  @override
  String get ordersRatingLowPh => 'Что пошло не так?';

  @override
  String get ordersRatingCommentPh => 'Ваше мнение о специалисте';

  @override
  String get ordersRatingSubmit => 'Отправить оценку';

  @override
  String get ordersRatingSending => 'Отправляем…';

  @override
  String ordersRatingLeft(String time) {
    return 'На оценку осталось $time';
  }

  @override
  String get ordersComplaintLead => 'Есть претензия к качеству услуги?';

  @override
  String get ordersComplaintOpen => 'Пожаловаться';

  @override
  String get ordersComplaintTitle => 'Причина жалобы';

  @override
  String get ordersComplaintAsk => 'Что пошло не так?';

  @override
  String get ordersComplaintExample =>
      'Например: результат не такой, как договорились, или сорван срок.';

  @override
  String ordersComplaintHint(int n) {
    return 'Не меньше $n символов. Жалобу рассмотрит оператор Tezkor Himoya.';
  }

  @override
  String get ordersComplaintSend => 'Отправить жалобу';

  @override
  String get ordersComplaintSending => 'Отправляем…';

  @override
  String get ordersComplaintCancel => 'Отмена';

  @override
  String get ordersComplaintPending =>
      'Оператор рассматривает вашу жалобу. Решение появится здесь.';

  @override
  String get ordersComplaintClosed => 'Время на жалобу истекло.';

  @override
  String get ordersComplaintError =>
      'Не удалось отправить жалобу. Попробуйте ещё раз.';

  @override
  String get ordersReviewProblemTitle => 'Возникла проблема?';

  @override
  String get ordersReviewProblemLead =>
      'Если работу нельзя продолжить, запросите отмену. Оператор рассмотрит запрос.';

  @override
  String get ordersReviewRequest => 'Запросить отмену';

  @override
  String get ordersReviewDialogTitle => 'Запрос на отмену заказа';

  @override
  String get ordersReviewDialogLead =>
      'Начатую работу нельзя отменить самостоятельно. Подробно опишите причину. Оператор рассмотрит её, а до решения срок приостанавливается.';

  @override
  String get ordersReviewReason => 'Причина';

  @override
  String ordersReviewReasonShort(int n) {
    return 'Опишите причину подробнее: не меньше $n символов.';
  }

  @override
  String get ordersReviewSubmit => 'Отправить запрос';

  @override
  String get ordersReviewSending => 'Отправляем…';

  @override
  String get ordersReviewError =>
      'Не удалось отправить запрос. Попробуйте ещё раз.';

  @override
  String get ordersReviewAlreadyOpen =>
      'По этому заказу запрос на отмену уже открыт.';

  @override
  String get ordersReviewTitle => 'Запрос на отмену рассматривается';

  @override
  String get ordersReviewBySeller =>
      'Специалист попросил отменить заказ. Оператор свяжется с обеими сторонами. Срок приостановлен.';

  @override
  String get ordersReviewByMe =>
      'Ваш запрос отправлен оператору. До решения срок приостановлен.';

  @override
  String get ordersReviewReasonLabel => 'Причина';

  @override
  String ordersReviewSent(String date) {
    return 'Отправлено: $date';
  }

  @override
  String get ordersReviewResolvedTitle => 'Решение по запросу на отмену';

  @override
  String get ordersReviewResolvedNote => 'Комментарий оператора';

  @override
  String get ordersReviewDiscussionText =>
      'Решение обсуждается в отдельном чате. Основной чат не меняется.';

  @override
  String get ordersReviewDiscussionOpen => 'Открыть чат с оператором';

  @override
  String get ordersReviewDiscussionClosed =>
      'Оператор закрыл обсуждение. Историю можно читать, новые сообщения отправить нельзя.';

  @override
  String get ordersReviewDiscussionHistory => 'История обсуждения';

  @override
  String get ordersOutcomeContinue => 'Работа продолжается.';

  @override
  String get ordersOutcomeCancel => 'Заказ отменён.';

  @override
  String get ordersOutcomeReassign => 'Заказ передан другому специалисту.';

  @override
  String get ordersOutcomeOther => 'Подробности решения смотрите в заказе.';

  @override
  String get ordersCancelledTitle => 'Этот заказ закрыт';

  @override
  String get ordersCancelledText =>
      'По тому же вопросу можно выбрать другого специалиста в каталоге.';

  @override
  String get ordersCancelledFind => 'Найти другого специалиста';

  @override
  String ordersHoursLeft(int h, int m) {
    return 'Осталось $h ч $m мин';
  }

  @override
  String ordersMinutesLeft(int m) {
    return 'Осталось $m мин';
  }

  @override
  String get ordersTimeUp => 'Время вышло';

  @override
  String get ordersPaused => 'Работа приостановлена';

  @override
  String get ordersRework => 'На доработке';

  @override
  String get ordersFileOpenFailed => 'Не удалось открыть файл.';

  @override
  String get ordersStatusNew => 'Новый';

  @override
  String get ordersStatusWaitingInfo => 'Ожидаются сведения';

  @override
  String get ordersStatusWaitingDocs => 'Ожидаются документы';

  @override
  String get ordersStatusPending => 'Ждём ответа специалиста';

  @override
  String get ordersStatusCancellationReview => 'Отмена на рассмотрении';

  @override
  String get ordersStatusSellerSelection => 'Подбор специалиста';

  @override
  String get ordersStatusSentToSeller => 'Отправлен специалисту';

  @override
  String get ordersStatusAccepted => 'Принят';

  @override
  String get ordersStatusStarted => 'Работа начата';

  @override
  String get ordersStatusInProgress => 'В работе';

  @override
  String get ordersStatusResultReady => 'Результат готов';

  @override
  String get ordersStatusQualityCheck => 'На проверке качества';

  @override
  String get ordersStatusDelivered => 'Передан';

  @override
  String get ordersStatusClientConfirmation => 'Ждёт вашего подтверждения';

  @override
  String get ordersStatusCompleted => 'Завершён';

  @override
  String get ordersStatusRated => 'Оценён';

  @override
  String get ordersStatusLost => 'Не состоялся';

  @override
  String get ordersStatusCancelled => 'Отменён';

  @override
  String get ordersStatusDeclined => 'Отклонён';

  @override
  String get ordersStatusResolutionRequired => 'Ожидает решения';

  @override
  String get ordersStatusReassigned => 'Передан другому специалисту';

  @override
  String get ordersResolutionTitle => 'Состояние заказа';

  @override
  String get ordersResolutionTitleChoose => 'Продолжаем работу по заказу';

  @override
  String get ordersResolutionTitleClosed => 'Заказ закрыт';

  @override
  String get ordersResolutionTitleReassign => 'Новый специалист';

  @override
  String get ordersResolutionTitleExpired => 'Срок выбора истёк';

  @override
  String get ordersResolutionLeadChoose =>
      'Выбранный специалист сейчас не может принять заказ. Выберите, как продолжить.';

  @override
  String get ordersResolutionLeadClosed =>
      'Этот заказ закрыл оператор Tezkor Himoya.';

  @override
  String get ordersResolutionLeadReassign =>
      'Заказ тот же, меняется только специалист.';

  @override
  String get ordersResolutionLeadWorking =>
      'Оператор Tezkor Himoya занимается вашим заказом. Новости появятся здесь.';

  @override
  String get ordersResolutionExpired =>
      'Срок выбора истёк. Оператор свяжется с вами.';

  @override
  String ordersResolutionDeadline(String time) {
    return 'Осталось на выбор: $time';
  }

  @override
  String get ordersResolutionFromOperator => 'От оператора Tezkor Himoya';

  @override
  String get ordersResolutionChooseLabel => 'Выберите, как продолжить';

  @override
  String get ordersResolutionChoiceReassign => 'Другой специалист';

  @override
  String get ordersResolutionChoiceTextReassign =>
      'Будет назначен другой подходящий специалист. Заказ, чат и документы сохранятся.';

  @override
  String get ordersResolutionChoiceMetaReassign =>
      'Прежние условия сохраняются';

  @override
  String get ordersResolutionConfirmReassign => 'Выбрать другого специалиста?';

  @override
  String get ordersResolutionConfirmTextReassign =>
      'Будет выбран наиболее подходящий специалист, кроме прежнего.';

  @override
  String get ordersResolutionSubmitReassign => 'Другой специалист';

  @override
  String get ordersResolutionBack => 'Назад';

  @override
  String get ordersResolutionNote => 'Комментарий';

  @override
  String get ordersResolutionNotePh => 'Что важно знать оператору';

  @override
  String get ordersResolutionError => 'Не удалось отправить выбор';

  @override
  String get ordersResolutionLost =>
      'Ответ не пришёл. Ваш выбор будет отправлен ещё раз без изменений.';

  @override
  String get ordersResolutionReassignSteps =>
      'Этапы назначения нового специалиста';

  @override
  String get ordersResolutionRstepChosen => 'Выбор принят';

  @override
  String get ordersResolutionRstepSearching => 'На рассмотрении';

  @override
  String ordersResolutionRstepFound(String name) {
    return 'Назначен: $name';
  }

  @override
  String get ordersResolutionRstepContinue => 'Работа продолжается';

  @override
  String get ordersResolutionReassignWait =>
      'Оператор Tezkor Himoya рассматривает ваш запрос. Как только будут новости, вы увидите их здесь и в уведомлении.';

  @override
  String get ordersResolutionReassignGoing =>
      'Назначен новый специалист. Заказ продолжается как обычно.';

  @override
  String get ordersResolutionClosedOrder => 'Заказ закрыт';

  @override
  String get ordersResolutionClosedChatRead => 'Чат только для чтения';

  @override
  String get ordersResolutionClosedChatOpen => 'История чата сохранена';

  @override
  String get ordersResolutionClosedChat => 'Чат закрыт';

  @override
  String get ordersResolutionClosedCalls => 'Звонки отключены';

  @override
  String get ordersResolutionClosedServices =>
      'Услуги по этому заказу остановлены';

  @override
  String get ordersDetailTitle => 'Заказ';

  @override
  String get ordersEmptyTitle => 'У вас пока нет заказов';

  @override
  String get ordersEmptyCta => 'Посмотреть услуги';

  @override
  String get ordersCase => 'ДЕЛО';

  @override
  String get ordersCaseAssigning => 'Назначается';

  @override
  String get ordersRowSpecialist => 'Специалист';

  @override
  String get ordersRowDetails => 'Детали заказа';

  @override
  String get ordersRowHistory => 'История заказа';

  @override
  String ordersCreatedAt(String date) {
    return 'Заказ оформлен: $date';
  }

  @override
  String get ordersHistoryCreated => 'Заказ оформлен';

  @override
  String get ordersHistoryStarted => 'Работа начата';

  @override
  String get ordersHistoryResultLater => 'Результат появится здесь';

  @override
  String get ordersRequestShort =>
      'Tezkor Himoya подберёт подходящего специалиста';

  @override
  String get ordersAwaitingShort => 'После принятия откроется чат';

  @override
  String get ordersChooseTitle => 'Как продолжим?';

  @override
  String get ordersChooseShort => 'Специалист не смог принять заказ';

  @override
  String get ordersChoose => 'Выбрать';

  @override
  String get ordersResolvingShort => 'Этим занимается оператор Tezkor Himoya';

  @override
  String get ordersStartWaitShort => 'Срок сдачи пойдёт с начала работы';

  @override
  String get ordersPausedShort =>
      'Когда работа продолжится, вы увидите это здесь';

  @override
  String ordersRateLeft(String time) {
    return 'Оценить · осталось $time';
  }

  @override
  String ordersDueDays(int n) {
    return '$n дн.';
  }

  @override
  String ordersDueHours(int n) {
    return '$n ч';
  }

  @override
  String ordersDueMinutes(int n) {
    return '$n мин';
  }

  @override
  String get ordersCancelProblemLead =>
      'Если вы передумали, заказ можно отменить.';

  @override
  String get ordersOptional => 'Необязательно';

  @override
  String get ordersReviewReasonHint => 'Подробно опишите, что случилось';

  @override
  String get ordersSpeedWithin15Min => 'В течение 15 минут';

  @override
  String get ordersSpeedWithin1Hour => 'В течение часа';

  @override
  String get ordersSpeedToday => 'Сегодня';

  @override
  String get ordersSpeedTomorrow => 'Завтра';

  @override
  String get ordersCallAudio => 'Аудиозвонок';

  @override
  String get ordersCallVideo => 'Видеозвонок';

  @override
  String get ordersCallAudioShort => 'Аудио';

  @override
  String get ordersCallVideoShort => 'Видео';

  @override
  String get ordersCallPeer => 'Специалист';

  @override
  String get ordersCallFailed =>
      'Не удалось начать звонок. Попробуйте ещё раз.';

  @override
  String get ordersCallUnavailable =>
      'По этому заказу пока нельзя позвонить. Напишите в чат, специалист ответит.';

  @override
  String get ordersCallEndCurrentTitle => 'Текущий звонок завершится';

  @override
  String get ordersCallEndCurrentText =>
      'Одновременно идёт только один звонок. Если позвонить специалисту, текущий разговор завершится.';

  @override
  String get ordersCallEndCurrentConfirm => 'Завершить и позвонить';

  @override
  String get ordersTimelineTitle => 'Ход работы';

  @override
  String get ordersBadgeChat => 'Защищённый чат';

  @override
  String get ordersTimelineEstimated => 'ориентировочно';

  @override
  String get ordersTimelineWaiting => 'Ожидается';

  @override
  String get ordersCallRound => 'Позвонить';

  @override
  String get ordersCallChoose => 'Как позвонить?';

  @override
  String get ordersReplacementKept =>
      'Ваш заказ не меняется, меняется только специалист.';

  @override
  String get ordersOutcomeNewTerms => 'Условия заказа обновлены.';

  @override
  String get organizationTitle => 'Организация';

  @override
  String get organizationListTitle => 'Моя организация';

  @override
  String get organizationLead =>
      'Управляйте адвокатской организацией и её участниками.';

  @override
  String get organizationCreate => 'Новая организация';

  @override
  String get organizationEmpty => 'Пока нет организации';

  @override
  String get organizationEmptyText =>
      'Создайте организацию, чтобы добавлять участников и сотрудников.';

  @override
  String get organizationName => 'Название';

  @override
  String get organizationNameRequired => 'Укажите название организации';

  @override
  String get organizationType => 'Тип';

  @override
  String get organizationTypeAdvocates => 'Адвокатская организация';

  @override
  String get organizationPhone => 'Телефон';

  @override
  String get organizationInn => 'ИНН';

  @override
  String get organizationRegion => 'Регион';

  @override
  String get organizationAddress => 'Адрес';

  @override
  String get organizationOptional => 'необязательно';

  @override
  String get organizationCreated => 'Организация создана';

  @override
  String get organizationCreateFailed => 'Организация не создана';

  @override
  String get organizationStatusPending => 'На проверке';

  @override
  String get organizationStatusVerified => 'Подтверждена';

  @override
  String get organizationStatusRejected => 'Отклонена';

  @override
  String get organizationStatusActive => 'Активна';

  @override
  String get organizationStatusInactive => 'Неактивна';

  @override
  String get organizationStatusSuspended => 'Приостановлена';

  @override
  String get organizationStatusOwner => 'Владелец';

  @override
  String get organizationStatusMember => 'Участник';

  @override
  String get organizationStatusAdmin => 'Администратор';

  @override
  String get organizationManage => 'Панель управления';

  @override
  String get organizationMembers => 'Участники';

  @override
  String organizationSumMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count участника',
      many: '$count участников',
      few: '$count участника',
      one: '$count участник',
    );
    return '$_temp0';
  }

  @override
  String organizationSumVerified(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count подтверждены',
      many: '$count подтверждены',
      few: '$count подтверждены',
      one: '$count подтверждён',
    );
    return '$_temp0';
  }

  @override
  String organizationSumOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активного заказа',
      many: '$count активных заказов',
      few: '$count активных заказа',
      one: '$count активный заказ',
    );
    return '$_temp0';
  }

  @override
  String organizationSumCases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дела',
      many: '$count дел',
      few: '$count дела',
      one: '$count дело',
    );
    return '$_temp0';
  }

  @override
  String organizationSumUrgent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count срочн.',
    );
    return '$_temp0';
  }

  @override
  String get organizationWorkload => 'Загрузка сотрудников';

  @override
  String get organizationMembersHint =>
      'Нажмите на участника, чтобы открыть его услуги и нагрузку.';

  @override
  String get organizationNoMembers => 'В организации пока нет участников.';

  @override
  String get organizationActiveTitle => 'Активные дела';

  @override
  String get organizationTabOrders => 'Заказы';

  @override
  String get organizationTabCases => 'Дела';

  @override
  String get organizationTabUrgent => 'Срочные';

  @override
  String get organizationNoWorks => 'В этом разделе нет активных дел.';

  @override
  String get organizationVerApproved => 'Проверен';

  @override
  String get organizationVerPending => 'Ожидает проверки';

  @override
  String get organizationVerRejected => 'Отклонён';

  @override
  String get organizationTypeAdvokat => 'Адвокат';

  @override
  String get organizationTypeYurist => 'Юрист';

  @override
  String get organizationUnrated => 'Пока без оценок';

  @override
  String organizationMemberLoad(int orders, int cases, int urgent) {
    return 'Заказы: $orders · дела: $cases · срочные: $urgent';
  }

  @override
  String get organizationKindOrder => 'Заказ';

  @override
  String get organizationKindCase => 'Дело';

  @override
  String get organizationKindUrgent => 'Срочный запрос';

  @override
  String get organizationKindDocument => 'Запрос документа';

  @override
  String get organizationWorkPending => 'Ожидает';

  @override
  String get organizationWorkInProgress => 'В работе';

  @override
  String get organizationWorkActive => 'Активен';

  @override
  String get organizationWorkCompleted => 'Завершён';

  @override
  String get organizationWorkCancelled => 'Отменён';

  @override
  String get organizationWorkClaimed => 'Взят';

  @override
  String get organizationWorkOpen => 'Открыт';

  @override
  String get organizationWorkUntitled => 'Дело';

  @override
  String get organizationDetailId => 'Номер';

  @override
  String get organizationDetailKind => 'Тип';

  @override
  String get organizationDetailStatus => 'Статус';

  @override
  String get organizationDetailMember => 'Ответственный';

  @override
  String get organizationDetailClient => 'Клиент';

  @override
  String get organizationDetailCreated => 'Создано';

  @override
  String get organizationDetailUpdated => 'Обновлено';

  @override
  String get organizationFilterMember => 'Сотрудник';

  @override
  String get organizationFilterStatus => 'Статус';

  @override
  String get organizationAllMembers => 'Все сотрудники';

  @override
  String get organizationAllStatuses => 'Все статусы';

  @override
  String organizationTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Всего: $count',
    );
    return '$_temp0';
  }

  @override
  String get organizationAddMember => 'Добавить участника';

  @override
  String get organizationAddSearch => 'Имя или телефон';

  @override
  String get organizationAddPickTitle => 'Кого добавить?';

  @override
  String get organizationAddChange => 'Выбрать другого';

  @override
  String get organizationAddRole => 'Должность';

  @override
  String get organizationAddRoleHint => 'Например, старший юрист';

  @override
  String get organizationAddDone => 'Участник добавлен';

  @override
  String get organizationAddFailed => 'Участник не добавлен';

  @override
  String get organizationAddEmpty => 'Никого не найдено';

  @override
  String get organizationAddPickRequired => 'Выберите, кого добавить';

  @override
  String get organizationAddDenied =>
      'Вы не можете добавлять участников в эту организацию.';

  @override
  String get organizationNotOwnerNote =>
      'Вы не владелец этой организации. Виден только список участников.';

  @override
  String get organizationMemberKicker => 'Участник организации';

  @override
  String get organizationTabServices => 'Услуги';

  @override
  String get organizationTabWorkload => 'Нагрузка';

  @override
  String get organizationMemberNotFound => 'Участник не найден';

  @override
  String get organizationMemberNotFoundText =>
      'Этого специалиста нет среди участников вашей организации.';

  @override
  String get organizationServicesLead =>
      'Вы управляете услугами участника: статус и удаление. Правила участник принимает сам.';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profilePhotoUpdated => 'Фото профиля обновлено.';

  @override
  String get profileNotSet => 'Не указано';

  @override
  String get profileLoadError => 'Не удалось загрузить профиль';

  @override
  String get profileMenuPersonal => 'Личные данные';

  @override
  String get profileMenuLanguage => 'Язык и тема';

  @override
  String get profileMenuOtpChannel => 'Коды подтверждения';

  @override
  String get profileMenuSessions => 'Активные сессии';

  @override
  String get profileMenuNotifications => 'Настройки уведомлений';

  @override
  String get profileMenuLegal => 'Правовые документы';

  @override
  String get profileMenuOrders => 'Мои заказы услуг';

  @override
  String get profileMenuDocumentRequests => 'Мои юридические документы';

  @override
  String get profileMenuUrgentRequests => 'Мои заявки на срочного адвоката';

  @override
  String get profileMenuReviews => 'Оценки и отзывы';

  @override
  String get profileTfaOff => 'Выключена';

  @override
  String get profileSignOut => 'Выйти';

  @override
  String get profileSignOutTitle => 'Выйти из аккаунта?';

  @override
  String get profileSignOutText =>
      'Чтобы войти снова, понадобятся номер телефона и пароль.';

  @override
  String get profileDataSoon => 'Пока недоступно';

  @override
  String get profileDataDownloadTitle => 'Скачать мои данные';

  @override
  String get profileEditTitle => 'Изменить профиль';

  @override
  String get profileName => 'Имя';

  @override
  String get profileNamePh => 'Ваше имя';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileEmailPh => 'you@email.com';

  @override
  String get profilePhone => 'Телефон';

  @override
  String get profilePhotoHint => 'JPG или PNG, до 512×512';

  @override
  String get profilePhotoRemove => 'Удалить фото';

  @override
  String get profilePhotoFailed =>
      'Не удалось прочитать фото. Выберите другое.';

  @override
  String get profileNameShort => 'Введите не менее 2 букв';

  @override
  String get profileEmailInvalid => 'Неверный email, например: name@mail.uz';

  @override
  String get profileSaved => 'Сохранено.';

  @override
  String get profileSaveFailed => 'Не удалось сохранить';

  @override
  String get profileLanguageSection => 'Язык приложения';

  @override
  String get profileThemeSection => 'Тема';

  @override
  String get profileThemeSystem => 'Как на устройстве';

  @override
  String get profileThemeLight => 'Светлая';

  @override
  String get profileThemeDark => 'Тёмная';

  @override
  String get profileTfaTitle => 'Двухфакторная защита (2FA)';

  @override
  String get profileTfaDesc =>
      'При каждом входе код приходит выбранным способом: Telegram-бот, SMS, Telegram Verification Codes или приложение-аутентификатор. Так аккаунт защищён надёжнее.';

  @override
  String get profileTfaEnabledBadge => 'Включена';

  @override
  String get profileTfaCurrentMethod => 'Текущий способ';

  @override
  String get profileTfaMethodTotp => 'Приложение-аутентификатор';

  @override
  String get profileTfaMethodTotpText =>
      'Код обновляется каждые 30 секунд в приложении Authenticator (Google/Microsoft Authenticator).';

  @override
  String get profileTfaMethodCode => 'Одноразовый код';

  @override
  String get profileTfaMethodCodeText =>
      'При каждом входе 6-значный код приходит способом, выбранным в разделе «Коды подтверждения».';

  @override
  String get profileTfaMandatory =>
      'Для вашей роли двухфакторная защита обязательна. Отключить её нельзя.';

  @override
  String get profileTfaMandatoryEnable =>
      'Для вашей роли двухфакторная защита обязательна. Включите её сейчас: через приложение-аутентификатор или одноразовый код.';

  @override
  String get profileTfaSwitchToTotp => 'Перейти на приложение-аутентификатор';

  @override
  String get profileTfaDisable => 'Отключить';

  @override
  String get profileTfaDisableTitle => 'Отключить 2FA?';

  @override
  String get profileTfaDisableText =>
      'При входе будет запрашиваться только пароль.';

  @override
  String get profileTfaEnabled => '2FA включена.';

  @override
  String get profileTfaDisabled => '2FA отключена.';

  @override
  String get profileTfaErrStart => 'Не удалось выполнить. Попробуйте снова.';

  @override
  String get profileTfaErrVerify =>
      'Неверный или просроченный код. Попробуйте снова.';

  @override
  String get profileTfaCodeLabel => 'Отправленный вам код';

  @override
  String get profileTfaTotpSetupTitle => 'Подключить Authenticator';

  @override
  String get profileTfaScanHint =>
      'Отсканируйте QR-код в Google Authenticator, Authy и т.п., затем введите 6-значный код.';

  @override
  String get profileTfaSecretLabel => 'Или введите ключ вручную';

  @override
  String get profileTfaTotpCodeLabel => '6-значный код из приложения';

  @override
  String get profileTfaOpenInApp => 'Открыть в приложении-аутентификаторе';

  @override
  String get profileTfaQrUnavailable =>
      'Не удалось показать QR-код. Введите ключ вручную или откройте его в приложении.';

  @override
  String get profileTfaVerify => 'Подтвердить';

  @override
  String profileOtpExpiresIn(String time) {
    return 'Код действует ещё $time';
  }

  @override
  String get profileOtpExpired => 'Срок кода истёк. Запросите новый.';

  @override
  String profileOtpBlockedFor(String time) {
    return 'Ввести код снова можно через $time.';
  }

  @override
  String get profileOtpResend => 'Отправить код повторно';

  @override
  String profileOtpResendIn(String time) {
    return 'Повторная отправка через $time';
  }

  @override
  String get profileOtpResent =>
      'Новый код отправлен. Предыдущий код больше не действует.';

  @override
  String get profileOtpResendError =>
      'Не удалось отправить код повторно. Попробуйте чуть позже.';

  @override
  String get profileOtpNewCode => 'Получить новый код';

  @override
  String get profileOtpChannelDesc =>
      'Выберите, как получать коды для входа, 2FA и важных действий. Новый способ включится только после того, как вы подтвердите код, пришедший этим способом.';

  @override
  String get profileOtpChannelCurrent => 'Текущий способ';

  @override
  String get profileOtpChannelChoose => 'Способы';

  @override
  String get profileOtpChannelCurrentBadge => 'Текущий';

  @override
  String get profileOtpChannelDefaultBadge => 'По умолчанию';

  @override
  String get profileOtpChannelPickOther =>
      'Чтобы изменить, выберите другой способ.';

  @override
  String get profileOtpChannelSend => 'Отправить код подтверждения';

  @override
  String get profileOtpChannelModalTitle => 'Подтвердите новый способ';

  @override
  String get profileOtpChannelCodeLabel => 'Код подтверждения';

  @override
  String get profileOtpChannelConfirm => 'Подтвердить';

  @override
  String get profileOtpChannelSuccessTitle => 'Способ изменён';

  @override
  String profileOtpChannelSuccess(String method) {
    return 'Теперь коды подтверждения будут приходить через «$method».';
  }

  @override
  String get profileOtpChannelIncorrect =>
      'Неверный или просроченный код. Попробуйте ещё раз.';

  @override
  String get profileOtpChannelNotFound =>
      'Этот запрос подтверждения не найден или уже использован. Запросите новый код.';

  @override
  String get profileOtpChannelInvalid =>
      'Этот способ выбрать нельзя. Выберите другой.';

  @override
  String get profileOtpChannelSessionExpired =>
      'Сессия истекла. Войдите снова.';

  @override
  String get profileOtpChannelError =>
      'Не удалось выполнить действие. Попробуйте ещё раз.';

  @override
  String get profileOtpChannelNoOther => 'Других способов пока нет.';

  @override
  String profileOtpChannelUnavailable(String method) {
    return 'Не удалось отправить код через «$method»: сервис временно недоступен. Выберите другой способ или повторите попытку чуть позже.';
  }

  @override
  String get profileOtpChannelOpenBot => 'Открыть Telegram-бот';

  @override
  String get profileOtpChannelMissing => 'Эта настройка пока недоступна.';

  @override
  String get profileOtpMethodTelegramBot => 'Telegram-бот Tezkor Himoya';

  @override
  String get profileOtpMethodTelegramBotDesc =>
      'Код придёт от Telegram-бота Tezkor Himoya Verification Codes.';

  @override
  String get profileOtpMethodSms => 'SMS';

  @override
  String get profileOtpMethodSmsDesc =>
      'Код придёт SMS-сообщением на этот номер телефона.';

  @override
  String get profileOtpMethodGateway => 'Telegram Verification Codes';

  @override
  String get profileOtpMethodGatewayDesc =>
      'Код придёт через официальный сервис подтверждения Telegram.';

  @override
  String get profileOtpSentTelegramBot =>
      'Код отправлен в Telegram-бот Tezkor Himoya. Откройте бот и введите полученный 6-значный код.';

  @override
  String profileOtpSentSms(String phone) {
    return 'Код отправлен SMS на номер $phone.';
  }

  @override
  String profileOtpSentGateway(String phone) {
    return 'Код отправлен на номер $phone через Telegram Verification Codes.';
  }

  @override
  String get profileSessionsEmpty => 'Активных сессий нет.';

  @override
  String get profileSessionDevice => 'Устройство';

  @override
  String get profileSessionThisDevice => 'Это устройство';

  @override
  String get profileSessionRevoke => 'Выйти';

  @override
  String get profileSessionRevokeTitle => 'Завершить сессию?';

  @override
  String get profileSessionRevokeText =>
      'Вход на этом устройстве будет закрыт.';

  @override
  String get profileSessionRevokeCurrentText =>
      'Это текущее устройство. После завершения вы выйдете из аккаунта.';

  @override
  String get profileSessionRevokeFailed => 'Не удалось завершить сессию';

  @override
  String get profileReviewsPendingTitle => 'Дела без оценки';

  @override
  String get profileReviewsPendingLead => 'Оцените завершённые дела.';

  @override
  String get profileReviewsRate => 'Оценить';

  @override
  String get profileReviewsMineTitle => 'Мои отзывы';

  @override
  String get profileReviewsEmpty =>
      'Нет дел для оценки. После завершения дела появятся здесь.';

  @override
  String get profileReviewsNoPending => 'Нет дел для оценки';

  @override
  String get profileReviewsNoMine => 'Оставленные отзывы будут здесь.';

  @override
  String get profileReviewsModalTitle => 'Оценить дело';

  @override
  String get profileReviewsRatingLabel => 'Ваша оценка';

  @override
  String get profileReviewsCommentLabel => 'Комментарий';

  @override
  String get profileReviewsCommentPh => 'Напишите о вашем опыте…';

  @override
  String get profileReviewsThanks => 'Спасибо за отзыв!';

  @override
  String get profileReviewsSendFailed => 'Не удалось отправить оценку';

  @override
  String get profileRating1 => 'Очень плохо';

  @override
  String get profileRating2 => 'Плохо';

  @override
  String get profileRating3 => 'Средне';

  @override
  String get profileRating4 => 'Хорошо';

  @override
  String get profileRating5 => 'Отлично';

  @override
  String profileRatingStar(int n) {
    return '$n из 5';
  }

  @override
  String profileAppVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get profilePhotoChange => 'Изменить фото';

  @override
  String get profilePhotoAdd => 'Добавить фото';

  @override
  String get profilePhoneHint =>
      'Номер телефона привязан к аккаунту. Его нельзя изменить.';

  @override
  String get profileSessionsHint =>
      'Если видите незнакомое устройство, сразу завершите его сессию.';

  @override
  String get profileTfaChooseMethod => 'Выберите способ';

  @override
  String get profileTfaRecommended => 'Рекомендуем';

  @override
  String get profileSecuritySignIn => 'Вход и устройства';

  @override
  String get profileSecurityEventsTitle => 'События безопасности';

  @override
  String get profileSecurityEventsLead =>
      'Здесь видны входы с нового устройства или IP и попытки кода.';

  @override
  String get profileSecurityEventsEmpty => 'Подозрительных событий нет';

  @override
  String get profileLogPrivate => 'Эти данные видите только вы.';

  @override
  String get profileLogLogin => 'Вход';

  @override
  String get profileLogLogout => 'Выход';

  @override
  String get profileLogSuspiciousLogin => 'Подозрительный вход (смена IP)';

  @override
  String get profileLogPasswordChanged => 'Пароль изменён';

  @override
  String get profileLogTwoFactorEnabled => '2FA включена';

  @override
  String get profileLogTwoFactorDisabled => '2FA отключена';

  @override
  String get profileLogNewDeviceLogin => 'Вход с нового устройства';

  @override
  String get profileLogNewIpLogin => 'Вход с нового IP-адреса';

  @override
  String get profileLogFailedLogin => 'Неудачная попытка входа';

  @override
  String get profileLogOtpFailed => 'Введён неверный код';

  @override
  String get profileLogSessionRevoked => 'Сеанс завершён';

  @override
  String get profileLogPasswordReset => 'Пароль восстановлен';

  @override
  String get profileLogTelegramLinked => 'Telegram подключён';

  @override
  String get profileLogOtpDeliveryChanged => 'Изменён способ получения кодов';

  @override
  String get profileDataDeleteButton => 'Удалить аккаунт';

  @override
  String get profileDataDeleteText =>
      'Посмотрите, что удаляется и что сохраняется, и отправьте запрос.';

  @override
  String get profileDeleteSheetTitle => 'Удалить аккаунт?';

  @override
  String get profileDeleteSheetLead =>
      'Запрос отправляется на странице сайта. О результате мы сообщим.';

  @override
  String get profileDeleteRemoved =>
      'Аккаунт закрывается. Имя, номер телефона, сообщения в чатах и файлы удаляются.';

  @override
  String get profileDeleteKept =>
      'Записи о заказах сохраняются по требованию закона.';

  @override
  String get profileDeleteActive =>
      'Если есть незавершённый заказ, мы поможем с ним.';

  @override
  String get profileDeleteFinal => 'Удалённый аккаунт восстановить нельзя.';

  @override
  String get profileDeleteContinue => 'Перейти к запросу';

  @override
  String get recordingsTitle => 'Записи встреч';

  @override
  String get recordingsMenu => 'Записи встреч';

  @override
  String get recordingsPrivacy =>
      'Записи хранятся только на этом телефоне. Они не загружаются в Tezkor Himoya и не попадают в резервные копии.';

  @override
  String get recordingsPrivacyKeep =>
      'При удалении приложения или смене телефона записи пропадут. Сохраните нужные через «Поделиться».';

  @override
  String get recordingsEmptyTitle => 'Записей пока нет';

  @override
  String get recordingsEmptyText =>
      'Во время звонка нажмите кнопку записи вверху.';

  @override
  String get recordingsRecovered => 'Восстановлена';

  @override
  String get recordingsRecoveredHint =>
      'Приложение закрылось во время записи. Последних секунд может не быть.';

  @override
  String recordingsConsentBy(String names) {
    return 'Согласие: $names';
  }

  @override
  String recordingsAllowedBy(String names) {
    return 'Разрешение: $names';
  }

  @override
  String recordingsNotified(String names) {
    return 'Уведомлены: $names';
  }

  @override
  String get recordingsPlay => 'Прослушать';

  @override
  String get recordingsShare => 'Поделиться';

  @override
  String get recordingsDelete => 'Удалить';

  @override
  String get recordingsDeleteTitle => 'Удалить запись?';

  @override
  String get recordingsDeleteLead =>
      'Она будет удалена с телефона без возможности восстановления.';

  @override
  String get recordingsDeleteFailed =>
      'Не удалось удалить. Попробуйте ещё раз.';

  @override
  String get recordingsDeleted => 'Запись удалена';

  @override
  String get recordingsNoApp =>
      'Нет приложения для этого файла. Откройте его через «Поделиться».';

  @override
  String get recordingsMissing => 'Файл записи не найден';

  @override
  String get recordingsShareFailed => 'Не удалось поделиться';

  @override
  String recordingsTotal(int count, String size) {
    return 'Всего: $count · $size';
  }

  @override
  String get recordingsUntitled => 'Встреча';

  @override
  String get recordingsToday => 'Сегодня';

  @override
  String get recordingsYesterday => 'Вчера';

  @override
  String get recordingsToFiles => 'Загрузить в «Мои файлы»';

  @override
  String get recordingsToFilesHint =>
      'Положите в папку клиента, там можно расшифровать';

  @override
  String get regionsTashkent => 'Город Ташкент';

  @override
  String get regionsAndijan => 'Андижанская область';

  @override
  String get regionsBukhara => 'Бухарская область';

  @override
  String get regionsFergana => 'Ферганская область';

  @override
  String get regionsJizzakh => 'Джизакская область';

  @override
  String get regionsNamangan => 'Наманганская область';

  @override
  String get regionsNavoi => 'Навоийская область';

  @override
  String get regionsKashkadarya => 'Кашкадарьинская область';

  @override
  String get regionsKarakalpakstan => 'Республика Каракалпакстан';

  @override
  String get regionsSamarkand => 'Самаркандская область';

  @override
  String get regionsSyrdarya => 'Сырдарьинская область';

  @override
  String get regionsSurkhandarya => 'Сурхандарьинская область';

  @override
  String get regionsTashkentRegion => 'Ташкентская область';

  @override
  String get regionsKhorezm => 'Хорезмская область';

  @override
  String get regionsShortTashkent => 'город Ташкент';

  @override
  String get regionsShortAndijan => 'Андижан';

  @override
  String get regionsShortBukhara => 'Бухара';

  @override
  String get regionsShortFergana => 'Фергана';

  @override
  String get regionsShortJizzakh => 'Джизак';

  @override
  String get regionsShortNamangan => 'Наманган';

  @override
  String get regionsShortNavoi => 'Навои';

  @override
  String get regionsShortKashkadarya => 'Кашкадарья';

  @override
  String get regionsShortKarakalpakstan => 'Республика Каракалпакстан';

  @override
  String get regionsShortSamarkand => 'Самарканд';

  @override
  String get regionsShortSyrdarya => 'Сырдарья';

  @override
  String get regionsShortSurkhandarya => 'Сурхандарья';

  @override
  String get regionsShortTashkentRegion => 'Ташкентская область';

  @override
  String get regionsShortKhorezm => 'Хорезм';

  @override
  String get scannerTooltip => 'Сканировать документ';

  @override
  String get scannerCameraTitle => 'Нет доступа к камере';

  @override
  String get scannerCameraLead =>
      'Чтобы сканировать документы, разрешите Tezkor Himoya доступ к камере в настройках телефона.';

  @override
  String get scannerCameraShort =>
      'Нет доступа к камере. Разрешите его в настройках телефона';

  @override
  String get scannerOpenSettings => 'Открыть настройки';

  @override
  String get scannerCameraRestricted =>
      'Камера на этом телефоне ограничена, поэтому сканировать нельзя';

  @override
  String get scannerUnavailable => 'На этом телефоне нет сканера документов';

  @override
  String get scannerNetwork =>
      'При первом запуске сканер загружается. Включите интернет и попробуйте снова';

  @override
  String get scannerFailed => 'Не удалось открыть сканер. Попробуйте снова.';

  @override
  String get scannerWriteFailed =>
      'Не удалось сохранить страницы. Проверьте свободное место на телефоне и попробуйте снова.';

  @override
  String get scannerImportFailed => 'Не удалось открыть фото';

  @override
  String scannerDropped(int max) {
    return 'В один документ можно добавить не больше $max страниц. Остальные не добавлены';
  }

  @override
  String get scannerReviewTitle => 'Новый скан';

  @override
  String scannerPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String get scannerNameLabel => 'Название документа';

  @override
  String scannerDefaultName(String date) {
    return 'Скан $date';
  }

  @override
  String get scannerAddPage => 'Добавить страницу';

  @override
  String get scannerAddCamera => 'Сканировать камерой';

  @override
  String get scannerAddCameraHint => 'Края найдутся и выровняются сами';

  @override
  String get scannerAddGallery => 'Из галереи';

  @override
  String get scannerAddGalleryHint => 'Документ на фото обрежется сам';

  @override
  String scannerLimit(int max) {
    return 'Не больше $max страниц в одном документе';
  }

  @override
  String get scannerWriting => 'Готовим страницы';

  @override
  String get scannerSavePdf => 'Сохранить PDF';

  @override
  String get scannerShare => 'Поделиться';

  @override
  String get scannerView => 'Просмотр';

  @override
  String get scannerSaved => 'Скан сохранён';

  @override
  String get scannerSavedAction => 'Мои сканы';

  @override
  String get scannerSaveFailed =>
      'Не удалось сохранить. Проверьте свободное место на телефоне и попробуйте снова.';

  @override
  String get scannerBuildFailed =>
      'Не удалось подготовить PDF. Попробуйте снова.';

  @override
  String scannerPageTitle(int n) {
    return 'Страница $n';
  }

  @override
  String scannerPageCounter(int page, int total) {
    return '$page / $total';
  }

  @override
  String get scannerPageRotate => 'Повернуть';

  @override
  String get scannerPageDelete => 'Удалить';

  @override
  String get scannerPageMoveEarlier => 'Переместить раньше';

  @override
  String get scannerPageMoveLater => 'Переместить позже';

  @override
  String get scannerPageActions => 'Действия со страницей';

  @override
  String scannerPageDeleted(int n) {
    return 'Страница $n удалена';
  }

  @override
  String get scannerUndo => 'Вернуть';

  @override
  String get scannerDiscardTitle => 'Не сохранять скан?';

  @override
  String get scannerDiscardLead =>
      'Отсканированные страницы будут удалены без возможности восстановления.';

  @override
  String get scannerDiscard => 'Выйти без сохранения';

  @override
  String get scannerKeep => 'Остаться';

  @override
  String get scannerEmptyReviewTitle => 'Страниц не осталось';

  @override
  String get scannerEmptyReviewText => 'Добавьте страницу или выйдите.';

  @override
  String get scannerListTitle => 'Мои сканы';

  @override
  String get scannerMenu => 'Мои сканы';

  @override
  String get scannerPrivacy =>
      'Сканы хранятся только на этом телефоне. Они не загружаются в Tezkor Himoya и не попадают в резервные копии.';

  @override
  String get scannerPrivacyKeep =>
      'Если удалить приложение или сменить телефон, сканы пропадут. Сохраните нужные через «Поделиться».';

  @override
  String get scannerEmptyTitle => 'Сканов пока нет';

  @override
  String get scannerEmptyText =>
      'Отсканируйте документ камерой. Края выровняются сами, и получится PDF.';

  @override
  String get scannerEmptyNoScanner =>
      'На этом телефоне нет сканера документов. Сохранённые сканы появятся здесь.';

  @override
  String get scannerNew => 'Сканировать документ';

  @override
  String get scannerRename => 'Изменить название';

  @override
  String get scannerRenameTitle => 'Название скана';

  @override
  String get scannerRenameEmpty => 'Введите название';

  @override
  String get scannerRenameFailed =>
      'Не удалось переименовать. Попробуйте снова.';

  @override
  String get scannerDeleteTitle => 'Удалить скан';

  @override
  String get scannerDeleteLead =>
      'Он будет полностью удалён с этого телефона без возможности восстановления.';

  @override
  String get scannerDeleted => 'Скан удалён';

  @override
  String get scannerDeleteFailed => 'Не удалось удалить. Попробуйте снова.';

  @override
  String get scannerMissing => 'Файл скана не найден';

  @override
  String get scannerOpenFailed => 'Не удалось открыть скан';

  @override
  String get scannerPdfSubtitle => 'Скан';

  @override
  String scannerTotal(int count, String size) {
    return 'Всего: $count · $size';
  }

  @override
  String get scannerToday => 'Сегодня';

  @override
  String get scannerYesterday => 'Вчера';

  @override
  String get scannerEditHint =>
      'Нажмите на страницу, чтобы её изменить. Чтобы поменять порядок, удерживайте и перетащите.';

  @override
  String get scannerToolCrop => 'Обрезать';

  @override
  String get scannerToolFilter => 'Фильтр';

  @override
  String get scannerToolText => 'Текст';

  @override
  String get scannerFilterOriginal => 'Оригинал';

  @override
  String get scannerFilterAuto => 'Авто';

  @override
  String get scannerFilterBright => 'Яркий';

  @override
  String get scannerFilterGray => 'Серый';

  @override
  String get scannerFilterBw => 'Ч/Б';

  @override
  String get scannerFilterAll => 'Ко всем';

  @override
  String get scannerFilterAllDone => 'Фильтр применён ко всем страницам';

  @override
  String get scannerCropTitle => 'Обрезка';

  @override
  String get scannerCropAuto => 'Авто';

  @override
  String get scannerCropFull => 'Целиком';

  @override
  String get scannerCropApply => 'Применить';

  @override
  String get scannerCropHint => 'Перетащите углы к краям документа';

  @override
  String get scannerCropInvalid =>
      'Углы стоят неправильно. Поставьте их на края документа';

  @override
  String get scannerCropArea => 'Область обрезки';

  @override
  String get scannerTextTitle => 'Текст страницы';

  @override
  String get scannerTextReading => 'Распознаём текст';

  @override
  String get scannerTextEmpty => 'На этой странице нет текста';

  @override
  String get scannerTextEmptyHint =>
      'Проверьте, что страница чёткая и не перевёрнута.';

  @override
  String get scannerTextFailed =>
      'Не удалось распознать текст. Попробуйте ещё раз.';

  @override
  String get scannerTextCopy => 'Копировать';

  @override
  String get scannerTextCopied => 'Текст скопирован';

  @override
  String get scannerTextNote =>
      'Проверьте текст. Некоторые буквы могут распознаться неверно.';

  @override
  String get scannerShareLead => 'Как отправить документ?';

  @override
  String get scannerSharePdf => 'PDF-файл';

  @override
  String scannerSharePdfHint(String size) {
    return 'Один файл · $size';
  }

  @override
  String get scannerShareImages => 'Изображения (JPG)';

  @override
  String scannerShareImagesHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count изображения',
      many: '$count изображений',
      few: '$count изображения',
      one: '$count изображение',
    );
    return '$_temp0';
  }

  @override
  String get scannerRenderFailed =>
      'Не удалось обработать страницу. Она осталась без изменений.';

  @override
  String get scannerExportFailed =>
      'Не удалось подготовить изображения. Попробуйте ещё раз.';

  @override
  String get scannerCaptureModesTitle => 'Что сканируем?';

  @override
  String get scannerCaptureModesLead =>
      'Выберите тип. Остальное приложение сделает само.';

  @override
  String get scannerCaptureModeDocument => 'Документ';

  @override
  String get scannerCaptureModeDocumentHint => 'Одна или несколько страниц';

  @override
  String get scannerCaptureModeIdCard => 'ID-карта';

  @override
  String get scannerCaptureModeIdCardHint => 'Обе стороны на одном листе A4';

  @override
  String get scannerCaptureModeBook => 'Книга';

  @override
  String get scannerCaptureModeBookHint => 'Разворот делится на две страницы';

  @override
  String get scannerCaptureModeText => 'Текст';

  @override
  String get scannerCaptureModeTextHint =>
      'Текст с фото можно копировать и править';

  @override
  String get scannerCaptureModeIdPhoto => 'Фото на документы';

  @override
  String get scannerCaptureModeIdPhotoHint => '3×4 и другие размеры, белый фон';

  @override
  String get scannerCaptureCamera => 'Камера';

  @override
  String get scannerCaptureGallery => 'Галерея';

  @override
  String get scannerCaptureRetake => 'Переснять';

  @override
  String get scannerCaptureAgain => 'Сканировать снова';

  @override
  String get scannerCaptureEmptyTitle => 'Страницы не получены';

  @override
  String get scannerCaptureEmptyText => 'Попробуйте отсканировать ещё раз.';

  @override
  String get scannerCaptureComposeFailed =>
      'Не удалось подготовить лист. Попробуйте ещё раз.';

  @override
  String get scannerCaptureIdHeadline => 'Снимите обе стороны';

  @override
  String get scannerCaptureIdLead =>
      'Обе стороны лягут на один лист A4 в настоящем размере.';

  @override
  String get scannerCaptureIdFront => 'Лицевая сторона';

  @override
  String get scannerCaptureIdBack => 'Обратная сторона';

  @override
  String get scannerCaptureIdFrontPrompt =>
      'Положите карту лицевой стороной вверх';

  @override
  String get scannerCaptureIdBackPrompt => 'Теперь переверните карту';

  @override
  String get scannerCaptureIdBackWait => 'Сначала снимите лицевую сторону';

  @override
  String get scannerCaptureIdFrontOnly =>
      'Без обратной стороны на лист ляжет только лицевая.';

  @override
  String get scannerCaptureBookLead =>
      'Передвиньте линию на сгиб между страницами.';

  @override
  String scannerCaptureBookCounter(int index, int count) {
    return '$index / $count';
  }

  @override
  String scannerCaptureBookSpread(int n) {
    return 'Разворот $n';
  }

  @override
  String get scannerCaptureBookLeft => 'Левая страница';

  @override
  String get scannerCaptureBookRight => 'Правая страница';

  @override
  String get scannerCaptureBookCenter => 'По центру';

  @override
  String get scannerCaptureBookSplit => 'Разделить на страницы';

  @override
  String scannerCaptureBookResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Получится $count страницы',
      many: 'Получится $count страниц',
      few: 'Получится $count страницы',
      one: 'Получится $count страница',
    );
    return '$_temp0';
  }

  @override
  String get scannerCaptureBookLine => 'Линия разделения';

  @override
  String get scannerCaptureBookLoading => 'Готовим развороты';

  @override
  String scannerCaptureTextProgress(int done, int total) {
    return 'Распознано $done из $total';
  }

  @override
  String scannerCaptureTextWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count слова',
      many: '$count слов',
      few: '$count слова',
      one: '$count слово',
    );
    return '$_temp0';
  }

  @override
  String get scannerCaptureTextSaveAll => 'Сохранить всё';

  @override
  String get scannerCaptureTextSaveHint =>
      'Страницы сохранятся в PDF в «Мои сканы».';

  @override
  String get scannerCaptureTextSaved => 'Сохранено';

  @override
  String get scannerCaptureTextFile => 'Отправить файлом';

  @override
  String get scannerCaptureTextFileLead => 'В каком формате отправить текст?';

  @override
  String get scannerCaptureTextWord => 'Документ Word';

  @override
  String get scannerCaptureTextWordHint => 'DOCX · можно редактировать';

  @override
  String get scannerCaptureTextTxt => 'Текстовый файл';

  @override
  String get scannerCaptureTextTxtHint => 'TXT · откроется в любом приложении';

  @override
  String get scannerCaptureTextFileFailed =>
      'Не удалось подготовить файл. Попробуйте ещё раз.';

  @override
  String get scannerCaptureTextPageFailed =>
      'Эту страницу не удалось распознать';

  @override
  String get scannerCaptureTextPageEmpty => 'На этой странице нет текста';

  @override
  String get scannerCaptureTextCopyPage => 'Копировать текст страницы';

  @override
  String get scannerCaptureTextUnavailable =>
      'На этом телефоне распознать текст нельзя';

  @override
  String get scannerCaptureTextModel =>
      'Для распознавания нужно загрузить модель. Включите интернет и попробуйте снова.';

  @override
  String get scannerCapturePhotoHeadline => 'Сделайте или выберите фото';

  @override
  String get scannerCapturePhotoLead =>
      'Смотрите прямо в камеру. Свет должен падать на лицо ровно.';

  @override
  String get scannerCapturePhotoTake => 'Сфотографировать';

  @override
  String get scannerCapturePhotoTakeHint => 'Откроется камера';

  @override
  String get scannerCapturePhotoPick => 'Выбрать из галереи';

  @override
  String get scannerCapturePhotoPickHint => 'Из готовых фото';

  @override
  String get scannerCapturePhotoPreparing => 'Готовим фото';

  @override
  String get scannerCapturePhotoNoPerson =>
      'На фото не найден человек. Выберите другое фото.';

  @override
  String get scannerCapturePhotoNoBackground =>
      'На этом телефоне фон не заменяется. Кадрирование и размер работают.';

  @override
  String get scannerCapturePhotoSize => 'Размер';

  @override
  String get scannerCapturePhotoBackground => 'Цвет фона';

  @override
  String get scannerCapturePhotoBgWhite => 'Белый';

  @override
  String get scannerCapturePhotoBgBlue => 'Голубой';

  @override
  String get scannerCapturePhotoBgGrey => 'Серый';

  @override
  String get scannerCapturePhotoSize3x4 => '3×4 см';

  @override
  String get scannerCapturePhotoSize35x45 => '3,5×4,5 см';

  @override
  String get scannerCapturePhotoSize5x5 => '5×5 см';

  @override
  String get scannerCapturePhotoSize4x6 => '4×6 см';

  @override
  String get scannerCapturePhotoSize3x4Hint => 'Для большинства документов';

  @override
  String get scannerCapturePhotoSize35x45Hint => 'Паспорт и виза';

  @override
  String get scannerCapturePhotoSize5x5Hint => 'Виза США, 2×2 дюйма';

  @override
  String get scannerCapturePhotoSize4x6Hint => 'Удостоверения и личное дело';

  @override
  String get scannerCapturePhotoGuide =>
      'Поместите голову в овал. Двигайте фото или увеличивайте двумя пальцами.';

  @override
  String get scannerCapturePhotoFit => 'Авто';

  @override
  String get scannerCapturePhotoChange => 'Другое фото';

  @override
  String get scannerCapturePhotoResultTitle => 'Фото готово';

  @override
  String get scannerCapturePhotoResultLead =>
      'Выберите одно фото или лист для печати.';

  @override
  String get scannerCapturePhotoSingle => 'Одно фото';

  @override
  String scannerCapturePhotoSingleHint(String size) {
    return 'JPG · $size';
  }

  @override
  String get scannerCapturePhotoSheetA4 => 'Лист A4';

  @override
  String get scannerCapturePhotoSheet10x15 => 'Фотобумага 10×15 см';

  @override
  String scannerCapturePhotoCopies(int count) {
    return '$count фото';
  }

  @override
  String get scannerCapturePhotoSaveScans => 'Сохранить в «Мои сканы»';

  @override
  String get scannerCapturePhotoFailed =>
      'Не удалось подготовить фото. Попробуйте ещё раз.';

  @override
  String get scannerCapturePhotoFrame => 'Рамка фото';

  @override
  String get scannerEditorTitle => 'Редактирование';

  @override
  String get scannerEditorTool => 'Правка';

  @override
  String get scannerEditorUndo => 'Отменить';

  @override
  String get scannerEditorRedo => 'Повторить';

  @override
  String get scannerEditorApply => 'Применить';

  @override
  String get scannerEditorDiscardTitle => 'Не сохранять правки?';

  @override
  String get scannerEditorDiscardLead => 'Неприменённые изменения пропадут.';

  @override
  String get scannerEditorSelect => 'Выбор';

  @override
  String get scannerEditorPen => 'Ручка';

  @override
  String get scannerEditorMarker => 'Маркер';

  @override
  String get scannerEditorErase => 'Ластик';

  @override
  String get scannerEditorRect => 'Рамка';

  @override
  String get scannerEditorArrow => 'Стрелка';

  @override
  String get scannerEditorText => 'Текст';

  @override
  String get scannerEditorSign => 'Подпись';

  @override
  String get scannerEditorWatermark => 'Водяной знак';

  @override
  String get scannerEditorAdjust => 'Настройка';

  @override
  String get scannerEditorBrightness => 'Яркость';

  @override
  String get scannerEditorContrast => 'Контраст';

  @override
  String get scannerEditorSelectHint =>
      'Нажмите на элемент, чтобы двигать, увеличить или удалить его.';

  @override
  String get scannerEditorSelectedHint =>
      'Двигайте пальцем. Двумя пальцами можно увеличить или повернуть.';

  @override
  String get scannerEditorTextTitle => 'Добавить текст';

  @override
  String get scannerEditorTextHint => 'Введите текст';

  @override
  String get scannerEditorAdd => 'Добавить';

  @override
  String get scannerEditorSignTitle => 'Поставить подпись';

  @override
  String get scannerEditorSignLead =>
      'Нарисуйте подпись пальцем. Она останется только на этом телефоне.';

  @override
  String get scannerEditorSignHere => 'Распишитесь здесь';

  @override
  String get scannerEditorClear => 'Очистить';

  @override
  String get scannerEditorPlace => 'Поставить';

  @override
  String get scannerEditorWatermarkHint => 'Например: КОПИЯ';

  @override
  String get scannerEditorWatermarkTiled => 'По всему листу';

  @override
  String get scannerEditorOpacity => 'Прозрачность';

  @override
  String get scannerEditorRemove => 'Убрать';

  @override
  String get scannerEditorStudioPages => 'Все страницы';

  @override
  String get scannerEditorStudioOcr => 'Распознать';

  @override
  String get scannerEditorStudioPreparing => 'Готовим снимок';

  @override
  String get scannerEditorCameraHint => 'Поместите документ в рамку';

  @override
  String get scannerEditorCameraCropping => 'Обрезаем документ';

  @override
  String get scannerEditorCameraFlash => 'Вспышка';

  @override
  String get scannerEditorCameraShoot => 'Сделать снимок';

  @override
  String get scannerEditorMarkDelete => 'Удалить элемент';

  @override
  String get scannerEditorMarkResize => 'Масштаб и поворот';

  @override
  String get scannerEditorMarkRotate => 'Повернуть';

  @override
  String get scannerEditorPageMenu => 'Действия со страницей';

  @override
  String get scannerEditorClearMarks => 'Убрать пометки';

  @override
  String get scannerEditorPageOnly => 'Только для этой страницы';

  @override
  String get scannerEditorSharpness => 'Чёткость';

  @override
  String get scannerEditorEnhancing => 'Улучшаем чёткость';

  @override
  String get scannerHubDocument => 'Документ';

  @override
  String get scannerHubDocumentLead => 'Края находятся и выравниваются сами';

  @override
  String get scannerHubIdCard => 'ID-карта';

  @override
  String get scannerHubIdCardLead =>
      'Обе стороны на одном листе в реальном размере';

  @override
  String get scannerHubBook => 'Книга';

  @override
  String get scannerHubBookLead => 'Разворот делится на две страницы';

  @override
  String get scannerHubText => 'Текст';

  @override
  String get scannerHubTextLead => 'Надписи на странице становятся текстом';

  @override
  String get scannerHubModesTitle => 'Что сканируем?';

  @override
  String get scannerHubModesHint =>
      'Удерживайте, чтобы выбрать тип сканирования';

  @override
  String get scannerHubSearch => 'Поиск по названию';

  @override
  String get scannerHubRecent => 'Недавние';

  @override
  String get scannerHubNoResults => 'Документов с таким названием нет';

  @override
  String get scannerHubTips =>
      'Положите документ на ровную поверхность при хорошем свете. Камера сама найдёт края. После сохранения PDF можно отправить.';

  @override
  String get screenPrivacyCapturedTitle => 'Идёт запись экрана';

  @override
  String get screenPrivacyCapturedText =>
      'Пока идёт запись или трансляция экрана, образец документа скрыт. Остановите её — и текст вернётся.';

  @override
  String get screenPrivacyScreenshot =>
      'Образец документа защищён, на снимке экрана его не видно.';

  @override
  String get screenPrivacyFailedTitle =>
      'Не удалось включить защищённый просмотр';

  @override
  String get screenPrivacyFailedText =>
      'Образец документа показывается только в защищённом режиме. Попробуйте ещё раз.';

  @override
  String get securityTitle => 'Безопасность';

  @override
  String get securityStatusBoth => 'Включены 2FA и блокировка приложения';

  @override
  String get securityStatusTfa => '2FA включена';

  @override
  String get securityStatusLock => 'Блокировка приложения включена';

  @override
  String get securityStatusOff => 'Защита не включена';

  @override
  String get securityLockGroup => 'Блокировка приложения';

  @override
  String get securityLockLead =>
      'Даже если телефон окажется в чужих руках, данные в приложении останутся закрытыми.';

  @override
  String get securityPinSwitch => 'Блокировка PIN-кодом';

  @override
  String get securityPinSwitchHint =>
      'При входе в приложение запрашивается 4-значный PIN-код';

  @override
  String get securityBioRowFace => 'Вход по Face ID';

  @override
  String get securityBioRowTouch => 'Вход по Touch ID';

  @override
  String get securityBioNameFace => 'Face ID';

  @override
  String get securityBioNameTouch => 'Touch ID';

  @override
  String get securityBioNameFinger => 'Вход по отпечатку';

  @override
  String get securityBioNameFaceUnlock => 'Вход по лицу';

  @override
  String get securityBioNameBoth => 'Вход по отпечатку или лицу';

  @override
  String get securityBioNameOther => 'Биометрический вход';

  @override
  String get securityBioHint => 'Без PIN-кода, за секунду';

  @override
  String get securityBioUnavailable =>
      'Не настроено на телефоне или нет разрешения';

  @override
  String get securityBioWeak =>
      'Биометрия на этом телефоне недостаточно надёжна';

  @override
  String get securityBioOpenSettings => 'Открыть настройки';

  @override
  String get securityAutoLock => 'Автоблокировка';

  @override
  String get securityAutoLockSheet =>
      'Когда блокировать после выхода из приложения?';

  @override
  String get securityAutoLockNow => 'Сразу';

  @override
  String get securityAutoLockNowHint => 'Как только вы выйдете из приложения';

  @override
  String securityAutoLockMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Через $n минуты',
      many: 'Через $n минут',
      few: 'Через $n минуты',
      one: 'Через $n минуту',
    );
    return '$_temp0';
  }

  @override
  String get securityChangePin => 'Сменить PIN-код';

  @override
  String get securityStoredNote =>
      'PIN-код хранится только на этом телефоне в защищённом виде. При выходе из аккаунта блокировка отключается.';

  @override
  String get securityLockOffDone => 'Блокировка приложения выключена';

  @override
  String get securityBioEnableFailed =>
      'Не удалось подтвердить. Попробуйте ещё раз';

  @override
  String get securitySaveFailed =>
      'Не удалось сохранить настройку. Попробуйте ещё раз';

  @override
  String get securityLoadFailed => 'Не удалось загрузить настройки блокировки';

  @override
  String get securityPinCreateTitle => 'Придумайте PIN-код';

  @override
  String get securityPinCreateText => '4 цифры, которые знаете только вы';

  @override
  String get securityPinRepeatTitle => 'Повторите PIN-код';

  @override
  String get securityPinRepeatText => 'Введите ещё раз, чтобы не ошибиться';

  @override
  String get securityPinMismatch => 'PIN-коды не совпали. Придумайте заново';

  @override
  String get securityPinWeak => 'Такой PIN-код легко угадать. Выберите другой';

  @override
  String get securityPinCurrentTitle => 'Введите текущий PIN-код';

  @override
  String get securityPinNewTitle => 'Придумайте новый PIN-код';

  @override
  String get securityPinOffTitle =>
      'Введите PIN-код, чтобы выключить блокировку';

  @override
  String get securityPinVerifyTitle => 'Введите PIN-код, чтобы продолжить';

  @override
  String get securityPinDoneTitle => 'Блокировка включена';

  @override
  String get securityPinDoneText =>
      'Теперь при входе в приложение будет запрашиваться PIN-код.';

  @override
  String get securityBioOfferText =>
      'В следующий раз можно войти мгновенно, без кода.';

  @override
  String get securityBioEnableFace => 'Включить Face ID';

  @override
  String get securityBioEnableTouch => 'Включить Touch ID';

  @override
  String get securityBioEnableOther => 'Включить биометрический вход';

  @override
  String get securityLater => 'Позже';

  @override
  String get securityPinChangedTitle => 'PIN-код изменён';

  @override
  String get securityPinChangedText => 'В следующий раз вводите новый PIN-код.';

  @override
  String get securityLockTitle => 'Введите PIN-код';

  @override
  String get securityLockA11y => 'Приложение заблокировано';

  @override
  String securityLockDigitsA11y(int count, int total) {
    return 'PIN-код: $count из $total';
  }

  @override
  String get securityLockVerifying => 'Проверяем';

  @override
  String get securityLockWrong => 'Неверный PIN-код';

  @override
  String securityLockWarnSignOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ещё $n ошибки — и вы выйдете из аккаунта',
      many: 'Ещё $n ошибок — и вы выйдете из аккаунта',
      few: 'Ещё $n ошибки — и вы выйдете из аккаунта',
      one: 'Последняя попытка: при ошибке вы выйдете из аккаунта',
    );
    return '$_temp0';
  }

  @override
  String get securityLockCooldown => 'Слишком много попыток. Подождите';

  @override
  String securityLockCooldownA11y(String time) {
    return 'Повторите через $time';
  }

  @override
  String get securityVerifyFailed => 'Не удалось проверить. Введите ещё раз';

  @override
  String get securityLockForgot => 'Забыли PIN-код?';

  @override
  String get securityForgotTitle => 'Сброс PIN-кода';

  @override
  String get securityForgotText =>
      'Вы выйдете из аккаунта и снова войдёте по номеру телефона и паролю. Блокировка отключится. Её можно снова включить в разделе «Безопасность».';

  @override
  String get securityForgotConfirm => 'Выйти и войти заново';

  @override
  String get securitySignedOutTitle => 'Выполнен выход из аккаунта';

  @override
  String securitySignedOutText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'PIN-код введён неверно $n раза',
      many: 'PIN-код введён неверно $n раз',
      few: 'PIN-код введён неверно $n раза',
      one: 'PIN-код введён неверно $n раз',
    );
    return '$_temp0. Чтобы защитить ваши данные, выполнен выход из аккаунта. Войдите снова по номеру телефона и паролю.';
  }

  @override
  String get securityGotIt => 'Понятно';

  @override
  String get securityReadErrorTitle => 'Не удалось проверить блокировку';

  @override
  String get securityReadErrorText =>
      'В целях безопасности выйдите из аккаунта и войдите снова.';

  @override
  String get securityBioFailed => 'Не удалось подтвердить. Введите PIN-код';

  @override
  String securityBioLocked(String method) {
    return '$method временно заблокирован. Введите PIN-код';
  }

  @override
  String securityBioGone(String method) {
    return '$method недоступен. Введите PIN-код';
  }

  @override
  String securityBioChanged(String method) {
    return 'Биометрические данные на телефоне изменились. В целях безопасности $method отключён. Введите PIN-код.';
  }

  @override
  String get securityBioReasonUnlock => 'Подтвердите, чтобы войти в приложение';

  @override
  String get securityBioReasonEnable =>
      'Подтвердите, чтобы включить биометрический вход';

  @override
  String get securityBioUsePin => 'Ввести PIN-код';

  @override
  String get securityLockIncomingCall =>
      'Входящий звонок. Разблокируйте, чтобы ответить';

  @override
  String get sellerCabinetRoleAdvocate => 'Адвокат';

  @override
  String get sellerCabinetRoleLawyer => 'Юрист';

  @override
  String get sellerCabinetPendingTitle =>
      'Аккаунт ожидает одобрения администратора';

  @override
  String sellerCabinetLimitedReason(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get sellerCabinetStatusTitle => 'Статус аккаунта';

  @override
  String get sellerCabinetStatusApproved => 'Подтверждён';

  @override
  String get sellerCabinetStatusUnknown => 'Статус неизвестен';

  @override
  String get sellerCabinetRegion => 'Регион';

  @override
  String get sellerCabinetOnboardingDoneLead =>
      'Все шаги заполнены. Профиль на проверке.';

  @override
  String get sellerCabinetOnboardingEmpty => 'Пока нет шагов для выполнения.';

  @override
  String get sellerCabinetStepProfile => 'Профиль';

  @override
  String get sellerCabinetStepDocuments => 'Документы';

  @override
  String get sellerCabinetStepServices => 'Услуги';

  @override
  String sellerCabinetStepN(int n) {
    return 'Шаг $n';
  }

  @override
  String get sellerCabinetStepDone => 'Выполнено';

  @override
  String get sellerCabinetStepRequired => 'Обязательно';

  @override
  String get sellerCabinetStepOptional => 'Необязательно';

  @override
  String get sellerCabinetStepFill => 'Заполнить';

  @override
  String get sellerCabinetDocUpload => 'Загрузить документ';

  @override
  String get sellerCabinetDocUploading => 'Загрузка…';

  @override
  String get sellerCabinetDocUploaded => 'Документ загружен.';

  @override
  String get sellerCabinetDocTooBig => 'Файл больше 15 МБ.';

  @override
  String get sellerCabinetDocType => 'Только PDF, JPG или PNG до 15 МБ.';

  @override
  String get sellerCabinetSubmit => 'Отправить на проверку';

  @override
  String get sellerCabinetSubmitted =>
      'Заявка отправлена модератору. Проверка в течение 24 часов.';

  @override
  String get sellerCabinetSubmitProcess => 'Отправляем заявку модератору.';

  @override
  String get sellerCabinetSubmitDoneTitle => 'Заявка отправлена';

  @override
  String get sellerCabinetSubmitDoneText =>
      'Её рассмотрят в течение 24 часов. После проверки откроются заказы.';

  @override
  String get sellerCabinetReviewDoneText =>
      'Оператор проверит. Результат появится на этой странице.';

  @override
  String get sellerCabinetLicDoneTitle => 'Удостоверение отправлено';

  @override
  String get sellerCabinetAchDoneTitle => 'Достижение отправлено';

  @override
  String get sellerCabinetSubmitIncomplete =>
      'Сначала завершите все обязательные шаги.';

  @override
  String get sellerCabinetIdentityWebOnly =>
      'Подтверждение личности (OneID/MyID) пока выполняется только на сайте.';

  @override
  String sellerCabinetMinutes(int n) {
    return '$n мин';
  }

  @override
  String get sellerCabinetNewOrders => 'Новые заказы';

  @override
  String get sellerCabinetNewOrdersEmpty => 'Сейчас нет заказов, ждущих ответа';

  @override
  String get sellerCabinetNewOrdersEmptyText =>
      'Новый заказ появится здесь. Время на ответ указано в его карточке.';

  @override
  String get sellerCabinetProfessionalTitle => 'Профессиональные данные';

  @override
  String get sellerCabinetVerifyTitle => 'Верификация';

  @override
  String get sellerCabinetVerifyLead =>
      'Запросите значок проверенного профиля.';

  @override
  String get sellerCabinetVerifyCta => 'Запросить верификацию';

  @override
  String get sellerCabinetVerifyRequested =>
      'Верификация запрошена. Мы проверим ваш профиль.';

  @override
  String get sellerCabinetLanguages => 'Языки';

  @override
  String get sellerCabinetLawyerYears => 'Опыт как юрист (лет)';

  @override
  String get sellerCabinetStatsError =>
      'Общее число дел не может быть меньше суммы полных и частичных выигрышей.';

  @override
  String get sellerCabinetAreasTitle => 'Профессиональные направления';

  @override
  String get sellerCabinetRegionHint => 'Выберите регион';

  @override
  String get sellerCabinetDistrict => 'Район / город';

  @override
  String get sellerCabinetDistrictHint => 'например, Юнусабад';

  @override
  String get sellerCabinetStructure => 'Адвокатская структура';

  @override
  String get sellerCabinetStructureHint => 'Выберите структуру';

  @override
  String get sellerCabinetStructureByuro => 'Адвокатское бюро';

  @override
  String get sellerCabinetStructureFirma => 'Адвокатская фирма';

  @override
  String get sellerCabinetStructureHayat => 'Коллегия адвокатов';

  @override
  String get sellerCabinetOrgName => 'Название структуры';

  @override
  String get sellerCabinetOrgNameHint => 'Название бюро / фирмы или адрес';

  @override
  String get sellerCabinetPreAdvocateYears => 'Опыт до адвокатуры (лет)';

  @override
  String get sellerCabinetPracticeStartedAt => 'Дата статуса адвоката';

  @override
  String get sellerCabinetEducationHint => 'Университет, степень';

  @override
  String get sellerCabinetBioHint =>
      'Например: член коллегии адвокатов г. Ташкента, 9 лет практики. Специализация — гражданские и семейные споры, наследство и имущество; представлял клиентов в суде более чем по 200 делам.';

  @override
  String get sellerCabinetFixErrors => 'Исправьте отмеченные поля.';

  @override
  String get sellerCabinetSaved => 'Профиль сохранён.';

  @override
  String get sellerCabinetRegionTashkent => 'город Ташкент';

  @override
  String get sellerCabinetRegionSamarkand => 'Самарканд';

  @override
  String get sellerCabinetRegionFergana => 'Фергана';

  @override
  String get sellerCabinetRegionBukhara => 'Бухара';

  @override
  String get sellerCabinetRegionNamangan => 'Наманган';

  @override
  String get sellerCabinetRegionAndijan => 'Андижан';

  @override
  String get sellerCabinetRegionKashkadarya => 'Кашкадарья';

  @override
  String get sellerCabinetRegionKhorezm => 'Хорезм';

  @override
  String get sellerCabinetRegionJizzakh => 'Джизак';

  @override
  String get sellerCabinetRegionNavoi => 'Навои';

  @override
  String get sellerCabinetRegionKarakalpakstan => 'Республика Каракалпакстан';

  @override
  String get sellerCabinetRegionSyrdarya => 'Сырдарья';

  @override
  String get sellerCabinetRegionSurkhandarya => 'Сурхандарья';

  @override
  String get sellerCabinetRegionTashkentRegion => 'Ташкентская область';

  @override
  String get sellerCabinetLangUz => 'Узбекский';

  @override
  String get sellerCabinetLangRu => 'Русский';

  @override
  String get sellerCabinetLangEn => 'Английский';

  @override
  String get sellerCabinetLangKaa => 'Каракалпакский';

  @override
  String get sellerCabinetLangTr => 'Турецкий';

  @override
  String get sellerCabinetLangAr => 'Арабский';

  @override
  String get sellerCabinetAreasSearch => 'Поиск направлений';

  @override
  String sellerCabinetAreasSelected(int n) {
    return 'Выбрано: $n';
  }

  @override
  String get sellerCabinetAreasAdvocateOnly => 'Только адвокаты';

  @override
  String get sellerCabinetServicesAdd => 'Добавить услугу';

  @override
  String get sellerCabinetServiceActive => 'Активна';

  @override
  String get sellerCabinetServicePaused => 'На паузе';

  @override
  String get sellerCabinetServiceInactive => 'Неактивна';

  @override
  String get sellerCabinetServiceStatusLabel => 'Статус услуги';

  @override
  String get sellerCabinetStatusSavedActive => 'Услуга активирована';

  @override
  String get sellerCabinetStatusSavedPaused => 'Услуга поставлена на паузу';

  @override
  String get sellerCabinetStatusSavedInactive => 'Услуга деактивирована';

  @override
  String get sellerCabinetServiceRemoved => 'Услуга удалена';

  @override
  String get sellerCabinetRemoveTitle => 'Удалить услугу';

  @override
  String sellerCabinetRemoveText(String title) {
    return '«$title» будет убрана из списка. Услуга в каталоге не удаляется, её можно добавить снова в любой момент.';
  }

  @override
  String get sellerCabinetErrAdvocateOnly =>
      'Эту услугу могут добавить только адвокаты.';

  @override
  String get sellerCabinetErrPendingAccount =>
      'Управление услугами откроется после подтверждения профиля администратором.';

  @override
  String get sellerCabinetErrNotFound =>
      'Услуга или специалист не найдены. Список обновлён.';

  @override
  String get sellerCabinetServicesPendingAction => 'Пройти проверку';

  @override
  String get sellerCabinetWorkDays => 'Рабочие дни и время';

  @override
  String get sellerCabinetDayMon => 'Понедельник';

  @override
  String get sellerCabinetDayTue => 'Вторник';

  @override
  String get sellerCabinetDayWed => 'Среда';

  @override
  String get sellerCabinetDayThu => 'Четверг';

  @override
  String get sellerCabinetDayFri => 'Пятница';

  @override
  String get sellerCabinetDaySat => 'Суббота';

  @override
  String get sellerCabinetDaySun => 'Воскресенье';

  @override
  String get sellerCabinetDayOff => 'Выходной';

  @override
  String get sellerCabinetDeadlinesTitle => 'Сроки ответа';

  @override
  String get sellerCabinetDeadlineRange => 'Введите от 1 до 1440 минут.';

  @override
  String get sellerCabinetAvailabilitySaved => 'Рабочее время сохранено.';

  @override
  String get sellerCabinetPracticeLead =>
      'Ваш адвокатский стаж считается от даты статуса в удостоверении, без периодов приостановления. Расчёт ведёт только система Tezkor Himoya.';

  @override
  String get sellerCabinetPracticeNotSubmitted => 'Удостоверение не отправлено';

  @override
  String get sellerCabinetPracticePending => 'На проверке Tezkor Himoya';

  @override
  String get sellerCabinetPracticeApproved => 'Подтверждено';

  @override
  String get sellerCabinetPracticeRejected => 'Отклонено';

  @override
  String get sellerCabinetPracticeChanges => 'Нужна доработка';

  @override
  String get sellerCabinetVerifiedAt => 'Дата подтверждения';

  @override
  String get sellerCabinetLicCertificateNumber => 'Номер удостоверения';

  @override
  String get sellerCabinetLicIssuingAuthority => 'Выдавший орган';

  @override
  String get sellerCabinetLicHolderName => 'ФИО владельца';

  @override
  String get sellerCabinetLicLicenseNumber => 'Номер лицензии';

  @override
  String get sellerCabinetPracticeReupload => 'Отправить новое удостоверение';

  @override
  String get sellerCabinetPracticeUpload => 'Загрузить удостоверение';

  @override
  String get sellerCabinetPracticeResubmit => 'Отправить снова';

  @override
  String get sellerCabinetPracticeOnlyBackend =>
      'Стаж и даты нельзя изменить в настройках профиля. Они меняются только по подтверждённому удостоверению.';

  @override
  String get sellerCabinetSuspensions => 'Периоды приостановления';

  @override
  String get sellerCabinetSuspOpen => 'по сей день';

  @override
  String sellerCabinetDaysN(int n) {
    return '$n дн.';
  }

  @override
  String get sellerCabinetLegalBasis => 'Правовое основание';

  @override
  String get sellerCabinetSuspExcluded =>
      'Периоды приостановления не входят в стаж.';

  @override
  String get sellerCabinetAdvocateOnly =>
      'Этот раздел — только для аккаунта адвоката.';

  @override
  String get sellerCabinetLicFlowTitle => 'Удостоверение адвоката';

  @override
  String get sellerCabinetLicFlowNote =>
      'Программа прочитает документ и предложит значения. Проверьте их и при необходимости исправьте.';

  @override
  String get sellerCabinetLicSecFile => 'Файл удостоверения';

  @override
  String get sellerCabinetLicSecFileHint =>
      'Чёткий скан или фото удостоверения.';

  @override
  String get sellerCabinetLicSecData => 'Данные удостоверения';

  @override
  String get sellerCabinetLicSecDataWait =>
      'Дождитесь, пока программа прочитает…';

  @override
  String get sellerCabinetLicSecDataHint => 'Введите так, как в удостоверении.';

  @override
  String get sellerCabinetPickFile => 'Выберите файл';

  @override
  String get sellerCabinetReplaceFile => 'Выбрать другой файл';

  @override
  String sellerCabinetUploadingPct(int n) {
    return 'Загрузка… $n%';
  }

  @override
  String get sellerCabinetEvProcessing => 'Программа читает…';

  @override
  String get sellerCabinetEvAnalyzed => 'Прочитано. Проверьте значения';

  @override
  String get sellerCabinetEvManual =>
      'Программа не смогла прочитать. Введите значения сами';

  @override
  String get sellerCabinetEvUploaded => 'Загружено';

  @override
  String get sellerCabinetAiSuggestion => 'Предложение ИИ, проверьте';

  @override
  String get sellerCabinetOptional => 'необязательно';

  @override
  String get sellerCabinetLicIssueEvidence =>
      'Сначала загрузите файл удостоверения.';

  @override
  String get sellerCabinetLicIssueProcessing =>
      'Дождитесь, пока программа прочитает удостоверение.';

  @override
  String get sellerCabinetLicIssueHolder => 'Введите ФИО владельца.';

  @override
  String get sellerCabinetLicIssueCertificate => 'Введите номер удостоверения.';

  @override
  String get sellerCabinetLicIssueAuthority => 'Введите выдавший орган.';

  @override
  String get sellerCabinetLicIssueDate =>
      'Выберите дату статуса (не в будущем).';

  @override
  String get sellerCabinetLicErrFutureDate =>
      'Дата статуса не может быть в будущем.';

  @override
  String get sellerCabinetLicErrEvidenceInvalid =>
      'Файл удостоверения недействителен. Загрузите другой.';

  @override
  String get sellerCabinetLicErrAiPending => 'Программа ещё читает. Подождите.';

  @override
  String get sellerCabinetLicErrVerificationPending =>
      'Одно ваше удостоверение уже на проверке. Дождитесь результата.';

  @override
  String get sellerCabinetLicSent => 'Удостоверение отправлено на проверку.';

  @override
  String get sellerCabinetSendToReview => 'Отправить на проверку';

  @override
  String get sellerCabinetFileTooBig => 'Файл слишком большой.';

  @override
  String sellerCabinetFileTooBigMb(String mb) {
    return 'Файл слишком большой. Допустимо до $mb МБ.';
  }

  @override
  String get sellerCabinetFileTypeBad => 'Такой тип файла не принимается.';

  @override
  String get sellerCabinetAchLead =>
      'Добавьте положительный результат на стадии дела вместе с документом-основанием.';

  @override
  String get sellerCabinetAchAdd => 'Добавить достижение';

  @override
  String get sellerCabinetAchAddTitle => 'Новое достижение';

  @override
  String get sellerCabinetAchEditTitle => 'Новая версия достижения';

  @override
  String get sellerCabinetAchSent => 'Достижение отправлено на проверку.';

  @override
  String get sellerCabinetAchAdvocateOnly =>
      'Этот раздел — только для аккаунта адвоката. Войдя как адвокат, вы добавите достижения здесь.';

  @override
  String get sellerCabinetAchEmptyTitle => 'Достижений пока нет';

  @override
  String get sellerCabinetAchEmptyText =>
      'Добавьте результат на стадии доследственной проверки, дознания, предварительного следствия или суда. После проверки он появится в профиле.';

  @override
  String get sellerCabinetAchEmptyFiltered => 'Нет достижений с этим статусом';

  @override
  String get sellerCabinetSumApproved => 'Подтверждено';

  @override
  String get sellerCabinetSumPending => 'На проверке';

  @override
  String get sellerCabinetSumTotal => 'Всего';

  @override
  String get sellerCabinetAchStatusAi => 'Документы проверяются программой';

  @override
  String get sellerCabinetAchStatusPending => 'На проверке Tezkor Himoya';

  @override
  String get sellerCabinetAchStatusApproved => 'Подтверждено';

  @override
  String get sellerCabinetAchStatusChanges => 'Нужна доработка';

  @override
  String get sellerCabinetAchStatusRejected => 'Отклонено';

  @override
  String get sellerCabinetAchStatusSuperseded => 'Заменено новой версией';

  @override
  String get sellerCabinetAchPendingKeeps =>
      'Пока новая версия на проверке, в профиле остаётся прежняя подтверждённая.';

  @override
  String get sellerCabinetAchRevise => 'Создать новую версию';

  @override
  String get sellerCabinetAchNoCategory => 'Категория не указана';

  @override
  String get sellerCabinetAchAiManual =>
      'Программный анализ не выполнен. Оператор проверит вручную.';

  @override
  String get sellerCabinetAchIntroTitle => 'Что считается достижением?';

  @override
  String get sellerCabinetAchIntroText =>
      'Полный или частичный положительный результат на доследственной проверке, дознании, предварительном следствии или в суде: иск удовлетворён, обвинение или наказание смягчено, вынесен оправдательный приговор и т. п.';

  @override
  String get sellerCabinetAchStage => 'Стадия дела';

  @override
  String get sellerCabinetAchResult => 'Результат';

  @override
  String get sellerCabinetAchCategory => 'Категория услуг';

  @override
  String get sellerCabinetPickCategory => 'Выберите категорию';

  @override
  String get sellerCabinetAchDate => 'Дата результата';

  @override
  String get sellerCabinetAchDescription =>
      'Опишите, в чём именно, в каком вопросе и при каких обстоятельствах вы добились результата';

  @override
  String get sellerCabinetAchDescriptionHint =>
      'Например: в апелляции обвинение переквалифицировано на более мягкую статью, наказание назначено условно.';

  @override
  String get sellerCabinetAchNoPii =>
      'Не указывайте имя клиента, телефон, адрес и номер дела.';

  @override
  String get sellerCabinetAchProof => 'Документ-основание';

  @override
  String get sellerCabinetAchProofRule =>
      'Результат должен быть отражён в решении государственного органа или в судебном документе. Иначе достижение не засчитывается.';

  @override
  String get sellerCabinetAchPrivateNote =>
      'Документы конфиденциальны: их видите только вы и проверяющий Tezkor Himoya.';

  @override
  String get sellerCabinetAchOwnerWarning =>
      'Загрузка поддельных или искусственно созданных документов может повлечь негативные последствия. Tezkor Himoya тщательно проверяет подлинность документов и то, не созданы ли они с помощью искусственного интеллекта, мощными программными средствами.';

  @override
  String get sellerCabinetAchIssueStage => 'Выберите стадию дела.';

  @override
  String get sellerCabinetAchIssueResult => 'Выберите степень результата.';

  @override
  String get sellerCabinetAchIssueCategory => 'Выберите категорию.';

  @override
  String get sellerCabinetAchIssueDate => 'Выберите дату (не в будущем).';

  @override
  String sellerCabinetAchIssueDescription(int max, int min) {
    return 'Описание — от $min до $max символов.';
  }

  @override
  String get sellerCabinetAchIssueUploading => 'Дождитесь загрузки файлов.';

  @override
  String get sellerCabinetAchIssueFileErrors =>
      'Загрузите заново или удалите файлы с ошибкой.';

  @override
  String sellerCabinetAchIssueFiles(int n) {
    return 'Загрузите хотя бы $n файл(а) доказательств.';
  }

  @override
  String sellerCabinetAchIssueTooMany(int max) {
    return 'Не больше $max файлов.';
  }

  @override
  String get sellerCabinetAchErrFutureDate => 'Дата не может быть в будущем.';

  @override
  String get sellerCabinetAchErrCategory =>
      'Эта категория неактивна. Выберите другую.';

  @override
  String get sellerCabinetAchErrEvidenceRequired =>
      'Нужен хотя бы один файл доказательства.';

  @override
  String get sellerCabinetAchErrEvidenceInvalid =>
      'Один из файлов недействителен. Удалите его и загрузите заново.';

  @override
  String get sellerCabinetAchErrRevisionPending =>
      'Другая версия этого достижения уже на проверке.';

  @override
  String get sellerCabinetAchErrNotFound =>
      'Достижение не найдено. Список обновлён.';

  @override
  String sellerCabinetAchTooManyFiles(int n) {
    return 'Можно загрузить не больше $n файлов.';
  }

  @override
  String sellerCabinetUpToMb(String mb) {
    return 'каждый до $mb МБ';
  }

  @override
  String get sellerCabinetFlowEvidence => 'Документ';

  @override
  String get sellerCabinetFlowSubmission => 'Отправлено';

  @override
  String get sellerCabinetFlowAi => 'Анализ программы';

  @override
  String get sellerCabinetFlowOperator => 'Оператор';

  @override
  String get sellerCabinetFlowPublic => 'В профиле';

  @override
  String get sellerCabinetExpLead =>
      'Добавляйте каждое место работы отдельно. Каждое изменение проверяет Tezkor Himoya.';

  @override
  String get sellerCabinetExpAdd => 'Добавить опыт';

  @override
  String get sellerCabinetExpAddTitle => 'Новый опыт';

  @override
  String get sellerCabinetExpEditTitle => 'Изменить опыт';

  @override
  String get sellerCabinetExpEditNote => 'Правка уйдёт на новую проверку.';

  @override
  String get sellerCabinetExpVerifyNote =>
      'Ваш опыт будет проверен Tezkor Himoya.';

  @override
  String get sellerCabinetExpEmptyTitle => 'Опыт ещё не добавлен';

  @override
  String get sellerCabinetExpEmptyText =>
      'Добавьте опыт по каждому направлению. Подтверждённый опыт повышает ваш рейтинг.';

  @override
  String get sellerCabinetExpStatusApproved => 'Подтверждён';

  @override
  String get sellerCabinetExpStatusPending => 'На проверке';

  @override
  String get sellerCabinetExpStatusRejected => 'Отклонён';

  @override
  String get sellerCabinetExpStatusChanges => 'Нужна доработка';

  @override
  String get sellerCabinetExpStatusCancelled => 'Отменено';

  @override
  String get sellerCabinetExpStatusSuperseded => 'Заменено';

  @override
  String sellerCabinetExpApprovedYears(String n) {
    return 'Подтверждён · лет: $n';
  }

  @override
  String get sellerCabinetHistoryOpen => 'История';

  @override
  String get sellerCabinetHistoryTitle => 'История записи';

  @override
  String get sellerCabinetHistoryVersions => 'Версии';

  @override
  String get sellerCabinetHistoryDecisions => 'Решения оператора';

  @override
  String get sellerCabinetHistoryNoVersions => 'Версий пока нет.';

  @override
  String get sellerCabinetHistoryNoDecisions => 'Решений пока нет.';

  @override
  String get sellerCabinetHistoryApproved => 'Подтверждено';

  @override
  String get sellerCabinetHistoryRejected => 'Отклонено';

  @override
  String get sellerCabinetHistoryChanges => 'Нужна доработка';

  @override
  String get sellerCabinetHistoryDecision => 'Решение';

  @override
  String sellerCabinetVersionN(String n) {
    return 'Версия $n';
  }

  @override
  String get sellerCabinetExpNow => 'по настоящее время';

  @override
  String get sellerCabinetExpPendingKeeps =>
      'Новая правка на проверке; до подтверждения действуют прежние подтверждённые данные.';

  @override
  String get sellerCabinetExpCancelPending => 'Отменить проверку';

  @override
  String get sellerCabinetExpCancelled => 'Правка на проверке отменена.';

  @override
  String get sellerCabinetExpFixAndResend => 'Исправить и отправить снова';

  @override
  String get sellerCabinetExpCategory => 'Категория';

  @override
  String get sellerCabinetCategoryLocked =>
      'При правке категорию изменить нельзя.';

  @override
  String get sellerCabinetSubcategory => 'Направление (необязательно)';

  @override
  String get sellerCabinetAnySubcategory => 'Вся категория';

  @override
  String get sellerCabinetWorkplace => 'Место работы';

  @override
  String get sellerCabinetWorkplaceHint =>
      'Например: адвокатское бюро «Адолат»';

  @override
  String sellerCabinetPositionN(int n) {
    return 'Должность $n';
  }

  @override
  String get sellerCabinetPosition => 'Должность';

  @override
  String get sellerCabinetPositionHint => 'Например: адвокат';

  @override
  String get sellerCabinetStartedAt => 'Дата начала';

  @override
  String get sellerCabinetEndedAt => 'Дата окончания';

  @override
  String get sellerCabinetIsCurrent => 'Работаю здесь сейчас';

  @override
  String get sellerCabinetDuties => 'Обязанности';

  @override
  String get sellerCabinetDutiesHint => 'Чем вы занимались на этой должности';

  @override
  String get sellerCabinetAddPosition => 'Добавить должность';

  @override
  String get sellerCabinetExpDescription => 'Описание опыта';

  @override
  String get sellerCabinetExpDescriptionHint =>
      'Например: с 2018 года веду семейные споры в адвокатском бюро «Адолат». Представлял клиентов в первой инстанции и апелляции по делам о разводе, взыскании алиментов и разделе имущества.';

  @override
  String get sellerCabinetEvidenceTitle => 'Подтверждающие файлы';

  @override
  String get sellerCabinetEvidenceHint =>
      'PDF, JPG, PNG, WEBP, DOC, DOCX · до 20 МБ';

  @override
  String sellerCabinetExpFileType(String name) {
    return 'Файл «$name» не принимается. Загрузите PDF, DOC, DOCX, JPG, PNG или WEBP.';
  }

  @override
  String sellerCabinetExpFileBig(String name) {
    return '«$name» больше 20 МБ.';
  }

  @override
  String get sellerCabinetExpIssueWorkplace => 'Укажите место работы';

  @override
  String get sellerCabinetExpIssuePosition => 'Укажите должность';

  @override
  String get sellerCabinetExpIssueStarted =>
      'Укажите дату начала (не в будущем)';

  @override
  String get sellerCabinetExpIssueEnded =>
      'Дата окончания — после начала и не позже сегодня';

  @override
  String sellerCabinetExpIssueDescription(int n) {
    return 'Описание — не меньше $n символов';
  }

  @override
  String get sellerCabinetExpErrCategory =>
      'Эту категорию нельзя выбрать. Выберите другую.';

  @override
  String get sellerCabinetExpErrSubcategory =>
      'Эту подкатегорию нельзя выбрать. Выберите подкатегорию заново.';

  @override
  String get sellerCabinetExpErrRevisionPending =>
      'Правка этого опыта уже на проверке';

  @override
  String get sellerCabinetExpErrPositions => 'Укажите хотя бы одну должность.';

  @override
  String get sellerCabinetExpErrKindMismatch =>
      'Эта правка не подходит к типу записи об опыте. Обновите страницу и попробуйте снова.';

  @override
  String get sellerCabinetExpErrEvidenceNotFound =>
      'Файл не найден. Загрузите его заново.';

  @override
  String get sellerCabinetExpErrCategoryRequired => 'Выберите категорию.';

  @override
  String get sellerCabinetExpSent => 'Отправлено на проверку.';

  @override
  String get sellerCabinetExpNoCategory => 'Категория';

  @override
  String get sellerCabinetExpTabCategory => 'В адвокатуре';

  @override
  String get sellerCabinetExpTabPre => 'До адвокатуры';

  @override
  String get sellerCabinetPreLead =>
      'Места работы до получения статуса адвоката: каждая организация — отдельная запись с несколькими должностями. Не входит в адвокатский стаж и не смешивается с опытом по категориям.';

  @override
  String get sellerCabinetPreAdd => 'Добавить организацию';

  @override
  String get sellerCabinetPreAddTitle => 'Место работы до адвокатуры';

  @override
  String get sellerCabinetPreEditTitle => 'Изменить место работы';

  @override
  String get sellerCabinetPreEmptyTitle => 'Мест работы пока нет';

  @override
  String get sellerCabinetPreEmptyText =>
      'Добавьте должности в госоргане или частной компании. Подходит и то и другое, Tezkor Himoya их проверит.';

  @override
  String get sellerCabinetPreVerifyNote =>
      'Запись проверяет Tezkor Himoya; документы не публикуются.';

  @override
  String get sellerCabinetPreWorkplace => 'Название организации';

  @override
  String get sellerCabinetPreWorkplaceHint =>
      'Например: Прокуратура г. Ташкента или ООО «Artel»';

  @override
  String get sellerCabinetPreOrg => 'Организация';

  @override
  String get sellerCabinetPaFamily => 'Семья и брак';

  @override
  String get sellerCabinetPaFamilyDivorce => 'Расторжение брака';

  @override
  String get sellerCabinetPaFamilyAlimony => 'Взыскание алиментов';

  @override
  String get sellerCabinetPaFamilyAlimonyChange =>
      'Изменение размера алиментов';

  @override
  String get sellerCabinetPaFamilyChildResidence =>
      'Определение места жительства ребёнка';

  @override
  String get sellerCabinetPaFamilyParentalRights =>
      'Установление родительских прав';

  @override
  String get sellerCabinetPaFamilyParentalRightsDeprivation =>
      'Лишение родительских прав';

  @override
  String get sellerCabinetPaFamilyParentalRightsRestoration =>
      'Восстановление родительских прав';

  @override
  String get sellerCabinetPaFamilyChildVisitation =>
      'Определение порядка общения с ребёнком';

  @override
  String get sellerCabinetPaFamilyMarriageContract => 'Брачный договор';

  @override
  String get sellerCabinetPaFamilyPropertyDivision =>
      'Раздел имущества супругов';

  @override
  String get sellerCabinetPaFamilyPaternity => 'Установление отцовства';

  @override
  String get sellerCabinetPaRealestate => 'Жильё и недвижимость';

  @override
  String get sellerCabinetPaRealestatePurchaseDueDiligence =>
      'Юридическая проверка при покупке/продаже жилья';

  @override
  String get sellerCabinetPaRealestateDocumentReview =>
      'Проверка документов на недвижимость';

  @override
  String get sellerCabinetPaRealestateOwnershipRecognition =>
      'Признание права собственности на жильё';

  @override
  String get sellerCabinetPaRealestateHousingDisputes => 'Жилищные споры';

  @override
  String get sellerCabinetPaRealestateEviction => 'Выселение';

  @override
  String get sellerCabinetPaRealestateMoveIn => 'Вселение';

  @override
  String get sellerCabinetPaRealestateLeaseContract => 'Договор аренды';

  @override
  String get sellerCabinetPaRealestateLeaseDisputes => 'Споры по аренде';

  @override
  String get sellerCabinetPaRealestateLandPlot =>
      'Вопросы, связанные с земельным участком';

  @override
  String get sellerCabinetPaRealestateConstruction =>
      'Правовые вопросы строительства';

  @override
  String get sellerCabinetPaRealestateInherited => 'Недвижимость в наследстве';

  @override
  String get sellerCabinetPaRealestateDivision => 'Раздел недвижимости';

  @override
  String get sellerCabinetPaDebt => 'Долги, деньги и взыскание';

  @override
  String get sellerCabinetPaDebtRepayment => 'Возврат долга';

  @override
  String get sellerCabinetPaDebtReceiptRecovery =>
      'Взыскание денег по расписке';

  @override
  String get sellerCabinetPaDebtLoanContract => 'Договор займа';

  @override
  String get sellerCabinetPaDebtCourtRecovery => 'Взыскание денег через суд';

  @override
  String get sellerCabinetPaDebtDamageCompensation => 'Возмещение ущерба';

  @override
  String get sellerCabinetPaDebtPenaltyRecovery => 'Взыскание пени и штрафов';

  @override
  String get sellerCabinetPaDebtUnjustEnrichment =>
      'Неосновательное обогащение';

  @override
  String get sellerCabinetPaDebtCreditDisputes => 'Кредитные споры';

  @override
  String get sellerCabinetPaDebtBankDisputes => 'Споры с банком';

  @override
  String get sellerCabinetPaDebtJudgmentEnforcement =>
      'Исполнение судебного акта';

  @override
  String get sellerCabinetPaCourt => 'Суд и споры';

  @override
  String get sellerCabinetPaCourtClaimDrafting =>
      'Подготовка искового заявления';

  @override
  String get sellerCabinetPaCourtRepresentation => 'Представительство в суде';

  @override
  String get sellerCabinetPaCourtComplaint => 'Жалоба в суд';

  @override
  String get sellerCabinetPaCourtAppeal => 'Апелляция';

  @override
  String get sellerCabinetPaCourtCassation => 'Кассация';

  @override
  String get sellerCabinetPaCourtJudgmentReview => 'Пересмотр судебного акта';

  @override
  String get sellerCabinetPaCourtEvidencePreparation =>
      'Подготовка доказательств';

  @override
  String get sellerCabinetPaCourtDocumentFiling => 'Подача документов в суд';

  @override
  String get sellerCabinetPaCourtLawyerParticipation =>
      'Обеспечение участия адвоката в суде';

  @override
  String get sellerCabinetPaCriminal => 'Уголовные дела';

  @override
  String get sellerCabinetPaCriminalLawyer => 'Адвокат по уголовному делу';

  @override
  String get sellerCabinetPaCriminalDefenseCounsel => 'Привлечение защитника';

  @override
  String get sellerCabinetPaCriminalInvestigationLawyer =>
      'Обеспечение участия адвоката на следствии';

  @override
  String get sellerCabinetPaCriminalInterrogationLawyer => 'Адвокат на допросе';

  @override
  String get sellerCabinetPaCriminalDetention =>
      'Вопросы, связанные с заключением под стражу';

  @override
  String get sellerCabinetPaCriminalComplaint => 'Жалоба по уголовному делу';

  @override
  String get sellerCabinetPaCriminalVictimProtection =>
      'Защита интересов потерпевшего';

  @override
  String get sellerCabinetPaCriminalAppeal => 'Апелляция';

  @override
  String get sellerCabinetPaCriminalCassation => 'Кассация';

  @override
  String get sellerCabinetPaCriminalDocumentAnalysis =>
      'Анализ документов по уголовному делу';

  @override
  String get sellerCabinetPaAdministrative => 'Административные дела';

  @override
  String get sellerCabinetPaAdministrativeReportAssistance =>
      'Помощь по административному протоколу';

  @override
  String get sellerCabinetPaAdministrativeFine => 'Административный штраф';

  @override
  String get sellerCabinetPaAdministrativeLawyer =>
      'Адвокат по административному делу';

  @override
  String get sellerCabinetPaAdministrativeDecisionAppeal =>
      'Обжалование решения госоргана';

  @override
  String get sellerCabinetPaAdministrativeTraffic =>
      'Дела, связанные с правилами дорожного движения';

  @override
  String get sellerCabinetPaAdministrativeCourtApplication =>
      'Обращение в административный суд';

  @override
  String get sellerCabinetPaAdministrativeAppeal =>
      'Апелляция по административному делу';

  @override
  String get sellerCabinetPaLabor => 'Трудовое право';

  @override
  String get sellerCabinetPaLaborOnboardingDocuments =>
      'Документы при приёме на работу';

  @override
  String get sellerCabinetPaLaborEmploymentContract => 'Трудовой договор';

  @override
  String get sellerCabinetPaLaborDismissalDispute => 'Спор об увольнении';

  @override
  String get sellerCabinetPaLaborWageRecovery => 'Взыскание заработной платы';

  @override
  String get sellerCabinetPaLaborReinstatement => 'Восстановление на работе';

  @override
  String get sellerCabinetPaLaborLeave => 'Трудовой отпуск';

  @override
  String get sellerCabinetPaLaborDispute => 'Трудовой спор';

  @override
  String get sellerCabinetPaLaborMaterialDamage => 'Материальный ущерб';

  @override
  String get sellerCabinetPaLaborEmployeeDispute => 'Спор с работником';

  @override
  String get sellerCabinetPaLaborEmployerProtection =>
      'Защита прав работодателя';

  @override
  String get sellerCabinetPaCompany => 'Открытие бизнеса и компания';

  @override
  String get sellerCabinetPaCompanyFormation => 'Создание компании';

  @override
  String get sellerCabinetPaCompanyFoundingDocuments =>
      'Учредительные документы';

  @override
  String get sellerCabinetPaCompanyCharterDrafting => 'Подготовка устава';

  @override
  String get sellerCabinetPaCompanyReorganization => 'Реорганизация компании';

  @override
  String get sellerCabinetPaCompanyLiquidation => 'Ликвидация компании';

  @override
  String get sellerCabinetPaCompanyFoundersAgreement =>
      'Соглашение между учредителями';

  @override
  String get sellerCabinetPaCompanyShareTransfer => 'Продажа/передача доли';

  @override
  String get sellerCabinetPaContracts => 'Договоры';

  @override
  String get sellerCabinetPaContractsDrafting => 'Заключение договора';

  @override
  String get sellerCabinetPaContractsReview => 'Проверка договора';

  @override
  String get sellerCabinetPaContractsAmendment =>
      'Внесение изменений в договор';

  @override
  String get sellerCabinetPaContractsTermination => 'Расторжение договора';

  @override
  String get sellerCabinetPaContractsService => 'Договор оказания услуг';

  @override
  String get sellerCabinetPaContractsLease => 'Договор аренды';

  @override
  String get sellerCabinetPaContractsSalePurchase => 'Договор купли-продажи';

  @override
  String get sellerCabinetPaContractsSupply => 'Договор поставки';

  @override
  String get sellerCabinetPaContractsLoan => 'Договор займа';

  @override
  String get sellerCabinetPaContractsEmployment => 'Трудовой договор';

  @override
  String get sellerCabinetPaContractsPartnership => 'Договор о сотрудничестве';

  @override
  String get sellerCabinetPaContractsNda =>
      'NDA / соглашение о конфиденциальности';

  @override
  String get sellerCabinetPaContractsPublicOffer => 'Публичная оферта';

  @override
  String get sellerCabinetPaTax => 'Налоги и таможня';

  @override
  String get sellerCabinetPaTaxConsultation => 'Налоговая консультация';

  @override
  String get sellerCabinetPaTaxDisputes => 'Налоговые споры';

  @override
  String get sellerCabinetPaTaxAuditAssistance =>
      'Правовая помощь при налоговой проверке';

  @override
  String get sellerCabinetPaTaxDebt => 'Налоговая задолженность';

  @override
  String get sellerCabinetPaTaxDecisionAppeal =>
      'Обжалование решения налогового органа';

  @override
  String get sellerCabinetPaTaxCustoms => 'Таможенные вопросы';

  @override
  String get sellerCabinetPaTaxCustomsDisputes => 'Таможенные споры';

  @override
  String get sellerCabinetPaTaxImportExport =>
      'Правовая помощь при импорте/экспорте';

  @override
  String get sellerCabinetPaDocuments => 'Документы и заявления';

  @override
  String get sellerCabinetPaDocumentsApplication => 'Подготовка заявления';

  @override
  String get sellerCabinetPaDocumentsComplaint => 'Подготовка жалобы';

  @override
  String get sellerCabinetPaDocumentsStatementOfClaim => 'Исковое заявление';

  @override
  String get sellerCabinetPaDocumentsPowerOfAttorney => 'Доверенность';

  @override
  String get sellerCabinetPaDocumentsDemandLetter => 'Претензия';

  @override
  String get sellerCabinetPaDocumentsExplanatoryNote =>
      'Объяснительная записка';

  @override
  String get sellerCabinetPaDocumentsOfficialLetter => 'Официальное письмо';

  @override
  String get sellerCabinetPaDocumentsContract => 'Договор';

  @override
  String get sellerCabinetPaDocumentsLegalOpinion => 'Правовое заключение';

  @override
  String get sellerCabinetPaDocumentsLegalReview =>
      'Правовая проверка документа';

  @override
  String get sellerCabinetPaGovDisputes => 'Споры с госорганами';

  @override
  String get sellerCabinetPaGovDisputesApplication => 'Заявление в госорган';

  @override
  String get sellerCabinetPaGovDisputesDecisionAppeal =>
      'Обжалование решения госоргана';

  @override
  String get sellerCabinetPaGovDisputesRefusalAppeal => 'Обжалование отказа';

  @override
  String get sellerCabinetPaGovDisputesAdministrativeMatters =>
      'Административные вопросы';

  @override
  String get sellerCabinetPaGovDisputesPublicServices =>
      'Правовая помощь в получении госуслуг';

  @override
  String get sellerCabinetPaGovDisputesOfficialActionAppeal =>
      'Обжалование действий/бездействия должностного лица';

  @override
  String get sellerCabinetPaInheritance => 'Наследство';

  @override
  String get sellerCabinetPaInheritanceAcceptance => 'Принятие наследства';

  @override
  String get sellerCabinetPaInheritanceRightsFormalization =>
      'Оформление права на наследство';

  @override
  String get sellerCabinetPaInheritanceDeadlineRestoration =>
      'Восстановление срока принятия наследства';

  @override
  String get sellerCabinetPaInheritanceDivision => 'Раздел наследства';

  @override
  String get sellerCabinetPaInheritanceHousing => 'Жильё в наследстве';

  @override
  String get sellerCabinetPaInheritanceDispute => 'Наследственный спор';

  @override
  String get sellerCabinetPaInheritanceWill => 'Завещание';

  @override
  String get sellerCabinetPaInheritanceWillRevocation =>
      'Отмена/изменение завещания';

  @override
  String get sellerCabinetPaInheritanceRenunciation => 'Отказ от наследства';

  @override
  String get sellerCabinetPaConsumer => 'Ущерб и права потребителей';

  @override
  String get sellerCabinetPaConsumerRightsProtection =>
      'Защита прав потребителей';

  @override
  String get sellerCabinetPaConsumerDefectiveGoods => 'Некачественный товар';

  @override
  String get sellerCabinetPaConsumerPoorService => 'Некачественная услуга';

  @override
  String get sellerCabinetPaConsumerRefund => 'Возврат денег';

  @override
  String get sellerCabinetPaConsumerWarrantyDispute => 'Спор по гарантии';

  @override
  String get sellerCabinetPaConsumerMoralDamage => 'Моральный ущерб';

  @override
  String get sellerCabinetPaConsumerMaterialDamage => 'Материальный ущерб';

  @override
  String get sellerCabinetPaConsumerTrafficAccidentDamage =>
      'Ущерб от дорожно-транспортного происшествия';

  @override
  String get sellerCabinetPaConsumerInsuranceDispute =>
      'Спор по страховой выплате';

  @override
  String get sellerCabinetPaBusinessProtection =>
      'Предпринимательство и защита бизнеса';

  @override
  String get sellerCabinetPaBusinessProtectionDisputes => 'Бизнес-споры';

  @override
  String get sellerCabinetPaBusinessProtectionPartnerDispute =>
      'Спор между партнёрами';

  @override
  String get sellerCabinetPaBusinessProtectionReceivables =>
      'Дебиторская задолженность';

  @override
  String get sellerCabinetPaBusinessProtectionCreditors =>
      'Отношения с кредиторами';

  @override
  String get sellerCabinetPaBusinessProtectionCourtDefense =>
      'Защита компании в суде';

  @override
  String get sellerCabinetPaBusinessProtectionCounterpartyCheck =>
      'Проверка контрагента';

  @override
  String get sellerCabinetPaBusinessProtectionRiskAssessment =>
      'Правовая оценка бизнес-рисков';

  @override
  String get sellerCabinetPaBusinessProtectionInspectionPreparation =>
      'Подготовка к проверкам';

  @override
  String get sellerCabinetPaBusinessProtectionOngoingLegalService =>
      'Постоянное юридическое обслуживание предприятия';

  @override
  String get sellerCabinetPaIp =>
      'Бренд, интеллектуальная собственность и интернет';

  @override
  String get sellerCabinetPaIpTrademarkRegistration =>
      'Регистрация товарного знака';

  @override
  String get sellerCabinetPaIpBrandProtection => 'Защита бренда';

  @override
  String get sellerCabinetPaIpCopyright => 'Авторское право';

  @override
  String get sellerCabinetPaIpDisputes =>
      'Споры по интеллектуальной собственности';

  @override
  String get sellerCabinetPaIpOnlineInfringement =>
      'Правонарушения в интернете';

  @override
  String get sellerCabinetPaIpContentRights => 'Права на контент';

  @override
  String get sellerCabinetPaIpDomainName =>
      'Вопросы, связанные с доменным именем';

  @override
  String get sellerCabinetPaIpLicensing => 'Лицензирование';

  @override
  String get sellerCabinetPaMigration => 'Заграница, виза и миграция';

  @override
  String get sellerCabinetPaMigrationVisa => 'Визовые вопросы';

  @override
  String get sellerCabinetPaMigrationMatters => 'Миграционные вопросы';

  @override
  String get sellerCabinetPaMigrationWorkAbroad => 'Работа за рубежом';

  @override
  String get sellerCabinetPaMigrationForeignCitizensRights =>
      'Права иностранных граждан в Узбекистане';

  @override
  String get sellerCabinetPaMigrationForeignCompanies => 'Иностранные компании';

  @override
  String get sellerCabinetPaMigrationInternationalContracts =>
      'Международные договоры';

  @override
  String get sellerCabinetPaMigrationDocumentsAbroad =>
      'Правовая помощь по документам за рубежом';

  @override
  String get sellerCabinetCatFamily => 'Семья и брак';

  @override
  String get sellerCabinetCatHousing => 'Жильё и недвижимость';

  @override
  String get sellerCabinetCatDebt => 'Долги, деньги и взыскание';

  @override
  String get sellerCabinetCatCourts => 'Суды и споры';

  @override
  String get sellerCabinetCatCriminal => 'Уголовные дела';

  @override
  String get sellerCabinetCatAdministrative => 'Административные дела';

  @override
  String get sellerCabinetCatLabour => 'Трудовое право';

  @override
  String get sellerCabinetCatBusinessStart => 'Открытие бизнеса и компании';

  @override
  String get sellerCabinetCatContracts => 'Договоры';

  @override
  String get sellerCabinetCatTax => 'Налоги и таможня';

  @override
  String get sellerCabinetCatPapers => 'Документы и заявления';

  @override
  String get sellerCabinetCatStateDisputes => 'Споры с госорганами';

  @override
  String get sellerCabinetCatInheritance => 'Наследство';

  @override
  String get sellerCabinetCatConsumer => 'Ущерб и права потребителей';

  @override
  String get sellerCabinetCatBusinessProtection =>
      'Защита предпринимателей и бизнеса';

  @override
  String get sellerCabinetCatIntellectual =>
      'Бренд, интеллектуальная собственность и интернет';

  @override
  String get sellerCabinetCatMigration => 'Зарубежье, визы и миграция';

  @override
  String get sellerCabinetCatEconomy => 'Экономика, бизнес и задолженность';

  @override
  String get sellerCabinetCatDocCriminal => 'Уголовные';

  @override
  String get sellerCabinetCatDocAdministrative => 'Административные';

  @override
  String get sellerCabinetOpenWebsite => 'Открыть сайт';

  @override
  String get sellerCabinetRatingExperience => 'Подтверждённый опыт';

  @override
  String get sellerCabinetQuickSchedule => 'График';

  @override
  String get sellerCabinetQuickLicense => 'Удостоверение';

  @override
  String get sellerCabinetQuickAchievements => 'Достижения';

  @override
  String get sellerCabinetQuickExperience => 'Опыт';

  @override
  String get sellerCabinetStatAdvocacy => 'Адвокатский стаж';

  @override
  String get sellerCabinetServiceMore => 'Другие действия';

  @override
  String get sellerCabinetDayShortMon => 'Пн';

  @override
  String get sellerCabinetDayShortTue => 'Вт';

  @override
  String get sellerCabinetDayShortWed => 'Ср';

  @override
  String get sellerCabinetDayShortThu => 'Чт';

  @override
  String get sellerCabinetDayShortFri => 'Пт';

  @override
  String get sellerCabinetDayShortSat => 'Сб';

  @override
  String get sellerCabinetDayShortSun => 'Вс';

  @override
  String sellerCabinetWorkDaysCount(int n) {
    return 'Рабочих дней: $n';
  }

  @override
  String get sellerCabinetDlManualTitle => 'Обычный заказ';

  @override
  String get sellerCabinetDlAutoTitle => 'Заказ от Tezkor Himoya';

  @override
  String get sellerCabinetDlSosTitle => 'SOS';

  @override
  String get sellerCabinetAllDayTitle => 'Доступен 24/7';

  @override
  String get sellerCabinetAllDayText =>
      'Принимаю заказы каждый день, круглосуточно';

  @override
  String get sellerCabinetBenefitsTitle => 'Что даёт рабочее время';

  @override
  String get sellerCabinetBenefitSeeTitle => 'Клиенты видят ваш график';

  @override
  String get sellerCabinetBenefitSeeText =>
      'Если клиент сделает заказ в нерабочее время, он заранее узнает, когда вы ответите.';

  @override
  String get sellerCabinetBenefitClockTitle =>
      'Срок считается только в рабочее время';

  @override
  String get sellerCabinetBenefitClockText =>
      'Если заказ пришёл ночью, срок связи начнёт отсчитываться с началом вашего рабочего дня.';

  @override
  String get sellerCabinetBenefitClockAllDay =>
      'Режим 24/7 включён, поэтому срок считается в любое время суток.';

  @override
  String get sellerCabinetBenefitOrdersTitle =>
      'Заказы приходят по вашему графику';

  @override
  String get sellerCabinetBenefitOrdersText =>
      'Подходящие заказы приходят с учётом вашего рабочего времени.';

  @override
  String get sellerCabinetAllDayShort => '24/7, каждый день';

  @override
  String get sellerCabinetContactTitle => 'Время ответа';

  @override
  String get sellerCabinetContactQuestion =>
      'Если вам оформят заказ, через сколько вы сможете связаться с клиентом?';

  @override
  String get sellerCabinetContactLimit => 'Не больше 30 минут.';

  @override
  String get sellerClientsTitle => 'Мои клиенты';

  @override
  String get sellerClientsSearchHints =>
      'Поиск по имени или телефону\nИмя или телефон\nПоиск';

  @override
  String get sellerClientsFilterActive => 'Активные';

  @override
  String get sellerClientsFilterRecent => 'Недавние';

  @override
  String get sellerClientsFilterConflict => 'С конфликтом';

  @override
  String sellerClientsCases(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дела',
      many: '$n дел',
      few: '$n дела',
      one: '$n дело',
    );
    return '$_temp0';
  }

  @override
  String sellerClientsOrders(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n заказа',
      many: '$n заказов',
      few: '$n заказа',
      one: '$n заказ',
    );
    return '$_temp0';
  }

  @override
  String sellerClientsActive(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n активного дела',
      many: '$n активных дел',
      few: '$n активных дела',
      one: '$n активное дело',
    );
    return '$_temp0';
  }

  @override
  String sellerClientsChats(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n чата',
      many: '$n чатов',
      few: '$n чата',
      one: '$n чат',
    );
    return '$_temp0';
  }

  @override
  String get sellerClientsManualTag => 'Добавлен вручную';

  @override
  String get sellerClientsPhoneLocked =>
      'Телефон откроется, когда заказ подтвердят';

  @override
  String get sellerClientsPhoneHidden => 'Телефон скрыт';

  @override
  String sellerClientsLastActive(String date) {
    return 'Последняя активность: $date';
  }

  @override
  String get sellerClientsConflictTag => 'Возможен конфликт';

  @override
  String get sellerClientsAdd => 'Добавить клиента';

  @override
  String get sellerClientsCheckCta => 'Проверить на конфликт';

  @override
  String get sellerClientsEmptyTitle => 'Пока нет клиентов';

  @override
  String get sellerClientsEmptyText =>
      'Клиенты появятся здесь, когда вы возьмёте дела. Клиентов вне Tezkor Himoya можно добавить вручную.';

  @override
  String get sellerClientsEmptyActive => 'Нет клиентов с активными делами';

  @override
  String get sellerClientsEmptyRecent => 'Недавней активности нет';

  @override
  String get sellerClientsEmptyConflict => 'Возможных конфликтов нет';

  @override
  String get sellerClientsNoResults => 'По этому запросу клиентов нет';

  @override
  String get sellerClientsLead =>
      'Заказы Tezkor Himoya и клиенты, добавленные вручную, — в одной базе. Конфликт интересов в новом деле проверяется по ней.';

  @override
  String get sellerClientsLocked =>
      'База клиентов откроется после подтверждения аккаунта.';

  @override
  String get sellerClientsVerify => 'Пройти проверку';

  @override
  String get sellerClientsAdded => 'Клиент добавлен';

  @override
  String get sellerClientsNoName => 'Клиент';

  @override
  String get sellerClientsDetailTitle => 'Карточка клиента';

  @override
  String sellerClientsSince(String date) {
    return 'Клиент с $date';
  }

  @override
  String get sellerClientsOwnBase => 'Из вашей базы';

  @override
  String get sellerClientsOpenChat => 'Открыть приватный чат';

  @override
  String sellerClientsChatFor(String title) {
    return 'Приватный чат: $title';
  }

  @override
  String sellerClientsChatNumber(int n) {
    return 'Приватный чат $n';
  }

  @override
  String get sellerClientsChatsCaption => 'Приватные чаты';

  @override
  String get sellerClientsRequestDoc => 'Запросить документ';

  @override
  String get sellerClientsTabHistory => 'История';

  @override
  String get sellerClientsTabCases => 'Дела';

  @override
  String get sellerClientsTabOrders => 'Заказы';

  @override
  String get sellerClientsTabDocuments => 'Документы';

  @override
  String get sellerClientsTabEmpty => 'Пока нет';

  @override
  String sellerClientsDeadline(String date) {
    return 'Срок: $date';
  }

  @override
  String get sellerClientsNotFound => 'Работа с этим клиентом не найдена.';

  @override
  String get sellerClientsNotes => 'Заметка';

  @override
  String get sellerClientsConflictTitle => 'Возможен конфликт интересов';

  @override
  String get sellerClientsConflictText =>
      'Проверьте, прежде чем принять новое дело.';

  @override
  String get sellerClientsEventOrder => 'Заказ';

  @override
  String get sellerClientsEventCase => 'Дело';

  @override
  String get sellerClientsEventChat => 'Приватный чат';

  @override
  String get sellerClientsEventAdded => 'Клиент добавлен';

  @override
  String get sellerClientsEventOther => 'Событие';

  @override
  String get sellerClientsFormTitle => 'Новый клиент';

  @override
  String get sellerClientsFormLead =>
      'Добавьте в свою базу клиента вне Tezkor Himoya. Телефон, ПИНФЛ и стороны спора используются в следующих проверках конфликта.';

  @override
  String get sellerClientsFormClient => 'Клиент';

  @override
  String get sellerClientsFormParties => 'Стороны спора';

  @override
  String get sellerClientsFormOptional =>
      'Обязательно только Ф.И.О., остальные поля — по желанию.';

  @override
  String get sellerClientsName => 'Ф.И.О.';

  @override
  String get sellerClientsNameHint => 'Например, Каримов Азиз Анварович';

  @override
  String get sellerClientsNameShort =>
      'Ф.И.О. должно содержать не меньше 2 букв';

  @override
  String get sellerClientsPhone => 'Телефон';

  @override
  String get sellerClientsPinfl => 'ПИНФЛ';

  @override
  String get sellerClientsPinflHint => '14 цифр';

  @override
  String get sellerClientsPinflInvalid => 'ПИНФЛ состоит из 14 цифр';

  @override
  String get sellerClientsCompany => 'Компания';

  @override
  String get sellerClientsCompanyHint => 'Название организации';

  @override
  String get sellerClientsOpponents => 'Противная сторона';

  @override
  String get sellerClientsRepresentatives => 'Представители';

  @override
  String get sellerClientsValueHint => 'Имя или название организации';

  @override
  String get sellerClientsValuesNote =>
      'Если их несколько, добавляйте по одному или через запятую.';

  @override
  String sellerClientsValueRemove(String value) {
    return '$value: убрать';
  }

  @override
  String get sellerClientsNotesHint => 'Короткая заметка о клиенте';

  @override
  String get sellerClientsSaveError => 'Клиент не сохранён';

  @override
  String get sellerClientsSaveAnyway => 'Всё равно сохранить';

  @override
  String get sellerClientsFix => 'Исправить';

  @override
  String get sellerClientsConflictLead =>
      'Введённые данные встречаются в других ваших делах или в базе клиентов. Проверьте перед сохранением.';

  @override
  String sellerClientsConflictMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ещё $n совпадения',
      many: 'Ещё $n совпадений',
      few: 'Ещё $n совпадения',
      one: 'Ещё $n совпадение',
    );
    return '$_temp0';
  }

  @override
  String get sellerClientsReasonCounterparty =>
      'Противная сторона встречается в другом деле';

  @override
  String get sellerClientsReasonRepresentative =>
      'Представитель встречается в другом деле';

  @override
  String get sellerClientsReasonPhone => 'Телефон есть в вашей базе клиентов';

  @override
  String get sellerClientsReasonPinfl => 'ПИНФЛ есть в вашей базе клиентов';

  @override
  String get sellerClientsReasonOpponent =>
      'Противная сторона есть в вашей базе клиентов';

  @override
  String get sellerClientsReasonOther => 'Совпадает с другой записью';

  @override
  String get sellerClientsMatchClient => 'Запись в базе клиентов';

  @override
  String get sellerClientsCheckTitle => 'Проверка конфликта';

  @override
  String get sellerClientsCheckLead =>
      'Перед новым делом введите данные клиента или противной стороны. Они сверяются с другими вашими делами и базой клиентов.';

  @override
  String get sellerClientsOpponent => 'Противная сторона';

  @override
  String get sellerClientsCheckNeedOne => 'Заполните хотя бы одно поле.';

  @override
  String get sellerClientsCheckRun => 'Проверить';

  @override
  String get sellerClientsCheckClearTitle => 'Конфликт не найден';

  @override
  String get sellerClientsCheckClearText =>
      'Введённые данные не встречаются в других ваших делах и в базе клиентов.';

  @override
  String get sellerClientsCheckFoundText =>
      'Проверьте эти совпадения, прежде чем принять дело.';

  @override
  String get sellerClientsCheckError => 'Не удалось проверить';

  @override
  String get sellerClientsCaseLabel => 'ДЕЛО';

  @override
  String get sellerClientsActiveTitle => 'Активные заказы';

  @override
  String sellerClientsActiveCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n активного заказа',
      many: '$n активных заказов',
      few: '$n активных заказа',
      one: '$n активный заказ',
    );
    return '$_temp0';
  }

  @override
  String get sellerClientsServicesTitle => 'Услуги клиента';

  @override
  String get sellerClientsChecklistTitle => 'Чек-лист';

  @override
  String sellerClientsChecklistProgress(int done, int total) {
    return 'Выполнено $done из $total';
  }

  @override
  String get sellerClientsCheckRequired => 'Обязательно';

  @override
  String get sellerClientsCheckNeedComment => 'Нужен комментарий';

  @override
  String get sellerClientsCheckNeedFile => 'Нужен файл';

  @override
  String get sellerClientsCheckNeedImage => 'Нужно фото';

  @override
  String get sellerClientsCheckSkipped => 'Пропущено с причиной';

  @override
  String get sellerClientsCheckUploadHint =>
      'Файл прикрепляется на странице заказа.';

  @override
  String get sellerClientsCheckMarkDone => 'Отметить выполненным';

  @override
  String get sellerClientsCheckUnmark => 'Снять отметку';

  @override
  String get sellerClientsCheckOpenOrder => 'Открыть на странице заказа';

  @override
  String get sellerClientsChecklistLater =>
      'Чек-лист появится здесь, когда работа начнётся.';

  @override
  String get sellerClientsChecklistPaused =>
      'Запрос на отмену на рассмотрении. Пока пункты менять нельзя.';

  @override
  String get sellerClientsChecklistError => 'Чек-лист не загрузился';

  @override
  String get sellerClientsCheckSaveError =>
      'Пункт не сохранён. Попробуйте ещё раз.';

  @override
  String get sellerClientsCheckCommentLead =>
      'Для этого пункта нужен комментарий. Коротко опишите, что сделано.';

  @override
  String get sellerClientsCheckCommentHint => 'Например, договор проверен';

  @override
  String get sellerClientsCheckCommentEmpty => 'Напишите комментарий';

  @override
  String get sellerClientsStateAnswer => 'Ждёт вашего ответа';

  @override
  String get sellerClientsStateStart => 'Можно начинать работу';

  @override
  String get sellerClientsStateWork => 'В работе';

  @override
  String get sellerClientsStatePaused => 'Работа временно приостановлена';

  @override
  String get sellerClientsStateReview => 'Отмена на рассмотрении';

  @override
  String get sellerClientsOrderOpen => 'Открыть заказ';

  @override
  String get sellerClientsOrderChat => 'Открыть чат';

  @override
  String get sellerClientsOrdersError => 'Заказы не загрузились';

  @override
  String get sellerClientsFiles => 'Файлы';

  @override
  String get sellerClientsFilesLater =>
      'Папка клиента ещё не готова. Открыты «Мои файлы».';

  @override
  String get sellerClientsCheckCtaLead =>
      'Перед новым делом сверьте клиента и противную сторону со своей базой.';

  @override
  String get sellerClientsFormHeroLead =>
      'Добавьте в свою базу клиента вне Tezkor Himoya.';

  @override
  String get sellerClientsFormHeroNote =>
      'Телефон, ПИНФЛ и стороны спора используются в следующих проверках конфликта.';

  @override
  String get sellerClientsCheckHeroLead =>
      'Сверьте данные клиента или противной стороны со своей базой.';

  @override
  String sellerClientsOrderedOn(String date) {
    return 'Заказ от $date';
  }

  @override
  String sellerClientsDocumentsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n документа',
      many: '$n документов',
      few: '$n документа',
      one: '$n документ',
    );
    return '$_temp0';
  }

  @override
  String sellerClientsEventsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n записи',
      many: '$n записей',
      few: '$n записи',
      one: '$n запись',
    );
    return '$_temp0';
  }

  @override
  String get sellerClientsGoChat => 'Перейти в чат';

  @override
  String get sellerClientsGoFiles => 'Перейти к файлам';

  @override
  String get sellerClientsHubWorks => 'Дела клиента';

  @override
  String get sellerClientsHubChecklist => 'Чек-лист';

  @override
  String get sellerClientsHubEmpty => 'Пока нет';

  @override
  String sellerClientsHubActive(int count) {
    return 'Активных дел: $count';
  }

  @override
  String get sellerClientsPickChat => 'Какой чат открыть?';

  @override
  String get sellerClientsHubEmptyWorks => 'С этим клиентом пока нет дел.';

  @override
  String get sellerClientsHubEmptyChecklist =>
      'Нет активных дел. Чек-лист появляется в активном заказе.';

  @override
  String get sellerClientsPassportFill => 'Заполнить по паспорту';

  @override
  String get sellerClientsPassportFillLead =>
      'Наведите камеру на паспорт или ID-карту. ФИО и ПИНФЛ заполнятся сами.';

  @override
  String get sellerClientsPassportFilled => 'ФИО и ПИНФЛ взяты из документа';

  @override
  String get sellerClientsPassportAgain => 'Считать заново';

  @override
  String get sellerClientsPassportTitle => 'Паспорт или ID-карта';

  @override
  String get sellerClientsPassportHint =>
      'Поместите документ в рамку. Нижние строки «<<<» должны быть внутри пунктира.';

  @override
  String get sellerClientsPassportReading => 'Считываем… Не двигайте телефон';

  @override
  String get sellerClientsPassportDone => 'Готово';

  @override
  String get sellerClientsPassportTorch => 'Фонарик';

  @override
  String get sellerClientsPassportSheetTitle => 'Данные из документа';

  @override
  String get sellerClientsPassportSheetLead =>
      'Проверьте. Если всё верно, перенесите в форму.';

  @override
  String get sellerClientsPassportApply => 'Перенести в форму';

  @override
  String get sellerClientsPassportReplace =>
      'ФИО и ПИНФЛ в форме будут заменены.';

  @override
  String get sellerClientsPassportBirth => 'Дата рождения';

  @override
  String get sellerClientsPassportDocument => 'Документ';

  @override
  String get sellerClientsPassportKindPassport => 'Паспорт';

  @override
  String get sellerClientsPassportKindId => 'ID-карта';

  @override
  String get sellerClientsPassportNoPinfl =>
      'ПИНФЛ в документе не найден. Введите его вручную.';

  @override
  String get sellerClientsPassportExpired => 'Срок действия документа истёк.';

  @override
  String get sellerClientsPassportNotSaved =>
      'Номер документа и дата рождения не сохраняются, они только для проверки.';

  @override
  String get sellerClientsPassportCameraTitle => 'Нет доступа к камере';

  @override
  String get sellerClientsPassportCameraLead =>
      'Чтобы считать паспорт, разрешите Tezkor Himoya доступ к камере в настройках.';

  @override
  String get sellerClientsPassportOpenSettings => 'Открыть настройки';

  @override
  String get sellerClientsPassportFailed =>
      'Не удалось открыть камеру. Попробуйте ещё раз.';

  @override
  String get sellerClientsHubFilesLead => 'Папка клиента';

  @override
  String get sellerClientsHubTasks => 'Задачи';

  @override
  String get sellerClientsHubTasksLead => 'Задачи по этому клиенту';

  @override
  String get sellerClientsSituation => 'Обстоятельства дела';

  @override
  String get sellerClientsSituationHint =>
      'Что произошло, когда и что нужно клиенту';

  @override
  String get sellerClientsDocsAdd => 'Прикрепить документ';

  @override
  String get sellerClientsDocsAddMore => 'Прикрепить ещё';

  @override
  String get sellerClientsDocsNote =>
      'Необязательно. Скан, фото или файл сохранятся в папке клиента.';

  @override
  String get sellerClientsDocsSheet => 'Откуда взять документ?';

  @override
  String sellerClientsDocsLimit(int n) {
    return 'Можно прикрепить не больше $n документов.';
  }

  @override
  String sellerClientsDocName(int n) {
    return 'Документ $n';
  }

  @override
  String get sellerClientsDocRemove => 'Убрать';

  @override
  String sellerClientsDocsUploading(int done, int total) {
    return 'Загружаем документы · $done/$total';
  }

  @override
  String sellerClientsDocsFailedTitle(int n) {
    return 'Клиент сохранён, не загружено документов: $n';
  }

  @override
  String get sellerClientsDocsFailedLead =>
      'Документы ждут в «Моих файлах». Откройте папку клиента и нажмите «Загрузить сюда».';

  @override
  String get sellerClientsDocsOpenFiles => 'Открыть «Мои файлы»';

  @override
  String get sellerClientsDocsLater => 'Позже';

  @override
  String get sellerClientsTileChat => 'Чат';

  @override
  String get sellerClientsTileCheck => 'Проверка';

  @override
  String get sellerClientsStatePreparing => 'Ожидается подтверждение';

  @override
  String get sellerClientsDocPreparing => 'Ждёт подтверждения';

  @override
  String get sellerClientsHubEmptyHistory => 'Событий пока нет.';

  @override
  String get sellerHomeCalls => 'Мои звонки';

  @override
  String sellerHomeCalendarEvents(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n события',
      many: '$n событий',
      few: '$n события',
      one: '$n событие',
    );
    return '$_temp0';
  }

  @override
  String get sellerHomeSections => 'Разделы';

  @override
  String get sellerHomeInProgress => 'Дела в работе';

  @override
  String get sellerHomeSeeAll => 'Все';

  @override
  String get sellerHomeActiveOrders => 'Активные заказы';

  @override
  String get sellerHomeMyProfile => 'Мой профиль';

  @override
  String get sellerHomeEmptyTitle => 'Пока нет дел в работе';

  @override
  String get sellerHomeEmptyText =>
      'Когда клиент сделает заказ, он появится здесь. Проверьте, что клиенты видят ваши услуги.';

  @override
  String get sellerHomeEmptyWaitingText => 'Принятые заказы появятся здесь.';

  @override
  String get sellerHomeEmptyCta => 'Открыть мои услуги';

  @override
  String get sellerHomeVerifyTitle => 'Пройдите проверку';

  @override
  String sellerHomeVerifyLead(int done, int total) {
    return 'Выполнено шагов: $done из $total. После проверки клиенты смогут заказывать у вас.';
  }

  @override
  String get sellerHomeVerifyLeadPlain =>
      'Заполните профиль. После проверки клиенты смогут заказывать у вас.';

  @override
  String get sellerHomeVerifyReadyLead =>
      'Все шаги выполнены. Отправьте анкету на проверку. После неё клиенты смогут заказывать у вас.';

  @override
  String get sellerHomeVerifySubmittedTitle => 'Аккаунт на проверке';

  @override
  String get sellerHomeVerifySubmittedLead =>
      'Заявка отправлена и будет рассмотрена в течение 24 часов. После проверки откроются заказы.';

  @override
  String get sellerHomeVerifyChangesTitle => 'Нужно исправить';

  @override
  String get sellerHomeVerifyChangesLead =>
      'Проверяющий попросил исправить некоторые данные. Исправьте их и отправьте снова.';

  @override
  String get sellerHomeStepProfileText =>
      'Укажите имя, регион и расскажите о себе';

  @override
  String get sellerHomeStepIdentityText => 'Подтверждается на сайте';

  @override
  String get sellerHomeStepDocumentsAdvocate =>
      'Загрузите адвокатское удостоверение';

  @override
  String get sellerHomeStepDocumentsLawyer => 'Загрузите диплом';

  @override
  String get sellerHomeStepServicesText =>
      'Выберите услуги, которые вы оказываете';

  @override
  String get sellerHomeStepSetup => 'Настройки услуг';

  @override
  String get sellerHomeStepSetupText => 'Завершаются в веб-кабинете';

  @override
  String get sellerHomeCalendarMonth => 'Показать весь месяц';

  @override
  String get sellerHomeCalendarWeek => 'Показать только эту неделю';

  @override
  String get sellerKitMenuUrgent => 'Срочные запросы';

  @override
  String get sellerKitMenuDocuments => 'Запросы документов';

  @override
  String get sellerKitMenuVerify => 'Пройти проверку';

  @override
  String get sellerKitSourceAssignment => 'Отправлено вам';

  @override
  String get sellerKitSourceOffer => 'Предложение';

  @override
  String get sellerKitSourceDocument => 'Запрос документа';

  @override
  String get sellerKitAnswerNow => 'Ответьте';

  @override
  String get sellerKitAnswerOverText => 'Теперь заказом займётся оператор';

  @override
  String get sellerKitReadOnlyTitle => 'Приём заказов закрыт';

  @override
  String get sellerKitReadOnlyText =>
      'Ответить нельзя. Когда время выйдет, заказ перейдёт к оператору';

  @override
  String get sellerKitDeclineTitle => 'Почему отказываетесь?';

  @override
  String get sellerKitDeclineNoteNeeded =>
      'Для причины «Другое» напишите комментарий';

  @override
  String get sellerKitDocHint => 'Выполнит тот, кто возьмёт первым';

  @override
  String get sellerKitLiveTitle => 'Встреча идёт';

  @override
  String get sellerKitLiveLead => 'Клиент ждёт вас в комнате';

  @override
  String get sellerMeritsAchTitle => 'Профессиональные достижения';

  @override
  String get sellerMeritsAchFilterLabel => 'Достижения по статусу';

  @override
  String get sellerMeritsAchLiveAi =>
      'Программа проверила документы достижения.';

  @override
  String get sellerMeritsAchLiveReviewed =>
      'По вашему достижению принято решение.';

  @override
  String get sellerMeritsAchLiveChat => 'Проверяющий открыл чат по достижению.';

  @override
  String get sellerMeritsPublicText => 'Текст, который видят клиенты';

  @override
  String get sellerMeritsYourText => 'Ваше описание';

  @override
  String get sellerMeritsFilesTitle => 'Загруженные документы';

  @override
  String sellerMeritsSentOn(String date) {
    return 'Отправлено: $date';
  }

  @override
  String sellerMeritsDecidedOn(String date) {
    return 'Решение: $date';
  }

  @override
  String get sellerMeritsAchFormLead =>
      'Добавьте результат, которого вы добились на следствии или в суде.';

  @override
  String get sellerMeritsAchEditLead =>
      'Новая версия уйдёт на проверку. До решения виден прежний вариант.';

  @override
  String get sellerMeritsAchPromise =>
      'Подтверждённое достижение появится в профиле без личных данных и поднимет ваш рейтинг.';

  @override
  String get sellerMeritsAchCheck =>
      'Сначала документ проверяет программа, затем решение принимает оператор Tezkor Himoya.';

  @override
  String get sellerMeritsAchWhereWhen => 'Сфера и дата';

  @override
  String get sellerMeritsAchStory => 'О результате';

  @override
  String get sellerMeritsDescLabel => 'Описание';

  @override
  String sellerMeritsDescLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ещё не меньше $n знаков',
      one: 'Ещё не меньше $n знака',
    );
    return '$_temp0';
  }

  @override
  String sellerMeritsDescCount(int n, int max) {
    return '$n / $max';
  }

  @override
  String get sellerMeritsCategoryLoading => 'Загружаем список';

  @override
  String get sellerMeritsCategoryFailed => 'Не удалось загрузить список.';

  @override
  String get sellerMeritsAddFile => 'Добавить файл';

  @override
  String sellerMeritsFilesRange(int min, int max) {
    return 'от $min до $max файлов';
  }

  @override
  String sellerMeritsFileUploading(int percent) {
    return 'Загрузка · $percent%';
  }

  @override
  String get sellerMeritsFileDone => 'Загружен';

  @override
  String get sellerMeritsRemoveFile => 'Убрать файл';

  @override
  String get sellerMeritsSectionDone => 'Этот раздел готов';

  @override
  String get sellerMeritsExpTitle => 'Опыт работы';

  @override
  String get sellerMeritsExpLead =>
      'Добавляйте каждое место работы отдельно. Tezkor Himoya проверяет каждую запись.';

  @override
  String get sellerMeritsExpFilterLabel => 'Опыт по типу';

  @override
  String get sellerMeritsExpCategorySection => 'Адвокатская деятельность';

  @override
  String get sellerMeritsExpCategoryNote =>
      'Опыт по сфере услуг. Подтверждённый опыт влияет на рейтинг.';

  @override
  String get sellerMeritsExpPreSection => 'Работа до адвокатуры';

  @override
  String get sellerMeritsExpPreNote =>
      'Места работы в госорганах или компаниях. В адвокатский опыт они не входят.';

  @override
  String get sellerMeritsExpLiveReviewed => 'По вашему опыту принято решение.';

  @override
  String get sellerMeritsExpLiveChat => 'Проверяющий открыл чат по опыту.';

  @override
  String sellerMeritsRevisions(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n редакции',
      many: '$n редакций',
      few: '$n редакции',
      one: '$n редакция',
    );
    return '$_temp0';
  }

  @override
  String get sellerMeritsExpPendingKeeps =>
      'Пока правка на проверке, действует прежняя подтверждённая версия.';

  @override
  String get sellerMeritsKindTitle => 'Какой опыт добавить?';

  @override
  String get sellerMeritsKindLead => 'Оба вида проверяет Tezkor Himoya.';

  @override
  String get sellerMeritsKindCategoryText =>
      'Место работы и должности в адвокатуре.';

  @override
  String get sellerMeritsKindPreText =>
      'Организация и должности до адвокатуры.';

  @override
  String get sellerMeritsPreFormLead =>
      'Запись проверяет Tezkor Himoya. Документы не публикуются.';

  @override
  String get sellerMeritsExpArea => 'Сфера';

  @override
  String sellerMeritsSubsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n направления',
      many: '$n направлений',
      few: '$n направления',
      one: '$n направление',
    );
    return '$_temp0';
  }

  @override
  String get sellerMeritsExpWork => 'Место работы и должности';

  @override
  String get sellerMeritsPreWork => 'Организация и должности';

  @override
  String get sellerMeritsPeriodNow => 'Работаю сейчас';

  @override
  String get sellerMeritsPeriodEnded => 'Работа завершена';

  @override
  String get sellerMeritsStillHere => 'По настоящее время';

  @override
  String get sellerMeritsDutiesOptional => 'Обязанности (необязательно)';

  @override
  String sellerMeritsRemovePosition(int n) {
    return 'Убрать должность $n';
  }

  @override
  String get sellerMeritsDurLess => 'Меньше месяца';

  @override
  String get sellerMeritsParallelNote =>
      'Если вы одновременно работали в другом месте, добавьте его отдельной записью. Пересекающиеся периоды не считаются дважды.';

  @override
  String get sellerMeritsPreParallelNote =>
      'Для каждой организации добавьте отдельную запись. Пересекающиеся периоды система объединит сама.';

  @override
  String get sellerMeritsExpStory => 'Суть опыта';

  @override
  String get sellerMeritsExpStoryHint =>
      'Кратко опишите, чем вы здесь занимались.';

  @override
  String get sellerMeritsPreStoryHint =>
      'Кратко опишите работу в этой организации.';

  @override
  String get sellerMeritsExpFilesHint =>
      'Необязательно. Если есть трудовая книжка, приказ или справка, загрузите их.';

  @override
  String get sellerMeritsWhyCheck =>
      'Tezkor Himoya сверяет документ с местом работы и датами.';

  @override
  String get sellerMeritsWhyPrivate => 'Файлы видите только вы и проверяющий.';

  @override
  String get sellerMeritsWhyGain =>
      'Подтверждённый опыт повышает доверие к вашему профилю.';

  @override
  String get sellerMeritsEmptyHint => 'Чтобы добавить, нажмите кнопку внизу.';

  @override
  String get sellerMeritsExpWorkHint =>
      'Укажите организацию и каждую должность в ней с датами.';

  @override
  String get sellerMeritsPreWorkHint =>
      'Если в организации было несколько должностей, добавьте все.';

  @override
  String get sellerMeritsExpDescHint =>
      'Например: с 2018 года представляю клиентов в судах по семейным спорам.';

  @override
  String get sellerMeritsAchDescHint =>
      'Например: в апелляции обвинение смягчили, наказание стало условным.';

  @override
  String get sellerMeritsPreDescHint =>
      'Например: в прокуратуре занимался надзором по гражданским делам.';

  @override
  String get sellerOrdersCase => 'ДЕЛО';

  @override
  String get sellerOrdersStepAccept => 'Приём';

  @override
  String get sellerOrdersStepStart => 'Старт';

  @override
  String get sellerOrdersStepWork => 'Работа';

  @override
  String get sellerOrdersStepDeliver => 'Сдача';

  @override
  String sellerOrdersStepOf(int step, String label) {
    return '$step/4 · $label';
  }

  @override
  String get sellerOrdersNewEmptyTitle => 'Новых заказов нет';

  @override
  String get sellerOrdersNewEmptyText =>
      'Когда клиент оформит заказ, он появится здесь. Проверьте, что клиенты видят ваши услуги.';

  @override
  String get sellerOrdersNewEmptyCta => 'Открыть мои услуги';

  @override
  String get sellerOrdersActiveEmpty => 'Сейчас нет активных заказов';

  @override
  String get sellerOrdersDoneEmpty => 'Завершённых заказов пока нет';

  @override
  String get sellerOrdersStartTitle => 'Начните работу';

  @override
  String get sellerOrdersStartText => 'Срок сдачи считается с начала работы';

  @override
  String get sellerOrdersPausedTitle => 'Работа приостановлена';

  @override
  String get sellerOrdersPausedText => 'Ожидается ответ клиента';

  @override
  String get sellerOrdersDeliveredTitle => 'Результат сдан';

  @override
  String sellerOrdersCreatedAt(String date) {
    return 'Заказ оформлен: $date';
  }

  @override
  String get sellerOrdersRowDetails => 'Детали заказа';

  @override
  String get sellerOrdersRowQuestion => 'Вопрос клиента';

  @override
  String get sellerOrdersRowHistory => 'История заказа';

  @override
  String get sellerOrdersDeliverAction => 'Сдать результат';

  @override
  String get sellerOrdersHistoryCreated => 'Заказ оформлен';

  @override
  String get sellerOrdersHistoryStarted => 'Работа начата';

  @override
  String get sellerOrdersHistoryLater => 'Завершится после сдачи результата';

  @override
  String get sellerOrdersDeclinedTitle => 'Вы отказались от этого заказа';

  @override
  String get sellerOrdersDeclinedText => 'Заказ передадут другому специалисту.';

  @override
  String get sellerOrdersChatReadOnly => 'Заказ закрыт. Чат только для чтения';

  @override
  String get sellerOrdersReason => 'Причина';

  @override
  String get sellerOrdersOptional => 'Необязательно';

  @override
  String get sellerOrdersAnswerAssignHint =>
      'Если время выйдет, заказ перейдёт другому специалисту';

  @override
  String get sellerOrdersAnswerOfferHint =>
      'Его может принять и другой специалист';

  @override
  String get sellerOrdersReassignedHint =>
      'Передан от другого специалиста. Прежний чат вам не виден, после принятия откроется новый';

  @override
  String sellerOrdersBusinessDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n рабочего дня',
      many: '$n рабочих дней',
      few: '$n рабочих дня',
      one: '$n рабочий день',
    );
    return '$_temp0';
  }

  @override
  String get sellerOrdersWeekendNote => 'Суббота и воскресенье не считаются';

  @override
  String sellerOrdersPausedLeft(String time) {
    return 'Осталось: $time. Пока запрос на отмену рассматривается, время не идёт.';
  }

  @override
  String get sellerOrdersOverdueTitle => 'Срок истёк';

  @override
  String sellerOrdersOverdueDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Просрочено на $n дня',
      many: 'Просрочено на $n дней',
      few: 'Просрочено на $n дня',
      one: 'Просрочено на $n день',
    );
    return '$_temp0';
  }

  @override
  String sellerOrdersOverdueHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Просрочено на $n часа',
      many: 'Просрочено на $n часов',
      few: 'Просрочено на $n часа',
      one: 'Просрочено на $n час',
    );
    return '$_temp0';
  }

  @override
  String get sellerOrdersReworkTitle => 'Работа возвращена';

  @override
  String sellerOrdersReworkTitleN(int n) {
    return 'Работа возвращена · $n-й раз';
  }

  @override
  String sellerOrdersReworkDue(String date) {
    return 'Срок доработки: $date';
  }

  @override
  String get sellerOrdersReworkOver => 'Срок доработки истёк';

  @override
  String get sellerOrdersReworkText =>
      'Жалоба клиента признана обоснованной. Заказ вернулся из «Выполнен» в «В работе». Исправьте недочёты и сдайте результат заново.';

  @override
  String get sellerOrdersReworkNote => 'Комментарий колл-центра';

  @override
  String sellerOrdersReworkDecided(String date) {
    return 'Решение: $date';
  }

  @override
  String get sellerOrdersRatingWindowText =>
      'Время, оставшееся клиенту на оценку.';

  @override
  String get sellerOrdersSlaTitle => 'Свяжитесь с клиентом';

  @override
  String sellerOrdersSlaLeftClock(String time) {
    return 'Осталось $time';
  }

  @override
  String sellerOrdersSlaLeftHours(int h, int m) {
    return 'Осталось $h ч $m мин';
  }

  @override
  String get sellerOrdersSlaLate => 'Срок связи истёк';

  @override
  String get sellerOrdersSlaHint =>
      'Связью считается первое сообщение, файл или звонок в чате заказа';

  @override
  String sellerOrdersSlaDone(String time, String channel) {
    return 'Вы связались: $time · $channel';
  }

  @override
  String sellerOrdersSlaDoneAt(String time) {
    return 'Вы связались: $time';
  }

  @override
  String get sellerOrdersSlaChannelChat => 'Чат';

  @override
  String get sellerOrdersSlaChannelFile => 'Файл в чате';

  @override
  String get sellerOrdersSlaChannelAudio => 'Аудиозвонок';

  @override
  String get sellerOrdersSlaChannelVideo => 'Видеозвонок';

  @override
  String get sellerOrdersCallAudio => 'Аудио';

  @override
  String get sellerOrdersCallVideo => 'Видео';

  @override
  String get sellerOrdersCallAudioHint => 'Аудиозвонок клиенту';

  @override
  String get sellerOrdersCallVideoHint => 'Видеозвонок клиенту';

  @override
  String get sellerOrdersCallFailed =>
      'Не удалось начать звонок. Попробуйте ещё раз.';

  @override
  String get sellerOrdersCallRefused =>
      'В этом заказе звонить нельзя. Напишите в чат.';

  @override
  String get sellerOrdersCallEndTitle => 'Текущий звонок завершится';

  @override
  String get sellerOrdersCallEndText =>
      'Сейчас идёт другой звонок. Если начать новый, он завершится.';

  @override
  String get sellerOrdersCallEndConfirm => 'Новый звонок';

  @override
  String get sellerOrdersReassignTitle => 'История переназначений';

  @override
  String sellerOrdersReassignCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n раза',
      many: '$n раз',
      few: '$n раза',
      one: '$n раз',
    );
    return '$_temp0';
  }

  @override
  String sellerOrdersReassignBy(String who) {
    return 'Специалиста заменил(а) $who';
  }

  @override
  String get sellerOrdersReassignCallCenter => 'колл-центр';

  @override
  String sellerOrdersReassignReason(String text) {
    return 'Причина: $text';
  }

  @override
  String sellerOrdersReassignFrom(String name) {
    return 'Прежний: $name';
  }

  @override
  String sellerOrdersReassignTo(String name) {
    return 'Новый: $name';
  }

  @override
  String sellerOrdersReassignAcceptedAt(String date) {
    return 'Принято: $date';
  }

  @override
  String sellerOrdersReassignDeadline(String date) {
    return 'Срок ответа: $date';
  }

  @override
  String get sellerOrdersReassignAccepted => 'Принято';

  @override
  String get sellerOrdersReassignWaiting => 'Ждём ответа';

  @override
  String get sellerOrdersReassignDeclined => 'Отклонено';

  @override
  String get sellerOrdersReassignExpired => 'Срок истёк';

  @override
  String get sellerOrdersReassignCancelled => 'Отменено';

  @override
  String get sellerOrdersReassignOther => 'Статус обновлён';

  @override
  String get sellerOrdersRulesTitle => 'Правила исполнителя';

  @override
  String get sellerOrdersRulesLead => 'Вы выполняете услугу по этим правилам.';

  @override
  String sellerOrdersRulesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n правила',
      many: '$n правил',
      few: '$n правила',
      one: '$n правило',
    );
    return '$_temp0';
  }

  @override
  String get sellerOrdersRuleUntitled => 'Правило';

  @override
  String sellerOrdersRuleAcceptedAt(String date) {
    return 'Принято: $date';
  }

  @override
  String sellerOrdersRulesMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Показать ещё $n правила',
      many: 'Показать ещё $n правил',
      few: 'Показать ещё $n правила',
      one: 'Показать ещё $n правило',
    );
    return '$_temp0';
  }

  @override
  String get sellerOrdersRulesLess => 'Свернуть';

  @override
  String get sellerOrdersDocTitle => 'Документ заказа';

  @override
  String get sellerOrdersDocRequired => 'Обязательно';

  @override
  String get sellerOrdersDocOptional => 'Необязательно';

  @override
  String get sellerOrdersDocLeadCatalog =>
      'Документ готовится по шаблону Tezkor Himoya. Готовый документ будет в чате или в результате.';

  @override
  String get sellerOrdersDocLeadEditor =>
      'Документ готовится в редакторе в формате Word (DOCX).';

  @override
  String get sellerOrdersDocLeadChat =>
      'Файл документа передаётся в чате заказа.';

  @override
  String get sellerOrdersDocOpen => 'Открыть документ';

  @override
  String get sellerOrdersDocWeb => 'Документ готовится на сайте';

  @override
  String sellerOrdersStartPreview(String date) {
    return 'Если начнёте сейчас, срок до $date';
  }

  @override
  String sellerOrdersSeesClientTitle(String title) {
    return 'Клиенту: «$title»';
  }

  @override
  String get sellerOrdersSeesYes => 'Видит клиент';

  @override
  String get sellerOrdersSeesNo => 'Видите только вы';

  @override
  String get sellerOrdersCommChat => 'Чат';

  @override
  String get sellerOrdersPreparingTitle => 'Ожидается подтверждение';

  @override
  String get sellerOrdersPreparingText =>
      'После подтверждения вы начнёте работу';

  @override
  String get sellerOrdersCallNotYet =>
      'Аудио- и видеозвонки откроются после подтверждения заказа';

  @override
  String get sellerProfileV3PublicView => 'Как вас видят клиенты';

  @override
  String sellerProfileV3VerifyProgress(int done, int total) {
    return 'Выполнено $done из $total шагов';
  }

  @override
  String get sellerProfileV3VerifyRequestText =>
      'Tezkor Himoya проверит профиль и поставит отметку подтверждения';

  @override
  String get sellerProfileV3VerifyAskTitle => 'Запросить подтверждение?';

  @override
  String get sellerProfileV3VerifyAskConfirm => 'Отправить запрос';

  @override
  String get sellerProfileV3ScheduleOff => 'Рабочие дни не выбраны';

  @override
  String get sellerProfileV3EditMain => 'Основное';

  @override
  String get sellerProfileV3FieldName => 'Имя и фамилия';

  @override
  String get sellerProfileV3FieldEducation => 'Образование';

  @override
  String get sellerProfileV3NameRequired => 'Укажите имя и фамилию';

  @override
  String get sellerProfileV3AdvocacyFromLicense => 'Считается по удостоверению';

  @override
  String get sellerProfileV3StructureKind => 'Тип структуры';

  @override
  String get sellerProfileV3EditBio => 'Обо мне';

  @override
  String get sellerProfileV3BioNoContacts =>
      'Номер телефона, ссылки и адрес писать нельзя.';

  @override
  String get sellerProfileV3EditCases => 'Количество дел';

  @override
  String get sellerProfileV3CasesTotal => 'Всего дел';

  @override
  String get sellerProfileV3CasesWon => 'Выиграно полностью';

  @override
  String get sellerProfileV3CasesPartial => 'Выиграно частично';

  @override
  String get sellerProfileV3CasesHint => 'Клиенты видят это в вашем профиле.';

  @override
  String get sellerProfileV3AreasAdd => 'Добавить';

  @override
  String get sellerProfileV3AreasEmpty =>
      'Направления не выбраны. Клиенты ищут специалиста по направлению.';

  @override
  String get sellerProfileV3AreasAll => 'Выбрать все';

  @override
  String get sellerProfileV3RegionField => 'Область';

  @override
  String get sellerProfileV3AccountSaveFailed =>
      'Профессиональные данные сохранены, а имя, email или фото — нет. Попробуйте ещё раз.';

  @override
  String get sellerProfileV3AvailDefault =>
      'Сейчас действует стандартный график. Сохраните свой — он будет виден клиентам и учтётся в сроках ответа.';

  @override
  String get sellerProfileV3DeadlinesHint =>
      'Сроки считаются только в рабочее время.';

  @override
  String get sellerProfileV3TimeStart => 'Начало работы';

  @override
  String get sellerProfileV3TimeEnd => 'Конец работы';

  @override
  String get sellerProfileV3TimeOrder => 'Конец должен быть позже начала';

  @override
  String get sellerProfileV3DlManualText => 'Клиент сам выбрал вас';

  @override
  String get sellerProfileV3DlSosText => 'Запрос срочной помощи';

  @override
  String get sellerProfileV3DeadlineCustom => 'Другое значение, мин';

  @override
  String get sellerProfileV3LicApprovedText =>
      'Стаж адвоката отображается в вашем профиле';

  @override
  String get sellerProfileV3ReviewPendingText =>
      'Сообщим, когда будет результат';

  @override
  String get sellerProfileV3LicChangesText =>
      'Прочтите комментарий и отправьте удостоверение снова';

  @override
  String get sellerProfileV3LicRejectedText =>
      'Прочтите причину и отправьте новое удостоверение';

  @override
  String get sellerProfileV3LicNotSubmittedText =>
      'Загрузите удостоверение. После проверки стаж появится в профиле';

  @override
  String get sellerProfileV3OperatorNote => 'Комментарий оператора';

  @override
  String sellerProfileV3YearsMonths(int years, int months) {
    return '$years г. $months мес.';
  }

  @override
  String sellerProfileV3Years(int years) {
    return '$years г.';
  }

  @override
  String sellerProfileV3Months(int months) {
    return '$months мес.';
  }

  @override
  String sellerProfileV3PeriodsN(int n) {
    return 'Периодов: $n';
  }

  @override
  String get sellerProfileV3PickDate => 'Выберите дату';

  @override
  String get sellerProfileV3FilterReturned => 'Возвращены';

  @override
  String get sellerProfileV3AchApprovedText => 'Видно в вашем профиле';

  @override
  String get sellerProfileV3ReviewSteps => 'Этапы проверки';

  @override
  String get sellerProfileV3ChangesText =>
      'Прочтите комментарий, исправьте и отправьте снова';

  @override
  String get sellerProfileV3RejectedText => 'Эта запись не принята';

  @override
  String get sellerProfileV3ExpCancelTitle => 'Отменить проверку?';

  @override
  String get sellerProfileV3ExpCancelText =>
      'Отправленная правка удалится. Подтверждённые данные не изменятся.';

  @override
  String sellerProfileV3VerifyLead(int done, int total) {
    return 'Выполнено $done из $total шагов. После подтверждения клиенты смогут оформлять у вас заказы.';
  }

  @override
  String get sellerProfileV3VerifyDoneLead =>
      'Все шаги выполнены. Отправьте заявку на проверку. Tezkor Himoya рассмотрит её в течение 24 часов.';

  @override
  String get sellerProfileV3VerifySentTitle => 'Отправлено на проверку';

  @override
  String get sellerProfileV3VerifySentText =>
      'Рассмотрим в течение 24 часов и сообщим';

  @override
  String get sellerProfileV3StepIdentity => 'Подтверждение личности';

  @override
  String get sellerProfileV3PublicLead => 'Так ваш профиль видят клиенты';

  @override
  String get sellerProfileV3PublicHiddenTitle =>
      'Клиенты пока не видят ваш профиль';

  @override
  String get sellerProfileV3PublicHiddenText =>
      'Он появится в списке специалистов после подтверждения. Ниже показано, как он будет выглядеть.';

  @override
  String sellerProfileV3Minutes(int n) {
    return '$n мин';
  }

  @override
  String get sellerProfileV3EditPersonal => 'Личные данные';

  @override
  String get sellerProfileV3FieldLastName => 'Фамилия';

  @override
  String get sellerProfileV3FieldFirstName => 'Имя';

  @override
  String get sellerProfileV3FieldMiddleName => 'Отчество';

  @override
  String get sellerProfileV3OptionalHint => 'Необязательно';

  @override
  String get sellerProfileV3LastNameRequired => 'Введите фамилию';

  @override
  String get sellerProfileV3FirstNameRequired => 'Введите имя';

  @override
  String sellerProfileV3NameShown(String name) {
    return 'В профиле: $name';
  }

  @override
  String get sellerProfileV3EmailHint => 'name@mail.uz';

  @override
  String get sellerProfileV3EmailNote => 'Email не виден клиентам.';

  @override
  String sellerProfileV3Completeness(String percent) {
    return 'Профиль заполнен на $percent';
  }

  @override
  String get sellerProfileV3CompletenessDone => 'Профиль заполнен полностью';

  @override
  String get sellerProfileV3CompletenessDoneText =>
      'Клиенты видят полный профиль.';

  @override
  String get sellerProfileV3CompletenessMissing => 'Не заполнено';

  @override
  String sellerProfileV3CompletenessGo(String item) {
    return '$item: заполнить';
  }

  @override
  String get sellerProfileV3ItemPhoto => 'Фото';

  @override
  String get sellerProfileV3ItemEmail => 'Email';

  @override
  String get sellerProfileV3ItemRegion => 'Регион';

  @override
  String get sellerProfileV3ItemLanguages => 'Языки';

  @override
  String get sellerProfileV3ItemLicense => 'Удостоверение';

  @override
  String get sellerProfileV3ItemAreas => 'Направления';

  @override
  String get sellerProfileV3ItemBio => 'О себе';

  @override
  String get sellerProfileV3Preview => 'Просмотр';

  @override
  String get sellerProfileV3PreviewDraftTitle => 'С несохранёнными изменениями';

  @override
  String get sellerProfileV3PreviewDraftText =>
      'После сохранения клиенты увидят профиль так.';

  @override
  String get sellerProfileV3PreviewBack => 'Вернуться к правке';

  @override
  String get sellerProfileV3StatNew => 'Новый';

  @override
  String get sellerProfileV3StatReviews => 'Отзывы';

  @override
  String get sellerProfileV3StatExperience => 'Опыт работы';

  @override
  String sellerProfileV3StatYears(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n года',
      many: '$n лет',
      few: '$n года',
      one: '$n год',
    );
    return '$_temp0';
  }

  @override
  String get sellerProfileV3ShowcaseTitle => 'Так вас видят клиенты';

  @override
  String get sellerProfileV3ShowcaseView => 'Открыть';

  @override
  String get sellerProfileV3VerifiedAdvocate =>
      'Адвокат, проверенный Tezkor Himoya';

  @override
  String get sellerProfileV3VerifiedLawyer =>
      'Юрист, проверенный Tezkor Himoya';

  @override
  String get sellerProfileV3StatAchievements => 'Подтверждённые достижения';

  @override
  String get sellerProfileV3BioLabel => 'Коротко для клиентов';

  @override
  String sellerProfileV3ShowcaseOrders(int count) {
    return 'Выполнено заказов: $count';
  }

  @override
  String get sellerProfileV3ShowcaseNoOrders => 'Пока нет выполненных заказов';

  @override
  String sellerProfileV3ShowcaseAchievements(int count) {
    return 'Подтверждено достижений: $count';
  }

  @override
  String sellerServicesCfgGateTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count правила не принято',
      many: '$count правил не принято',
      few: '$count правила не приняты',
      one: '$count правило не принято',
    );
    return '$_temp0';
  }

  @override
  String get sellerServicesCfgGateText =>
      'Пока вы их не примете, услугу нельзя включить.';

  @override
  String get sellerServicesCfgGateAction => 'Просмотреть';

  @override
  String get sellerServicesCfgGateError =>
      'Не удалось загрузить статус правил. Он будет проверен при включении услуги.';

  @override
  String get sellerServicesCfgReviewLead =>
      'Каждый исполнитель принимает правила сам. Пока новая версия не принята, услуги нельзя включить.';

  @override
  String get sellerServicesCfgReviewDoneText =>
      'Ранее активные услуги восстановятся сами.';

  @override
  String sellerServicesCfgReviewDevice(String device) {
    return 'Принятие запишется с именем устройства: $device';
  }

  @override
  String get sellerServicesCfgOwnerRulesNote =>
      'Участник должен сам принять новые правила услуг. Пока он их не примет, услугу нельзя включить.';

  @override
  String get sellerServicesCfgSearchHint => 'Поиск по моим услугам';

  @override
  String get sellerServicesV3Title => 'Мои услуги';

  @override
  String sellerServicesV3Count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count услуги',
      many: '$count услуг',
      few: '$count услуги',
      one: '$count услуга',
    );
    return '$_temp0';
  }

  @override
  String sellerServicesV3VisibleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'клиенты видят $count',
      zero: 'клиенты пока не видят ни одной',
    );
    return '$_temp0';
  }

  @override
  String get sellerServicesV3AllVisible => 'клиенты видят все';

  @override
  String get sellerServicesV3GroupHidden => 'Клиенты не видят';

  @override
  String get sellerServicesV3GroupVisible => 'Клиенты видят';

  @override
  String get sellerServicesV3GroupPaused => 'На паузе';

  @override
  String get sellerServicesV3EmptyTitle => 'Вы ещё не добавили услуги';

  @override
  String get sellerServicesV3EmptyText =>
      'Услуги добавляются в веб-кабинете. Добавленные услуги появятся здесь.';

  @override
  String get sellerServicesV3SetupTitle => 'Настройка не завершена';

  @override
  String get sellerServicesV3SetupText =>
      'Настройки услуги завершаются в веб-кабинете.';

  @override
  String get sellerServicesV3RulesTitle => 'Новые правила не приняты';

  @override
  String get sellerServicesV3RulesText =>
      'Пока вы их не примете, клиенты не видят услугу.';

  @override
  String get sellerServicesV3RulesSoonText =>
      'Если их не принять, клиенты могут перестать видеть услугу.';

  @override
  String get sellerServicesV3RulesFix => 'Посмотреть и принять правила';

  @override
  String get sellerServicesV3InactiveTitle => 'Не активна';

  @override
  String get sellerServicesV3Activate => 'Включить';

  @override
  String get sellerServicesV3CatalogOffTitle => 'Остановлена в каталоге';

  @override
  String get sellerServicesV3CatalogOffText =>
      'Tezkor Himoya временно остановил эту услугу. Изменить её нельзя.';

  @override
  String get sellerServicesV3UnverifiedTitle => 'Профиль не подтверждён';

  @override
  String get sellerServicesV3UnverifiedText =>
      'После подтверждения клиенты увидят услугу.';

  @override
  String get sellerServicesV3OtherTitle => 'Пока не видна клиентам';

  @override
  String get sellerServicesV3OtherText =>
      'Чтобы узнать причину, напишите в поддержку.';

  @override
  String get sellerServicesV3Support => 'Написать в поддержку';

  @override
  String get sellerServicesV3VerifyTitle => 'Ваш профиль ещё не подтверждён';

  @override
  String get sellerServicesV3VerifyText =>
      'После подтверждения клиенты увидят ваши услуги.';

  @override
  String get sellerServicesV3VerifyAction => 'Пройти проверку';

  @override
  String get sellerServicesV3ActionPause => 'Поставить на паузу';

  @override
  String get sellerServicesV3ActionHide => 'Сделать неактивной';

  @override
  String get sellerServicesV3StatusActiveHint =>
      'Клиенты видят услугу и могут заказать';

  @override
  String get sellerServicesV3StatusPausedHint => 'Временно без новых заказов';

  @override
  String get sellerServicesV3StatusInactiveHint => 'Клиенты не видят услугу';

  @override
  String get sellerServicesV3ErrRules => 'Сначала примите правила услуги.';

  @override
  String get sellerServicesV3ConfigOffFailed =>
      'Статус сохранён, но клиенты ещё могут видеть услугу. Попробуйте ещё раз чуть позже.';

  @override
  String get sellerServicesV3Close => 'Закрыть';

  @override
  String get sellerServicesV3RulesSheetTitle => 'Правила услуги';

  @override
  String get sellerServicesV3RulesLead =>
      'Чтобы включить услугу, прочитайте каждое правило и нажмите «Принимаю».';

  @override
  String sellerServicesV3RulesPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нужно принять $count правила',
      many: 'Нужно принять $count правил',
      few: 'Нужно принять $count правила',
      one: 'Нужно принять $count правило',
    );
    return '$_temp0';
  }

  @override
  String get sellerServicesV3RulesPendingText =>
      'Прочитайте каждое. Принятие записывается с датой и устройством.';

  @override
  String get sellerServicesV3RulesDone => 'Все правила приняты';

  @override
  String get sellerServicesV3RulesDoneText => 'Теперь услугу можно включить.';

  @override
  String get sellerServicesV3RulesEmpty =>
      'Сейчас нет правил, которые нужно принять.';

  @override
  String sellerServicesV3RuleVersion(String version) {
    return 'Версия $version';
  }

  @override
  String sellerServicesV3RuleSince(String date) {
    return 'Действует с $date';
  }

  @override
  String sellerServicesV3RuleFrom(String date) {
    return 'Вступает в силу $date';
  }

  @override
  String get sellerServicesV3RuleScopeService => 'Для этой услуги';

  @override
  String get sellerServicesV3RuleScopeCategory => 'Для категории услуг';

  @override
  String get sellerServicesV3RuleScopeGlobal => 'Для всех услуг';

  @override
  String get sellerServicesV3RuleAccepted => 'Принято';

  @override
  String sellerServicesV3RuleAcceptedAt(String date) {
    return 'Принято $date';
  }

  @override
  String get sellerServicesV3RuleAccept => 'Принимаю';

  @override
  String get sellerServicesV3RuleShow => 'Показать текст';

  @override
  String get sellerServicesV3RuleHide => 'Скрыть текст';

  @override
  String get sellerServicesV3RuleNoBody => 'Текст правила не указан.';

  @override
  String get sellerServicesV3RuleAcceptFailed =>
      'Не удалось принять. Попробуйте ещё раз.';

  @override
  String get sellerServicesV3RulesReady => 'Готово';

  @override
  String get sellerServicesV3SearchEmpty => 'Такой услуги не нашлось.';

  @override
  String get sellerServicesV3LockTitle => 'Услуги откроются после проверки';

  @override
  String get sellerServicesV3LockText =>
      'Когда аккаунт подтвердят, ваши услуги появятся здесь.';

  @override
  String get sellerServicesV3AcceptAllTitle => 'Приём заказов';

  @override
  String get sellerServicesV3AcceptAllOn =>
      'Вам приходят новые заказы и срочные запросы.';

  @override
  String get sellerServicesV3AcceptAllOff =>
      'Включена пауза. Новые заказы и срочные запросы не приходят.';

  @override
  String get sellerServicesV3AcceptAllSavedOn => 'Приём заказов включён';

  @override
  String get sellerServicesV3AcceptAllSavedOff =>
      'Пауза включена. Новых заказов не будет.';

  @override
  String get sellerServicesV3RulesRow => 'Правила услуги';

  @override
  String get sellerServicesV3RulesView => 'Посмотреть правила';

  @override
  String get sellerServicesV3StateRules => 'Правила не приняты';

  @override
  String get sellerServicesV3LockRules =>
      'Чтобы включить услугу, сначала примите правила.';

  @override
  String get sellerServicesV3FilterEmpty => 'Нет услуг с этим статусом';

  @override
  String get sellerServicesV3Chats => 'Чаты по этой услуге';

  @override
  String get sellerServicesV3ChatClient => 'Клиент';

  @override
  String get sellerStatsTitle => 'Мои результаты';

  @override
  String get sellerStatsClients => 'Клиенты';

  @override
  String get sellerStatsOrders => 'Заказы';

  @override
  String get sellerStatsRating => 'Рейтинг';

  @override
  String get sellerStatsRatingNew => 'Новый';

  @override
  String sellerStatsClientsA11y(String count, int added) {
    return 'Клиенты: $count. Новых за последние 8 недель: $added';
  }

  @override
  String sellerStatsOrdersA11y(String count, int recent) {
    return 'Заказы: $count. За последние 8 недель: $recent';
  }

  @override
  String sellerStatsRatingA11y(String rating, int reviews) {
    return 'Рейтинг: $rating. Оценок: $reviews';
  }

  @override
  String get sellerStatsRatingNewA11y => 'Рейтинг: пока без оценок';

  @override
  String get sellerStatsRatingUnknownA11y => 'Рейтинг: пока нет данных';

  @override
  String sellerStatsPageClientsRecent(int count) {
    return 'Новых клиентов за 8 недель: $count';
  }

  @override
  String sellerStatsPageOrdersRecent(int count) {
    return 'Заказов за 8 недель: $count';
  }

  @override
  String get sellerStatsPageWeeksAgo => '8 недель назад';

  @override
  String get sellerStatsPageThisWeek => 'Эта неделя';

  @override
  String get sellerStatsPageClientsList => 'Ваши клиенты';

  @override
  String get sellerStatsPageOrdersList => 'Ваши заказы';

  @override
  String sellerStatsPageClientOrders(int count) {
    return 'Заказов: $count';
  }

  @override
  String sellerStatsPageClientLast(String date) {
    return 'Последний: $date';
  }

  @override
  String get sellerStatsPageClientNoName => 'Клиент';

  @override
  String get sellerStatsPageClientsEmptyTitle => 'Клиентов пока нет';

  @override
  String get sellerStatsPageClientsEmptyText =>
      'Клиенты появятся здесь после первого принятого заказа.';

  @override
  String get sellerStatsPageOrdersEmptyTitle => 'Заказов пока нет';

  @override
  String get sellerStatsPageOrdersEmptyText =>
      'Здесь появятся принятые заказы.';

  @override
  String get sellerStatsPageRatingNote =>
      'Рейтинг рассчитывает Tezkor Himoya: по оценкам клиентов, завершённым работам, скорости ответа и подтверждённому опыту.';

  @override
  String get sellerStatsPageRatingNewNote =>
      'Рейтинг появится здесь, когда клиенты начнут оценивать вашу работу.';

  @override
  String sellerStatsPageCappedNote(int count) {
    return 'В списке последние заказы: $count';
  }

  @override
  String get sellerStatsPageLocked =>
      'Результаты откроются после подтверждения аккаунта.';

  @override
  String sellerStatsPageOpenA11y(String title) {
    return '$title: подробнее';
  }

  @override
  String get sellerStatsBreakdownTitle => 'Из чего складывается рейтинг';

  @override
  String get sellerStatsBreakdownLead =>
      'Рейтинг считается только по реальным завершённым услугам. Подтяните слабые факторы, и вы подниметесь в списке.';

  @override
  String get sellerStatsFactorClientReviews => 'Оценки клиентов';

  @override
  String get sellerStatsFactorCompletion => 'Завершённые заказы';

  @override
  String get sellerStatsFactorAcceptance => 'Доля принятых';

  @override
  String get sellerStatsFactorResponse => 'Скорость ответа';

  @override
  String get sellerStatsFactorExperience => 'Подтверждённый опыт';

  @override
  String get sellerStatsFactorAchievements => 'Подтверждённые достижения';

  @override
  String get sellerStatsFactorSla => 'Соблюдение сроков';

  @override
  String get sellerStatsFactorComplaints => 'Обоснованные жалобы';

  @override
  String get sellerStatsFactorCancellations => 'Отмены и неответы';

  @override
  String get sellerStatsFactorOther => 'Другой фактор';

  @override
  String get sellerStatsHintClientReviews =>
      'Оценки клиентов после завершённых услуг';

  @override
  String get sellerStatsHintCompletion => 'Сколько начатых заказов завершено';

  @override
  String get sellerStatsHintAcceptance =>
      'Сколько присланных заказов вы приняли';

  @override
  String get sellerStatsHintResponse =>
      'Как быстро вы отвечаете на новый заказ';

  @override
  String get sellerStatsHintExperience =>
      'Опыт по категориям, подтверждённый колл-центром';

  @override
  String get sellerStatsHintAchievements =>
      'Полные и частичные победы, подтверждённые колл-центром';

  @override
  String sellerStatsWeight(String percent) {
    return 'вес $percent';
  }

  @override
  String sellerStatsFactorA11y(String factor, int score) {
    return '$factor: $score из 100';
  }

  @override
  String get sellerStatsColdStart =>
      'Пока оценок мало, доля «Оценок клиентов» считается по другим факторам. Выполняйте первые заказы вовремя и качественно.';

  @override
  String get sellerStatsPenalties => 'Штрафы';

  @override
  String get sellerStatsNoPenalties =>
      'Штрафов нет. Обоснованных жалоб не было.';

  @override
  String sellerStatsPenComplaints(int count) {
    return 'Обоснованные жалобы: $count';
  }

  @override
  String sellerStatsPenPointsA11y(String points) {
    return 'снято баллов: $points';
  }

  @override
  String get sellerStatsFactsTitle => 'Показатели';

  @override
  String get sellerStatsRanking => 'Балл для места в списке';

  @override
  String get sellerStatsRankingNote =>
      'От этого балла зависит ваше место в списке специалистов';

  @override
  String get sellerStatsCompleted => 'Завершённые заказы';

  @override
  String sellerStatsCompletedValue(int done, int total) {
    return '$done / $total';
  }

  @override
  String get sellerStatsCompletedNote => 'Сколько закрытых заказов завершено';

  @override
  String get sellerStatsResponse => 'Среднее время ответа';

  @override
  String sellerStatsMinutes(int count) {
    return '$count мин';
  }

  @override
  String sellerStatsHours(String hours) {
    return '$hours ч';
  }

  @override
  String get sellerStatsExperience => 'Подтверждённый опыт';

  @override
  String sellerStatsYears(String years) {
    return '$years г.';
  }

  @override
  String get sellerStatsNoExperience => 'Пока не подтверждён';

  @override
  String sellerStatsCalculatedAt(String date) {
    return 'Рассчитан: $date';
  }

  @override
  String sellerStatsPolicy(String version) {
    return 'Правила рейтинга v$version';
  }

  @override
  String sellerStatsStarsRowA11y(int stars, int count) {
    return '$stars из 5: оценок $count';
  }

  @override
  String get sellerStatsReply => 'Ваш ответ';

  @override
  String get sellerStatsOverview => 'Обзор';

  @override
  String get sellerStatsTotalOrders => 'Всего заказов';

  @override
  String sellerStatsTotalRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count за 8 недель',
    );
    return '$_temp0';
  }

  @override
  String get sellerStatsStageNew => 'Новые';

  @override
  String get sellerStatsStageActive => 'В работе';

  @override
  String get sellerStatsStageDone => 'Завершены';

  @override
  String get sellerStatsStageCancelled => 'Отменены';

  @override
  String get sellerStatsWeekly => 'Заказы по неделям';

  @override
  String get sellerStatsDoneRate => 'Выполнение';

  @override
  String get sellerStatsEmptyChart => 'Пока нет данных';

  @override
  String get sellerStatsPeriod => 'Последние 8 недель';

  @override
  String get sellerTourTitle => 'Коротко покажу ваше рабочее место';

  @override
  String get sellerTourText =>
      'Покажу самые нужные места. Это займёт меньше минуты.';

  @override
  String get sellerTourTextLimited =>
      'Сначала пройдите проверку. Покажу, с чего начать.';

  @override
  String get sellerTourStart => 'Покажите';

  @override
  String get sellerTourNext => 'Далее';

  @override
  String get sellerTourDone => 'Понятно';

  @override
  String get sellerTourAiText =>
      'Это TH AI, ваш помощник. Он ответит на любой ваш вопрос и ускорит вашу работу.';

  @override
  String get sellerTourSectionsText =>
      'Здесь ваши рабочие инструменты. Клиенты, задачи и файлы открываются одним нажатием.';

  @override
  String get sellerTourVerifyText =>
      'Сначала пройдите проверку. Заполните шаги и отправьте на проверку. После подтверждения клиенты смогут делать вам заказы.';

  @override
  String get sellerTourPrepText =>
      'Пока идёт проверка, заполните профиль. Клиенты увидят ваш график и опыт.';

  @override
  String get sellerTourOrdersTabText =>
      'Сюда приходят заказы клиентов. Откройте новый заказ, чтобы принять или отклонить его.';

  @override
  String get sellerTourServicesTabText =>
      'Здесь ваши услуги. Здесь вы выбираете, какие услуги видят клиенты.';

  @override
  String get sellerV3KitTabServices => 'Мои услуги';

  @override
  String get sellerV3KitLockOrdersTitle => 'Заказы откроются после проверки';

  @override
  String get sellerV3KitLockOrdersText =>
      'Когда аккаунт пройдёт проверку, клиенты смогут оформлять у вас заказы. Завершите оставшиеся шаги.';

  @override
  String get sellerV3KitLockChatsTitle => 'Сообщения откроются после проверки';

  @override
  String get sellerV3KitLockChatsText =>
      'Когда аккаунт подтвердят, здесь будет переписка с клиентами.';

  @override
  String get sellerV3KitLockChatsClosedTitle => 'Сообщения пока закрыты';

  @override
  String get sellerV3KitLockChatsClosedText =>
      'Сообщения для вашего аккаунта временно закрыты. Если есть вопросы, напишите в поддержку.';

  @override
  String get sellerV3KitLockSupportAction => 'Написать в поддержку';

  @override
  String get sellerV3KitLockAiTitle => 'TH AI откроется после проверки';

  @override
  String get sellerV3KitLockAiText =>
      'Когда ваш аккаунт пройдёт проверку, TH AI поможет с вопросами по делам и законам. Завершите оставшиеся шаги.';

  @override
  String get sellerWorkTitle => 'Запросы';

  @override
  String get sellerWorkMyCases => 'Мои дела';

  @override
  String get sellerWorkNotAvailable => 'Этот раздел вам недоступен.';

  @override
  String get sellerWorkFileUnavailable =>
      'Этот файл нельзя открыть в приложении.';

  @override
  String get sellerWorkRemove => 'Убрать';

  @override
  String get sellerWorkAccept => 'Принять';

  @override
  String get sellerWorkDecline => 'Отклонить';

  @override
  String get sellerWorkAccepted => 'Принято';

  @override
  String get sellerWorkDeclined => 'Отклонено';

  @override
  String get sellerWorkOrderTaken => 'Этот заказ уже взял другой исполнитель';

  @override
  String get sellerWorkOrderExpired =>
      'Время на ответ истекло. Заказ передадут другому специалисту';

  @override
  String get sellerWorkOrderForbidden =>
      'У вас нет прав работать с этим заказом';

  @override
  String get sellerWorkRespondOver => 'Время ответа истекло';

  @override
  String get sellerWorkDeclineLead =>
      'Выберите причину. Клиент её не увидит, она нужна только для аналитики.';

  @override
  String get sellerWorkDeclineNote => 'Комментарий (необязательно)';

  @override
  String get sellerWorkDeclineNoteRequired => 'Комментарий (обязательно)';

  @override
  String get sellerWorkDeclineNotePh => 'Кратко поясните…';

  @override
  String get sellerWorkReasonCapacityOrConflict =>
      'Загруженность или конфликт интересов';

  @override
  String get sellerWorkReasonConflictOfInterest => 'Конфликт интересов';

  @override
  String get sellerWorkReasonNotMySpecialization => 'Не моя специализация';

  @override
  String get sellerWorkReasonBusy => 'Занят';

  @override
  String get sellerWorkReasonRegionFar => 'Регион далеко';

  @override
  String get sellerWorkReasonDocumentsInsufficient => 'Недостаточно документов';

  @override
  String get sellerWorkReasonPriorDispute => 'Ранее был спор с этим клиентом';

  @override
  String get sellerWorkReasonSickOrVacation => 'Болезнь / отпуск';

  @override
  String get sellerWorkReasonOther => 'Другое';

  @override
  String get sellerWorkOfferTitle => 'Предложение заказа';

  @override
  String get sellerWorkOfferGone => 'Это предложение больше недоступно';

  @override
  String get sellerWorkOfferGoneText => 'Возможно, заказ уже взят или закрыт.';

  @override
  String get sellerWorkOpenOrder => 'Открыть заказ';

  @override
  String get sellerWorkFactService => 'Услуга';

  @override
  String get sellerWorkFactArea => 'Направление';

  @override
  String get sellerWorkFactRegion => 'Регион';

  @override
  String get sellerWorkFactCreated => 'Создано';

  @override
  String get sellerWorkFactDeadline => 'Срок ответа';

  @override
  String get sellerWorkStageNew => 'Новые';

  @override
  String get sellerWorkStageActive => 'Активные';

  @override
  String get sellerWorkStageCompleted => 'Завершённые';

  @override
  String get sellerWorkEmptyTab => 'В этом разделе ничего нет';

  @override
  String get sellerWorkOrderTitle => 'Заказ';

  @override
  String get sellerWorkOrderMissingTitle => 'Заказ не найден';

  @override
  String get sellerWorkOrderMissingText =>
      'Заказы без подтверждения исполнителю не видны. После подтверждения заказ откроется здесь.';

  @override
  String get sellerWorkPhasePending => 'Ожидает подтверждения';

  @override
  String get sellerWorkPhaseInProgress => 'В работе';

  @override
  String get sellerWorkPhaseReview => 'Отмена на рассмотрении';

  @override
  String get sellerWorkPhaseCompleted => 'Завершён';

  @override
  String get sellerWorkPhaseRated => 'Оценён';

  @override
  String get sellerWorkPhaseCancelled => 'Отменён';

  @override
  String get sellerWorkPhaseAccepting => 'Ждём вашего ответа';

  @override
  String get sellerWorkResolutionNote =>
      'По заказу ожидается решение колл-центра.';

  @override
  String get sellerWorkStartTitle => 'Начать работу';

  @override
  String get sellerWorkStartWhatTitle => 'Что произойдёт после старта';

  @override
  String get sellerWorkStartWhatChecklist => 'Чек-лист больше не меняется';

  @override
  String get sellerWorkStartWhatChat => 'Откроется чат услуги';

  @override
  String get sellerWorkStartWhatDeadline => 'Пойдёт срок выполнения';

  @override
  String get sellerWorkStartWhatNotify => 'Клиент получит уведомление';

  @override
  String sellerWorkStartDuration(String duration) {
    return 'Срок выполнения: $duration';
  }

  @override
  String get sellerWorkStartConfirmTitle => 'Начать работу сейчас?';

  @override
  String get sellerWorkStartConfirm => 'Да, начать';

  @override
  String get sellerWorkStartDoneTitle => 'Работа начата';

  @override
  String sellerWorkStartDoneDue(String date) {
    return 'Срок сдачи: $date.';
  }

  @override
  String get sellerWorkStartError =>
      'Не удалось начать работу. Попробуйте ещё раз.';

  @override
  String sellerWorkDurationMinute(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n минуты',
      many: '$n минут',
      few: '$n минуты',
      one: '$n минута',
    );
    return '$_temp0';
  }

  @override
  String sellerWorkDurationHour(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n часа',
      many: '$n часов',
      few: '$n часа',
      one: '$n час',
    );
    return '$_temp0';
  }

  @override
  String sellerWorkDurationDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0';
  }

  @override
  String sellerWorkDurationWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n недели',
      many: '$n недель',
      few: '$n недели',
      one: '$n неделя',
    );
    return '$_temp0';
  }

  @override
  String sellerWorkDurationMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n месяца',
      many: '$n месяцев',
      few: '$n месяца',
      one: '$n месяц',
    );
    return '$_temp0';
  }

  @override
  String get sellerWorkDurationBusiness => 'рабочие дни (пн–пт)';

  @override
  String get sellerWorkDurationCalendar => 'календарные дни';

  @override
  String get sellerWorkDurationStarts =>
      'Срок считается с момента, когда исполнитель начал работу.';

  @override
  String get sellerWorkChecklistTitle => 'Чек-лист';

  @override
  String get sellerWorkChecklistLead =>
      'Выполните каждый пункт или пропустите его с причиной. Клиент сразу видит изменения.';

  @override
  String sellerWorkChecklistProgress(int done, int total) {
    return 'Выполнено $done из $total';
  }

  @override
  String sellerWorkChecklistProgressRequired(int done, int total) {
    return 'Обязательные: $done из $total';
  }

  @override
  String get sellerWorkChecklistLocked =>
      'Заказ завершён. Чек-лист больше не меняется.';

  @override
  String get sellerWorkChecklistPaused =>
      'Пока запрос на отмену рассматривается, пункты менять нельзя.';

  @override
  String get sellerWorkChecklistStatusPending => 'Ожидает';

  @override
  String get sellerWorkChecklistStatusDone => 'Выполнено';

  @override
  String get sellerWorkChecklistStatusSkipped => 'Пропущено с причиной';

  @override
  String get sellerWorkChecklistMarkRequired => 'Обязательный';

  @override
  String get sellerWorkChecklistMarkComment => 'Нужен комментарий';

  @override
  String get sellerWorkChecklistMarkFile => 'Нужен файл';

  @override
  String get sellerWorkChecklistMarkImage => 'Нужно фото';

  @override
  String get sellerWorkChecklistStatusLabel => 'Статус';

  @override
  String get sellerWorkChecklistOptDone => 'Выполнено';

  @override
  String get sellerWorkChecklistOptSkip => 'Пропустить';

  @override
  String get sellerWorkChecklistOptPending => 'Ещё не выполнено';

  @override
  String get sellerWorkChecklistComment => 'Комментарий';

  @override
  String get sellerWorkChecklistCommentRequired => 'Комментарий (обязательно)';

  @override
  String get sellerWorkChecklistReason => 'Причина пропуска (обязательно)';

  @override
  String get sellerWorkChecklistCommentPh =>
      'Например: договор проверен, найдено 3 риска';

  @override
  String get sellerWorkChecklistReasonPh =>
      'Например: клиент не предоставил этот документ';

  @override
  String get sellerWorkChecklistFiles => 'Файлы';

  @override
  String get sellerWorkChecklistImages => 'Фото';

  @override
  String get sellerWorkChecklistAttach => 'Прикрепить файл';

  @override
  String get sellerWorkChecklistAttachImage => 'Добавить фото';

  @override
  String sellerWorkChecklistFilesHint(int mb) {
    return 'Файлы также попадут в чат заказа. Каждый до $mb МБ.';
  }

  @override
  String sellerWorkChecklistUploadHint(int mb) {
    return 'Каждый файл до $mb МБ.';
  }

  @override
  String get sellerWorkChecklistNoRoom =>
      'Чтобы прикрепить файл, нужен чат заказа.';

  @override
  String get sellerWorkChecklistNeedReason =>
      'Чтобы пропустить пункт, напишите причину.';

  @override
  String get sellerWorkChecklistNeedComment =>
      'Для этого пункта нужен комментарий.';

  @override
  String get sellerWorkChecklistNeedFile =>
      'Прикрепите к этому пункту хотя бы один файл.';

  @override
  String get sellerWorkChecklistNeedImage =>
      'Для этого пункта добавьте хотя бы одно фото.';

  @override
  String get sellerWorkChecklistNoSkipRequired =>
      'Обязательный пункт нельзя пропустить. Выполните его.';

  @override
  String sellerWorkChecklistSaved(String title) {
    return 'Пункт «$title» сохранён';
  }

  @override
  String get sellerWorkChecklistSaveError =>
      'Не удалось сохранить пункт. Попробуйте ещё раз.';

  @override
  String sellerWorkTooBig(int mb) {
    return 'Файлы больше $mb МБ не добавлены.';
  }

  @override
  String get sellerWorkPausedHint => 'Работа временно приостановлена';

  @override
  String get sellerWorkCompleteTitle => 'Завершить работу с результатом';

  @override
  String get sellerWorkCompleteLead =>
      'Напишите клиенту результат или прикрепите файл. После завершения у клиента откроется 15-минутное окно оценки.';

  @override
  String get sellerWorkCompleteTextLabel => 'Текст результата';

  @override
  String get sellerWorkCompleteTextPh =>
      'Например: консультация проведена, письменное заключение подготовлено и приложено';

  @override
  String get sellerWorkCompleteFilesLabel => 'Файлы результата';

  @override
  String get sellerWorkCompleteNoRoom =>
      'Чтобы прикрепить файл, должен быть открыт чат заказа. Пока напишите только текст.';

  @override
  String sellerWorkCompleteFilesHint(int n, int mb) {
    return 'До $n файлов, каждый до $mb МБ. Файлы также появятся в чате заказа.';
  }

  @override
  String get sellerWorkCompleteRequired =>
      'Чтобы завершить, напишите результат или прикрепите файл.';

  @override
  String get sellerWorkCompleteCaption => 'Результат работы';

  @override
  String get sellerWorkCompleteConfirm => 'Завершить с результатом';

  @override
  String get sellerWorkCompleteError =>
      'Не удалось завершить. Попробуйте ещё раз.';

  @override
  String get sellerWorkCompletePendingTitle =>
      'Перед завершением выполните обязательные пункты';

  @override
  String sellerWorkCompletePendingCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n обязательного пункта ещё не выполнены и не пропущены с причиной.',
      many:
          '$n обязательных пунктов ещё не выполнены и не пропущены с причиной.',
      few: '$n обязательных пункта ещё не выполнены и не пропущены с причиной.',
      one: '$n обязательный пункт ещё не выполнен и не пропущен с причиной.',
    );
    return '$_temp0';
  }

  @override
  String sellerWorkCompleteBlockedItem(int n) {
    return 'Пункт $n';
  }

  @override
  String get sellerWorkCompleteDone => 'Заказ завершён';

  @override
  String get sellerWorkCompleteDoneTitle => 'Результат передан';

  @override
  String get sellerWorkCompleteDoneText =>
      'Клиент посмотрит результат и оценит работу.';

  @override
  String get sellerWorkCancelProblemTitle => 'Возникла проблема?';

  @override
  String get sellerWorkCancelProblemLead =>
      'Если работу нельзя продолжить, запросите отмену. Оператор рассмотрит запрос.';

  @override
  String get sellerWorkCancelRequest => 'Запросить отмену';

  @override
  String get sellerWorkCancelDialogTitle => 'Запрос на отмену заказа';

  @override
  String get sellerWorkCancelDialogLead =>
      'Начатую работу нельзя отменить самостоятельно. Подробно опишите причину. Оператор рассмотрит её, а до решения срок приостанавливается.';

  @override
  String get sellerWorkCancelReasonPh =>
      'Например: клиент не даёт нужные документы, я просил трижды';

  @override
  String sellerWorkCancelReasonShort(int n) {
    return 'Опишите причину подробнее: не меньше $n символов.';
  }

  @override
  String get sellerWorkCancelSubmit => 'Отправить запрос';

  @override
  String get sellerWorkCancelReviewTitle => 'Запрос на отмену рассматривается';

  @override
  String get sellerWorkCancelReviewSeller =>
      'Ваш запрос отправлен оператору. До решения срок приостановлен.';

  @override
  String get sellerWorkCancelReviewReason => 'Причина';

  @override
  String sellerWorkCancelReviewSent(String date) {
    return 'Отправлено: $date';
  }

  @override
  String get sellerWorkCancelResolvedNote => 'Комментарий оператора';

  @override
  String get sellerWorkOutcomeContinue => 'Работа продолжается.';

  @override
  String get sellerWorkOutcomeCancel => 'Заказ отменён.';

  @override
  String get sellerWorkOutcomeReassign => 'Заказ передан другому исполнителю.';

  @override
  String get sellerWorkOutcomeOther => 'Подробности решения смотрите в заказе.';

  @override
  String get sellerWorkCancelGroupChatText =>
      'Решение обсуждается в отдельном чате. Основной чат не меняется.';

  @override
  String get sellerWorkCancelOpenGroupChat => 'Открыть чат с оператором';

  @override
  String get sellerWorkCancelDiscussionClosed =>
      'Колл-центр закрыл обсуждение. Историю можно читать, новые сообщения отправить нельзя.';

  @override
  String get sellerWorkCancelDiscussionHistory => 'История обсуждения';

  @override
  String get sellerWorkCancelOrderTitle => 'Отмена заказа';

  @override
  String get sellerWorkCancelOrderLead =>
      'Заказ будет отменён. О дальнейших шагах сообщим отдельно.';

  @override
  String get sellerWorkCancelOrderConfirm => 'Да, отменить';

  @override
  String get sellerWorkResultTitle => 'Результат работы';

  @override
  String get sellerWorkFactClient => 'Клиент';

  @override
  String get sellerWorkFactPhone => 'Телефон';

  @override
  String get sellerWorkPhoneHidden => 'Скрыт';

  @override
  String get sellerWorkPhoneServiceClosed => 'Скрыт после завершения услуги';

  @override
  String get sellerWorkFactPackage => 'Пакет';

  @override
  String get sellerWorkFactChannel => 'Связь';

  @override
  String get sellerWorkFactContactSpeed => 'Скорость связи';

  @override
  String get sellerWorkFactTime => 'Удобное время';

  @override
  String get sellerWorkFactOrdered => 'Создан';

  @override
  String get sellerWorkFactStarted => 'Работа начата';

  @override
  String get sellerWorkFactDue => 'Срок сдачи';

  @override
  String get sellerWorkFactCompleted => 'Завершён';

  @override
  String get sellerWorkFactDuration => 'Срок выполнения';

  @override
  String get sellerWorkChannelChat => 'Чат';

  @override
  String get sellerWorkChannelAudio => 'Аудиозвонок';

  @override
  String get sellerWorkChannelVideo => 'Видеозвонок';

  @override
  String get sellerWorkChannelMeeting => 'Встреча';

  @override
  String get sellerWorkOpenChat => 'Открыть чат';

  @override
  String get sellerWorkViewChat => 'Посмотреть чат';

  @override
  String get sellerWorkUrgentEmptyTitle => 'Пока нет дел';

  @override
  String get sellerWorkUrgentEmptyText =>
      'Как только вас назначат на запрос Tezkor Advokat, он появится здесь.';

  @override
  String get sellerWorkUrgentUnavailable => 'Срочные дела вам недоступны.';

  @override
  String get sellerWorkKindVideoConsultation => 'Видеоконсультация с адвокатом';

  @override
  String get sellerWorkKindExpressVideoConsultation =>
      'Экспресс-видеоконсультация';

  @override
  String get sellerWorkKindTrafficAccidentConsultation => 'Консультация по ДТП';

  @override
  String get sellerWorkKindChatConsultation => 'Консультация в чате';

  @override
  String get sellerWorkKindSecondOpinionSingle =>
      'Второе мнение — один адвокат';

  @override
  String get sellerWorkKindSecondOpinionGroup =>
      'Второе мнение — группа адвокатов';

  @override
  String get sellerWorkKindUrgentConsultation => 'Срочная консультация';

  @override
  String get sellerWorkUrgentReadOnly => 'Только просмотр';

  @override
  String get sellerWorkUrgentJoinMeeting => 'Войти во встречу';

  @override
  String get sellerWorkUrgentJoinPending =>
      'Встреча откроется здесь, как только её запустит оператор.';

  @override
  String sellerWorkUrgentScheduledFor(String when) {
    return 'Назначено: $when';
  }

  @override
  String get sellerWorkUrgentScheduledLabel => 'Назначено';

  @override
  String get sellerWorkUrgentClientHidden => 'Имя клиента не передано';

  @override
  String get sellerWorkUrgentNoNeed => 'Клиент не оставил описания';

  @override
  String get sellerWorkUrgentDirections => 'Направления';

  @override
  String get sellerWorkUrgentAttachments => 'Вложения';

  @override
  String get sellerWorkUrgentVoice => 'Голосовое сообщение';

  @override
  String sellerWorkUrgentSeconds(int n) {
    return '$n сек';
  }

  @override
  String get sellerWorkUrgentPanel => 'Группа адвокатов';

  @override
  String sellerWorkUrgentLawyerCount(int n) {
    return '$n адвокатов';
  }

  @override
  String get sellerWorkUrgentOperator => 'Дежурный адвокат';

  @override
  String get sellerWorkUrgentAssigned => 'Назначенный адвокат';

  @override
  String sellerWorkUrgentMinutes(int n) {
    return '$n минут';
  }

  @override
  String get sellerWorkUrgentResult => 'Результат';

  @override
  String get sellerWorkUrgentNextAction => 'Следующий шаг';

  @override
  String get sellerWorkUrgentSla => 'Срок ответа';

  @override
  String get sellerWorkUrgentSlaOver => 'Срок истёк';

  @override
  String get sellerWorkUrgentCompleteChat => 'Завершить чат';

  @override
  String get sellerWorkUrgentCompleteConfirm =>
      'Завершить чат? После завершения отправка новых сообщений будет недоступна.';

  @override
  String get sellerWorkUrgentCompleteSummary => 'Итог';

  @override
  String get sellerWorkUrgentCompleteSummaryPh =>
      'Групповая чат-консультация завершена.';

  @override
  String get sellerWorkUrgentCompleted => 'Чат завершён';

  @override
  String get sellerWorkUrgentJoinFailed => 'Не удалось подключиться к встрече.';

  @override
  String get sellerWorkStatusOpenPool => 'В очереди';

  @override
  String get sellerWorkStatusClaimed => 'Взято в работу';

  @override
  String get sellerWorkStatusScheduled => 'Запланировано';

  @override
  String get sellerWorkStatusInProgress => 'В работе';

  @override
  String get sellerWorkStatusMeetingActive => 'Идёт встреча';

  @override
  String get sellerWorkStatusCompleted => 'Завершено';

  @override
  String get sellerWorkStatusCancelled => 'Отменено';

  @override
  String get sellerWorkStatusExpired => 'Истекло';

  @override
  String get sellerWorkStatusNew => 'Новое';

  @override
  String get sellerWorkStatusActive => 'Активно';

  @override
  String get sellerWorkStatusInvestigation => 'Следствие';

  @override
  String get sellerWorkStatusCourt => 'Суд';

  @override
  String get sellerWorkStatusAppeal => 'Апелляция';

  @override
  String get sellerWorkStatusArchived => 'В архиве';

  @override
  String get sellerWorkOrderNew => 'Новый';

  @override
  String get sellerWorkOrderWaitingInfo => 'Ожидаются сведения';

  @override
  String get sellerWorkOrderWaitingDocs => 'Ожидаются документы';

  @override
  String get sellerWorkOrderPending => 'Ждём ответа исполнителя';

  @override
  String get sellerWorkOrderCancellationReview => 'Отмена на рассмотрении';

  @override
  String get sellerWorkOrderSellerSelection => 'Подбор исполнителя';

  @override
  String get sellerWorkOrderSentToSeller => 'Отправлен исполнителю';

  @override
  String get sellerWorkOrderAccepted => 'Принят';

  @override
  String get sellerWorkOrderStarted => 'Работа начата';

  @override
  String get sellerWorkOrderInProgress => 'В работе';

  @override
  String get sellerWorkOrderResultReady => 'Результат готов';

  @override
  String get sellerWorkOrderQualityCheck => 'На проверке качества';

  @override
  String get sellerWorkOrderDelivered => 'Передан';

  @override
  String get sellerWorkOrderClientConfirmation => 'Ждёт подтверждения клиента';

  @override
  String get sellerWorkOrderCompleted => 'Завершён';

  @override
  String get sellerWorkOrderRated => 'Оценён';

  @override
  String get sellerWorkOrderLost => 'Не состоялся';

  @override
  String get sellerWorkOrderCancelled => 'Отменён';

  @override
  String get sellerWorkOrderDeclined => 'Отклонён';

  @override
  String get sellerWorkOrderResolutionRequired => 'Ожидает решения';

  @override
  String get sellerWorkOrderReassigned => 'Передан другому специалисту';

  @override
  String get sellerWorkDocTitle => 'Запрос на документ';

  @override
  String get sellerWorkDocEmpty => 'Пока нет запросов';

  @override
  String get sellerWorkDocEmptyText =>
      'Когда клиент выберет «Подготовить с адвокатом», запросы появятся здесь.';

  @override
  String get sellerWorkDocPoolEmpty => 'Пока нет открытых запросов.';

  @override
  String get sellerWorkDocBadgeSent => 'Отправлен';

  @override
  String get sellerWorkDocStatusFileReady => 'Документ готов';

  @override
  String get sellerWorkFlowTemplate => 'По шаблону';

  @override
  String get sellerWorkFlowScratch => 'С нуля';

  @override
  String get sellerWorkFlowReview => 'Проверка документа';

  @override
  String get sellerWorkDocService => 'Услуга';

  @override
  String get sellerWorkDocDocument => 'Документ';

  @override
  String get sellerWorkDocCreated => 'Создано';

  @override
  String get sellerWorkDocNeed => 'Потребность клиента';

  @override
  String get sellerWorkDocAnswers => 'Данные, заполненные клиентом';

  @override
  String get sellerWorkDocTemplate => 'Оригинальный шаблон';

  @override
  String get sellerWorkDocNoTemplate => 'Файл шаблона не найден';

  @override
  String get sellerWorkDocClaim => 'Взять в работу';

  @override
  String get sellerWorkDocClaimedOk => 'Вы взяли в работу';

  @override
  String get sellerWorkDocClaimedByOther =>
      'Этот запрос уже взял другой адвокат.';

  @override
  String get sellerWorkDocClaimError =>
      'Не удалось взять запрос. Попробуйте снова.';

  @override
  String get sellerWorkDocLocked => 'Редактор закрыт';

  @override
  String get sellerWorkDocChooseFile => 'Выбрать файл';

  @override
  String get sellerWorkDocFilePlaceholder => 'Файл не выбран';

  @override
  String get sellerWorkDocInvalidFileType => 'Загружайте только DOCX-файл';

  @override
  String get sellerWorkDocFulfillSubmit => 'Отправить клиенту';

  @override
  String get sellerWorkDocFulfilled => 'Документ отправлен клиенту';

  @override
  String get sellerWorkDocFulfillError =>
      'Не удалось отправить. Попробуйте ещё раз.';

  @override
  String get sellerWorkDocEditorFile => 'Черновик';

  @override
  String get sellerWorkDocSaveDraft => 'Сохранить черновик';

  @override
  String sellerWorkDocDraftSavedAt(String time) {
    return 'Сохранено: $time';
  }

  @override
  String get sellerWorkDocDraftError =>
      'Не удалось сохранить. Попробуйте снова.';

  @override
  String get sellerWorkDocFinalize => 'Отправить клиенту';

  @override
  String get sellerWorkDocFinalizeConfirmText =>
      'Документ будет отправлен клиенту. Продолжить?';

  @override
  String get sellerWorkDocFinalizeConfirmYes => 'Да, отправить';

  @override
  String get sellerWorkDocFinalizeSent => 'Отправлено клиенту';

  @override
  String get sellerWorkDocFinalizeError =>
      'Не удалось завершить. Попробуйте снова.';

  @override
  String get sellerWorkDocFinalizeNotesDefault => 'Документ подготовлен';

  @override
  String get sellerWorkDocFinalFile => 'Готовый документ';

  @override
  String get sellerWorkDocNoFinalYet => 'Готового файла пока нет.';

  @override
  String get sellerWorkDocNeedClaimTitle => 'Это дело ещё не взято';

  @override
  String get sellerWorkDocNeedClaimLead =>
      'Чтобы открыть редактор, сначала возьмите дело в работу.';

  @override
  String get sellerWorkDocBlockedTitle => 'Редактор не открылся';

  @override
  String get sellerWorkDocBlockedFallback =>
      'Редактор по этому запросу закрыт. Причина не указана. Повторите попытку или напишите в поддержку.';

  @override
  String get sellerWorkDocBlockedNoSystem =>
      'Для этого документа встроенный редактор не поддерживается. Скачайте файл, отредактируйте его и загрузите готовый вариант.';

  @override
  String get sellerWorkDocStartMeeting => 'Начать встречу';

  @override
  String get sellerWorkDocMeetingHint =>
      'Встреча на 15 минут, при необходимости продлевается';

  @override
  String get sellerWorkDocMeetingTitle => 'Встреча по документу';

  @override
  String get sellerWorkDocMeetingError => 'Не удалось начать встречу.';

  @override
  String get sellerWorkCasesEmptyTitle => 'Пока нет дел';

  @override
  String get sellerWorkCasesEmptyText => 'Ваши дела появятся здесь.';

  @override
  String get sellerWorkCaseNotFound => 'Дело не найдено';

  @override
  String get sellerWorkCaseStatus => 'Статус';

  @override
  String get sellerWorkCaseStage => 'Этап';

  @override
  String get sellerWorkCaseStagePh => 'напр. Следствие';

  @override
  String get sellerWorkCaseNextAction => 'Следующее действие';

  @override
  String get sellerWorkCaseNextActionPh => 'Что дальше';

  @override
  String get sellerWorkCaseSaved => 'Дело обновлено';

  @override
  String get sellerWorkCaseSaveFailed => 'Дело не сохранено';

  @override
  String get sellerWorkCaseReadOnly => 'У вас нет прав изменять это дело.';

  @override
  String get sellerWorkFlowEmpty => 'Изменений статуса пока нет.';

  @override
  String get sellerWorkFlowNextStep => 'Следующий шаг';

  @override
  String sellerWorkFlowMoved(String status) {
    return 'Статус обновлён: $status';
  }

  @override
  String get sellerWorkFlowConflict =>
      'Это действие сейчас недоступно. Статус уже изменился.';

  @override
  String get sellerWorkFlowForbidden =>
      'У вас нет права менять статус этого заказа.';

  @override
  String get sellerWorkFlowActionStarted => 'Начать работу';

  @override
  String get sellerWorkFlowActionInProgress => 'В работе';

  @override
  String get sellerWorkFlowActionResultReady => 'Результат готов';

  @override
  String get sellerWorkFlowActionDelivered => 'Передать клиенту';

  @override
  String get sellerWorkFlowActionWaitingInfo => 'Запросить информацию';

  @override
  String get sellerWorkFlowActionWaitingDocs => 'Запросить документы';

  @override
  String get sellerWorkErrAssignmentNotAccepting =>
      'Этот заказ сейчас нельзя принять.';

  @override
  String get sellerWorkErrAssignmentNotDeclinable =>
      'От этого заказа уже нельзя отказаться.';

  @override
  String get sellerWorkErrDeclineReasonRequired => 'Выберите причину отказа.';

  @override
  String get sellerWorkErrDeadlineExpired => 'Время на ответ истекло.';

  @override
  String get sellerWorkErrResultRequired =>
      'Чтобы завершить, напишите результат или прикрепите файл.';

  @override
  String get sellerWorkErrChecklistIncomplete =>
      'Обязательные пункты ещё не выполнены. Выполните их или пропустите с указанием причины, затем завершите заказ снова.';

  @override
  String get sellerWorkErrActiveOrderNotFound =>
      'Этот заказ сейчас не активен, поэтому запросить отмену нельзя. Обновите страницу.';

  @override
  String get sellerWorkErrReviewAlreadyOpen =>
      'По этому заказу запрос на отмену уже открыт.';

  @override
  String get sellerWorkErrCallcenterRoleRequired =>
      'Эта очередь доступна только операторам колл-центра. Если нужен доступ, обратитесь к администратору.';

  @override
  String get sellerWorkAreaCriminal => 'Уголовные дела';

  @override
  String get sellerWorkAreaEconomic => 'Экономические дела';

  @override
  String get sellerWorkAreaCivil => 'Гражданские дела';

  @override
  String get sellerWorkAreaFamily => 'Семейные дела';

  @override
  String get sellerWorkAreaLabor => 'Трудовые споры';

  @override
  String get sellerWorkAreaAdministrative => 'Административные дела';

  @override
  String get sellerWorkAreaTax => 'Налоговые споры';

  @override
  String get sellerWorkKindUrgent => 'Срочные';

  @override
  String get sellerWorkKindDocuments => 'Документы';

  @override
  String sellerWorkDueOn(String date) {
    return 'Сдать до $date';
  }

  @override
  String get sellerWorkOverdue => 'Срок истёк';

  @override
  String sellerWorkOverdueSince(String date) {
    return 'Срок истёк: $date';
  }

  @override
  String get sellerWorkDeadlinePaused => 'Срок приостановлен';

  @override
  String get sellerWorkLeadInProgress =>
      'Заполните чек-лист и передайте клиенту готовый результат.';

  @override
  String get sellerWorkClientRating => 'Оценка клиента';

  @override
  String sellerWorkDeliverLeft(int n) {
    return 'До завершения осталось обязательных пунктов: $n';
  }

  @override
  String get sellerWorkAcceptConfirmTitle => 'Принять заказ?';

  @override
  String get sellerWorkAcceptConfirmText =>
      'Заказ будет закреплён за вами, и откроется защищённый чат с клиентом.';

  @override
  String get sellerWorkAcceptConfirmYes => 'Да, принять';

  @override
  String get sellerWorkDetailsTitle => 'Подробности';

  @override
  String get sellerWorkAcceptedText =>
      'Заказ закреплён за вами. Можно приступать к работе.';

  @override
  String get sellerWorkDeclinedText =>
      'Предложение будет передано другим специалистам.';

  @override
  String get sellerWorkUrgentStepDone => 'Завершено';

  @override
  String get sellerWorkDocDeliveredText =>
      'Документ отправлен клиенту. Он может скачать его в приложении.';

  @override
  String get sellerWorkShowLess => 'Свернуть';

  @override
  String sellerWorkCaseDue(String date) {
    return 'Срок: $date';
  }

  @override
  String get sellerWorkLiveHeadline => 'Срок ответа';

  @override
  String get sellerWorkLiveTitle => 'Ответьте на заказ';

  @override
  String get sellerWorkLiveLeft => 'осталось';

  @override
  String get sellerWorkLiveAnswered => 'Ответ отправлен';

  @override
  String get sellerWorkLiveExpired => 'Время ответа истекло';

  @override
  String get sellerWorkOrdersEmptyTitle => 'Заказов пока нет';

  @override
  String get sellerWorkAiQuestionsTitle => 'Вопросы клиенту · TH AI';

  @override
  String get sellerWorkAiQuestionsSummary =>
      'Подскажет, какие сведения нужны для работы';

  @override
  String get sellerWorkAiQuestionsLead =>
      'TH AI подготовит уточняющие вопросы клиенту по заказу.';

  @override
  String get sellerWorkAiQuestionsMake => 'Подготовить вопросы';

  @override
  String get sellerWorkAiQuestionsLoading =>
      'TH AI готовит вопросы. Это может занять до 20 секунд.';

  @override
  String get sellerWorkAiQuestionsHint =>
      'Отметьте нужные. Они появятся в поле ввода чата, отредактируйте и отправьте сами.';

  @override
  String sellerWorkAiQuestionsToChat(int n) {
    return 'В чат · $n';
  }

  @override
  String sellerWorkUrgentPanelOthers(String names) {
    return 'Другие адвокаты группы: $names';
  }

  @override
  String sellerWorkUrgentPanelYou(String name) {
    return '$name (вы)';
  }

  @override
  String get sellerWorkToastReadyTitle => 'Заказ подтверждён';

  @override
  String get sellerWorkToastReadyText =>
      'Откройте заказ, чтобы увидеть следующий шаг.';

  @override
  String get sellerWorkToastReworkTitle => 'Работа возвращена';

  @override
  String get sellerWorkToastReworkText =>
      'Жалоба признана обоснованной. Заказ вернулся из «Выполнен» в «В работе». Переделайте работу.';

  @override
  String get sellerWorkToastComplaintClosedTitle => 'Жалоба закрыта';

  @override
  String get sellerWorkToastComplaintClosedText =>
      'Жалоба признана необоснованной.';

  @override
  String get sellerWorkToastComplaintOtherTitle => 'По жалобе принято решение';

  @override
  String get sellerWorkToastComplaintOtherText =>
      'Решение — на странице заказа.';

  @override
  String get sellerWorkToastReviewCreatedTitle =>
      'Запрос на отмену рассматривается';

  @override
  String get sellerWorkToastReviewCreatedText =>
      'Оператор рассмотрит запрос, срок приостановлен.';

  @override
  String get sellerWorkToastReviewResolvedTitle =>
      'Запрос на отмену рассмотрен';

  @override
  String get sellerWorkToastReviewContinue => 'Работа продолжается.';

  @override
  String get sellerWorkToastReviewCancel => 'Заказ отменён.';

  @override
  String get sellerWorkToastReviewReassign =>
      'Заказ передан другому исполнителю.';

  @override
  String get sellerWorkToastReviewOther =>
      'Подробности решения смотрите в заказе.';

  @override
  String get sellerWorkToastReviewChat =>
      'Для обсуждения открыт отдельный чат с оператором.';

  @override
  String get sellerWorkToastChatOpenedTitle => 'Открыто обсуждение';

  @override
  String get sellerWorkToastChatOpenedText =>
      'Колл-центр открыл отдельное обсуждение отмены.';

  @override
  String get sellerWorkToastChatClosedTitle => 'Обсуждение закрыто';

  @override
  String get sellerWorkToastChatClosedText =>
      'История обсуждения осталась для чтения.';

  @override
  String get sellerWorkToastReassignTitle => 'Заказ переназначен';

  @override
  String get sellerWorkToastReassignText =>
      'Оператор переназначил заказ. Статус — на странице заказа.';

  @override
  String get sellerWorkPhaseReady => 'Готов к работе';

  @override
  String get sellerWorkOrderReady => 'Готов к работе';

  @override
  String get sellerWorkOrderPreparing => 'Ждёт подтверждения';

  @override
  String get sellerWorkPhoneAfterConfirm =>
      'Откроется после подтверждения заказа';

  @override
  String get sellerWorkV3UrgentPageTitle => 'Срочный запрос';

  @override
  String get sellerWorkV3CaseTitle => 'Дело';

  @override
  String sellerWorkV3CreatedAt(String date) {
    return 'Создан: $date';
  }

  @override
  String sellerWorkV3RequestedAt(String date) {
    return 'Запрос: $date';
  }

  @override
  String get sellerWorkV3ClientNeed => 'Запрос клиента';

  @override
  String get sellerWorkV3UrgentAssigned => 'Назначено вам';

  @override
  String get sellerWorkV3UrgentChatText => 'Клиент ждёт вашего ответа в чате';

  @override
  String get sellerWorkV3UrgentScheduled => 'Встреча назначена';

  @override
  String get sellerWorkV3UrgentActive => 'Консультация идёт';

  @override
  String get sellerWorkV3UrgentDone => 'Консультация завершена';

  @override
  String get sellerWorkV3UrgentDetails => 'Детали запроса';

  @override
  String get sellerWorkV3Channel => 'Способ связи';

  @override
  String get sellerWorkV3MeetingLength => 'Длительность встречи';

  @override
  String get sellerWorkV3MeetingNote => 'Комментарий к встрече';

  @override
  String get sellerWorkV3ClientPhone => 'Телефон клиента';

  @override
  String get sellerWorkV3History => 'История';

  @override
  String get sellerWorkV3Optional => 'Необязательно';

  @override
  String get sellerWorkV3Note => 'Заметка';

  @override
  String get sellerWorkV3Completing => 'Завершаем…';

  @override
  String get sellerWorkV3Saving => 'Сохраняем…';

  @override
  String get sellerWorkV3Sending => 'Отправляем…';

  @override
  String get sellerWorkV3DocNew => 'Новый запрос';

  @override
  String get sellerWorkV3DocPrepare => 'Подготовьте документ';

  @override
  String get sellerWorkV3DocPrepareText =>
      'Скачайте шаблон, подготовьте документ в Word и отправьте клиенту';

  @override
  String get sellerWorkV3DocLegacyText =>
      'Загрузите готовый DOCX и отправьте клиенту';

  @override
  String get sellerWorkV3DocSteps => 'Сдача документа';

  @override
  String get sellerWorkV3DocStep1 => 'Скачайте шаблон';

  @override
  String get sellerWorkV3DocStep1Text =>
      'Откройте в Word и заполните данными клиента';

  @override
  String get sellerWorkV3DocStep2 => 'Выберите готовый DOCX';

  @override
  String get sellerWorkV3DocStep2Text => 'Принимается только файл .docx';

  @override
  String get sellerWorkV3DocStep3 => 'Отправьте клиенту';

  @override
  String get sellerWorkV3DocStep3Text =>
      'Документ сразу появится в приложении клиента';

  @override
  String get sellerWorkV3DocChangeFile => 'Выбрать другой файл';

  @override
  String get sellerWorkV3DocClientData => 'Данные клиента';

  @override
  String get sellerWorkV3DocMeeting => 'Встреча с клиентом';

  @override
  String get sellerWorkV3DocEditor => 'Документ в редакторе';

  @override
  String get sellerWorkV3DocEditorWeb => 'Редактор на сайте';

  @override
  String get sellerWorkV3DocEditorDraft => 'Текстовый черновик';

  @override
  String get sellerWorkV3DocEditorWebText =>
      'Если вы правили документ в редакторе на сайте, отправьте его клиенту отсюда.';

  @override
  String get sellerWorkV3DocEditorDraftText =>
      'Можно написать текст здесь и отправить его клиенту.';

  @override
  String get sellerWorkV3Draft => 'Черновик';

  @override
  String get sellerWorkV3CaseUpdate => 'Обновить статус и этап';

  @override
  String get sellerWorkV3CaseDetails => 'Детали дела';

  @override
  String get sellerWorkV3CaseOrder => 'Связанный заказ';

  @override
  String get sellerWorkV3CaseOrderSummary => 'История статусов и следующий шаг';

  @override
  String sellerWorkV3CaseMoveLead(String status) {
    return 'Статус заказа изменится на «$status».';
  }

  @override
  String get sellerWorkV3NextStep => 'Что дальше';

  @override
  String get sellerWorkV3CaseType => 'Тип дела';

  @override
  String get sellerWorkV3UrgentStepRequest => 'Запрос';

  @override
  String get sellerWorkV3UrgentStepMeeting => 'Время';

  @override
  String get sellerWorkV3UrgentStepWork => 'В работе';

  @override
  String get sellerWorkV3UrgentStepResult => 'Итог';

  @override
  String get sellerWorkV3DocStepNew => 'Новый';

  @override
  String get sellerWorkV3DocStepTaken => 'Взят';

  @override
  String get sellerWorkV3DocStepReady => 'Готов';

  @override
  String get sellerWorkV3DocStepSent => 'Выслан';

  @override
  String get sellerWorkV3DocEditorSend => 'Отправить этот документ';

  @override
  String get sellerWorkV3CaseTools => 'Заседания, задачи и файлы';

  @override
  String get sellerWorkV3CaseToolsSummary =>
      'Календарь, задачи и файлы по этому делу';

  @override
  String get sellerWorkV3CaseHearingAdd => 'Добавить судебное заседание';

  @override
  String get sellerWorkV3CaseTasks => 'Задачи по делу';

  @override
  String get settingsHubTitle => 'Настройки';

  @override
  String get settingsHubLead =>
      'Аккаунт, безопасность и приложение в одном месте.';

  @override
  String get settingsHubGroupAccount => 'Аккаунт';

  @override
  String get settingsHubGroupApp => 'Приложение';

  @override
  String get settingsHubGroupLegal => 'Правовая информация';

  @override
  String get settingsHubPersonalHint => 'Имя, телефон и e-mail';

  @override
  String get settingsHubOtpHint => 'Выберите, куда приходит код';

  @override
  String get settingsHubSessionsHint => 'Устройства, где выполнен вход';

  @override
  String get settingsHubNotificationsHint =>
      'Выберите, какие уведомления получать';

  @override
  String get settingsHubLegalHint => 'Условия, конфиденциальность и согласия';

  @override
  String get settingsHubPresence => 'Мой статус в сети';

  @override
  String get settingsHubPresenceOn =>
      'Собеседники видят, что вы в сети, и время последнего визита';

  @override
  String get settingsHubPresenceOff =>
      'Скрыто. Собеседники видят только примерное время';

  @override
  String get settingsHubPresenceFailed =>
      'Не удалось сохранить. Попробуйте ещё раз';

  @override
  String get shareTargetTitle => 'Куда сохранить?';

  @override
  String get shareTargetScans => 'В «Мои сканы»';

  @override
  String get shareTargetScansHint => 'Только на этом телефоне';

  @override
  String get shareTargetFiles => 'В «Мои файлы»';

  @override
  String get shareTargetFilesHint => 'Рабочие файлы — выберите папку';

  @override
  String get shareTargetChatSeller => 'Отправить клиенту (чат)';

  @override
  String get shareTargetChatClient => 'Отправить в чат';

  @override
  String get shareTargetChatHint => 'Выберите чат, файл будет готов к отправке';

  @override
  String get shareIncomingTitle => 'Файл получен';

  @override
  String shareIncomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String get shareFolderBar => 'Выберите папку';

  @override
  String get shareUploadHere => 'Загрузить сюда';

  @override
  String get shareChatsBar => 'Выберите чат для отправки файла';

  @override
  String get shareCancel => 'Отмена';

  @override
  String get shareSignInFirst =>
      'Чтобы отправить файл, сначала войдите в аккаунт';

  @override
  String get sheetsReopenLabel => 'Комментарий';

  @override
  String get sheetsReopenHelp =>
      'Необязательно: напишите, что осталось нерешённым. Так оператор поможет быстрее.';

  @override
  String get sheetsReopenBusy => 'Открываем…';

  @override
  String get shellHome => 'Главная';

  @override
  String get shellChats => 'Сообщения';

  @override
  String get shellOrders => 'Заказы';

  @override
  String get shellProfile => 'Профиль';

  @override
  String get shellCabinet => 'Главная';

  @override
  String get shellRequests => 'Заказы';

  @override
  String get shellServices => 'Услуги';

  @override
  String get shellAiTab => 'AI';

  @override
  String get sosTitle => 'Срочная помощь';

  @override
  String get sosLead =>
      'Если при задержании, обыске или в суде срочно нужна юридическая помощь, позвоните на наш телефон доверия.';

  @override
  String get sosCallNow => 'Позвонить сейчас';

  @override
  String sosCallFailed(String phone) {
    return 'Не удалось позвонить. Наберите номер вручную: $phone';
  }

  @override
  String get sosCatArrest => 'Задержание';

  @override
  String get sosCatPolice => 'Вызвала полиция';

  @override
  String get sosCatCourt => 'Судебный процесс';

  @override
  String get sosCatSearch => 'Обыск';

  @override
  String get sosCatContract => 'Срочный договор';

  @override
  String get sosCatOther => 'Другое';

  @override
  String get sosOpenChat => 'Открыть чат';

  @override
  String get sosHistoryTitle => 'Мои обращения';

  @override
  String get sosHistoryEmpty => 'Обращений пока нет.';

  @override
  String sosHistoryLawyer(String name) {
    return 'Адвокат: $name';
  }

  @override
  String get sosStatusRinging => 'Вызываем оператора';

  @override
  String get sosStatusAssigned => 'Адвокат назначен';

  @override
  String get sosStatusOnTheWay => 'Адвокат в пути';

  @override
  String get sosStatusArrived => 'Адвокат прибыл';

  @override
  String get sosStatusInProgress => 'В работе';

  @override
  String get sosStatusDone => 'Завершено';

  @override
  String get sosStatusCancelled => 'Отменено';

  @override
  String get sosStatusClosed => 'Закрыто';

  @override
  String get supportTitle => 'Центр поддержки';

  @override
  String get supportNewChat => 'Новый чат';

  @override
  String get supportActiveSection => 'Активные чаты';

  @override
  String get supportClosedSection => 'Завершённые чаты';

  @override
  String get supportEmptyTitle => 'Вы ещё не писали оператору';

  @override
  String get supportEmptyText =>
      'Если появится вопрос, напишите оператору. Ответ появится здесь и в уведомлениях.';

  @override
  String get supportUnavailable =>
      'Служба поддержки временно недоступна. Попробуйте чуть позже.';

  @override
  String get supportUntitled => 'Чат с оператором';

  @override
  String supportUnread(int count) {
    return 'Непрочитанные сообщения: $count';
  }

  @override
  String get supportTeamName => 'Поддержка Tezkor Himoya';

  @override
  String get supportOperatorSoon => 'Оператор скоро подключится';

  @override
  String get supportReplyFast => 'Обычно отвечаем быстро';

  @override
  String get supportWaitingNote =>
      'Оператор скоро подключится. Ответ появится в этом чате.';

  @override
  String get supportUrgent => 'Срочно';

  @override
  String get supportUrgentHint =>
      'Включите, если вопрос не терпит отлагательств';

  @override
  String supportOpened(String date) {
    return 'Открыт: $date';
  }

  @override
  String get supportStatusAiHandling => 'Отвечает AI';

  @override
  String get supportStatusWaitingOperator => 'Ожидает оператора';

  @override
  String get supportStatusClaimed => 'Оператор подключён';

  @override
  String get supportStatusTransferred => 'Передано';

  @override
  String get supportStatusWaitingConfirm => 'Ждёт подтверждения';

  @override
  String get supportStatusReopened => 'Открыто заново';

  @override
  String get supportStatusClosed => 'Завершён';

  @override
  String get supportStatusResolved => 'Решён';

  @override
  String get supportStatusCancelled => 'Отменён';

  @override
  String get supportStatusInProgress => 'В работе';

  @override
  String get supportStatusOpen => 'Открыт';

  @override
  String get supportStatusNew => 'Новый';

  @override
  String get supportCategoryGeneral => 'Общее';

  @override
  String get supportCategoryMarketplace => 'Поиск адвоката';

  @override
  String get supportCategoryDocuments => 'Документы';

  @override
  String get supportCategoryUrgent => 'Срочный адвокат';

  @override
  String get supportCategoryAccount => 'Аккаунт';

  @override
  String get supportCategoryTechnical => 'Техническая проблема';

  @override
  String get supportRoleOperator => 'Оператор';

  @override
  String get supportRoleAi => 'AI-инструктор';

  @override
  String get supportRoleSystem => 'Система';

  @override
  String get supportRoleManager => 'Менеджер';

  @override
  String get supportRoleAdmin => 'Админ';

  @override
  String get supportRoleSales => 'Отдел продаж';

  @override
  String get supportNewLead =>
      'Опишите проблему. Оператор ответит в этом чате.';

  @override
  String get supportFieldCategory => 'О чём вопрос?';

  @override
  String get supportCategoryAuto => 'Определить по тексту';

  @override
  String get supportCategoryAutoHint =>
      'Если не выберете тему, определим её по тексту.';

  @override
  String supportCategoryDetected(String topic) {
    return 'Тема определена по тексту: $topic';
  }

  @override
  String get supportFieldMessage => 'Коротко опишите проблему';

  @override
  String get supportMessageHint => 'Например: не загружается документ';

  @override
  String supportMessageTooShort(int min) {
    return 'Напишите хотя бы $min символа';
  }

  @override
  String get supportSubmit => 'Начать чат';

  @override
  String supportCreated(String id) {
    return 'Чат открыт: $id';
  }

  @override
  String get supportCreatedPlain => 'Чат открыт';

  @override
  String get supportProcessText => 'Передаём ваше обращение оператору.';

  @override
  String get supportDoneTitle => 'Обращение отправлено';

  @override
  String supportDoneText(String id) {
    return 'Номер обращения: $id. Ответ оператора появится в этом чате.';
  }

  @override
  String get supportDoneTextPlain => 'Ответ оператора появится в этом чате.';

  @override
  String get supportFbProcessText => 'Передаём ваш отзыв команде.';

  @override
  String supportFbDoneText(String id) {
    return 'Номер обращения: $id. Мы рассмотрим его и ответим.';
  }

  @override
  String get supportFbDoneTextPlain => 'Мы рассмотрим его и ответим.';

  @override
  String get supportLoadOlder => 'Предыдущие сообщения';

  @override
  String get supportNoMessages => 'Сообщений пока нет';

  @override
  String get supportNoMessagesText =>
      'Напишите вопрос. Оператор ответит в этом чате.';

  @override
  String get supportComposerHint => 'Напишите сообщение…';

  @override
  String get supportToday => 'Сегодня';

  @override
  String get supportYesterday => 'Вчера';

  @override
  String get supportClosedTitle => 'Чат завершён';

  @override
  String supportClosedAt(String date) {
    return 'Завершён: $date';
  }

  @override
  String get supportResolution => 'Итог';

  @override
  String get supportNoResolution => 'Оператор не оставил итог.';

  @override
  String get supportReopen => 'Открыть снова';

  @override
  String get supportReopenReason => 'Что осталось нерешённым? (необязательно)';

  @override
  String get supportReopenHint => 'Например: проблема всё ещё не решена';

  @override
  String get supportReopenDo => 'Открыть чат снова';

  @override
  String get supportReopened => 'Чат снова открыт. Можете написать оператору';

  @override
  String get supportReadOnly =>
      'Этот чат не ваш. Его можно только просматривать.';

  @override
  String get supportMissingTitle => 'Чат не найден';

  @override
  String get supportMissingText => 'Этот чат удалён или недоступен вам.';

  @override
  String get supportFileUnavailable => 'Этот файл нельзя открыть в приложении.';

  @override
  String get supportLiveHeadline => 'Поддержка';

  @override
  String get supportLiveStepSent => 'Отправлено';

  @override
  String get supportLiveStepOperator => 'Оператор на связи';

  @override
  String get supportLiveStepResolved => 'Решено';

  @override
  String get supportLiveWaiting => 'Ожидаем оператора';

  @override
  String get supportLiveWaitingTimer => 'ожидание';

  @override
  String get supportLiveAi => 'Отвечает AI-помощник';

  @override
  String get supportLiveClaimed => 'Оператор подключился';

  @override
  String get supportLiveTransferred => 'Передано другому оператору';

  @override
  String get supportLiveReplied => 'Оператор ответил';

  @override
  String get supportLiveConfirm => 'Подтвердите решение';

  @override
  String get supportLiveClosed => 'Обращение завершено';

  @override
  String get supportCallCenter => 'Колл-центр';

  @override
  String get supportHoursOpen => 'Сейчас рабочее время';

  @override
  String get supportHoursClosed => 'Сейчас нерабочее время';

  @override
  String get supportHoursDayOff => 'Сегодня выходной';

  @override
  String supportHoursSchedule(String days, String start, String end) {
    return '$days, $start–$end (время Ташкента)';
  }

  @override
  String get supportDayMon => 'Пн';

  @override
  String get supportDayTue => 'Вт';

  @override
  String get supportDayWed => 'Ср';

  @override
  String get supportDayThu => 'Чт';

  @override
  String get supportDayFri => 'Пт';

  @override
  String get supportDaySat => 'Сб';

  @override
  String get supportDaySun => 'Вс';

  @override
  String get supportCallUs => 'Позвонить';

  @override
  String get supportCallUsFailed =>
      'Не удалось начать звонок. Наберите номер вручную.';

  @override
  String get supportSearchHint => 'Поиск по обращениям';

  @override
  String get supportSearchClear => 'Очистить поиск';

  @override
  String get supportSearchEmptyTitle => 'Подходящих обращений нет';

  @override
  String get supportSearchEmptyText =>
      'Попробуйте другое слово или очистите поиск.';

  @override
  String get supportCallIncoming => 'Входящий звонок';

  @override
  String get supportCallAudio => 'Оператор звонит (аудио)';

  @override
  String get supportCallVideo => 'Оператор звонит (видео)';

  @override
  String get supportCallJoin => 'Присоединиться';

  @override
  String get supportCallDismiss => 'Закрыть';

  @override
  String get supportCallJoinFailed =>
      'Не удалось подключиться к звонку. Попробуйте ещё раз.';

  @override
  String get supportFbTitle => 'Ошибки и предложения';

  @override
  String get supportFbHeading => 'Сообщить об ошибке или предложить идею';

  @override
  String get supportFbLead =>
      'Если что-то работает не так или у вас есть идея — напишите. Каждому обращению присваивается номер, ответ придёт в раздел поддержки.';

  @override
  String get supportFbKind => 'Тип обращения';

  @override
  String get supportFbKindBug => 'Ошибка';

  @override
  String get supportFbKindBugSub => 'Что-то не работает';

  @override
  String get supportFbKindIdea => 'Предложение';

  @override
  String get supportFbKindIdeaSub => 'Новая идея или улучшение';

  @override
  String get supportFbKindOther => 'Другое';

  @override
  String get supportFbKindOtherSub => 'Вопрос или мнение';

  @override
  String get supportFbSection => 'Какой раздел?';

  @override
  String get supportFbSubject => 'Кратко о проблеме';

  @override
  String get supportFbSubjectHint => 'Например: не открывается страница заказа';

  @override
  String get supportFbDetails => 'Опишите подробно';

  @override
  String get supportFbDetailsHint =>
      'Что вы сделали, что ожидали и что произошло?';

  @override
  String get supportFbNeedSubject => 'Укажите тему (не менее 3 символов)';

  @override
  String get supportFbNeedDetails => 'Опишите подробнее (не менее 10 символов)';

  @override
  String get supportFbShot => 'Скриншот (необязательно)';

  @override
  String get supportFbShotPick => 'Прикрепите изображение';

  @override
  String get supportFbShotHint =>
      'Выберите из галереи. Изображение будет сжато.';

  @override
  String get supportFbShotChoose => 'Выбрать';

  @override
  String get supportFbShotRemove => 'Удалить';

  @override
  String get supportFbShotBadType =>
      'Не удалось открыть изображение. Выберите другое.';

  @override
  String get supportFbShotTooBig =>
      'Изображение слишком большое (больше 20 МБ).';

  @override
  String get supportFbNotify => 'Уведомить, когда ответ будет готов';

  @override
  String get supportFbEta => 'Обычно отвечаем в течение 1 рабочего дня.';

  @override
  String get supportFbSend => 'Отправить';

  @override
  String get supportFbClear => 'Очистить';

  @override
  String supportFbSent(String id) {
    return 'Обращение отправлено: $id';
  }

  @override
  String get supportFbSentPlain => 'Обращение отправлено';

  @override
  String get supportFbList => 'Отправленные обращения';

  @override
  String get supportFbListEmpty => 'Вы ещё не отправляли обращений';

  @override
  String get supportFbListEmptyText =>
      'После отправки здесь появятся статус и ответ.';

  @override
  String get supportFbListError => 'Не удалось загрузить обращения';

  @override
  String get supportFbInReview => 'На рассмотрении';

  @override
  String get supportFbResolved => 'Решено';

  @override
  String get supportFbTipsTitle => 'Как написать хорошее обращение';

  @override
  String get supportFbTip1 => 'Укажите страницу и кнопку, которую нажали.';

  @override
  String get supportFbTip2 =>
      'Разделите ожидаемый результат и то, что произошло.';

  @override
  String get supportFbTip3 =>
      'По возможности приложите скриншот. Так мы решим быстрее.';

  @override
  String get supportFbModDashboard => 'Главная';

  @override
  String get supportFbModSos => 'Срочная помощь';

  @override
  String get supportFbModUrgent => 'Дежурный адвокат';

  @override
  String get supportFbModUrgentSeller => 'Срочные запросы';

  @override
  String get supportFbModServices => 'Услуги';

  @override
  String get supportFbModServicesSeller => 'Мои услуги';

  @override
  String get supportFbModLawyers => 'Специалисты';

  @override
  String get supportFbModAi => 'TH AI';

  @override
  String get supportFbModWorks => 'Мои дела';

  @override
  String get supportFbModOrders => 'Заказы';

  @override
  String get supportFbModDocRequests => 'Мои юридические документы';

  @override
  String get supportFbModDocRequestsSeller => 'Запросы документов';

  @override
  String get supportFbModMessages => 'Сообщения';

  @override
  String get supportFbModSupport => 'Поддержка';

  @override
  String get supportFbModProfile => 'Профиль';

  @override
  String get supportFbModNewOrders => 'Новые заказы';

  @override
  String get supportFbModCases => 'Мои дела';

  @override
  String get supportFbModClients => 'Клиенты';

  @override
  String get supportFbModCalendar => 'Календарь';

  @override
  String get supportFbModTasks => 'Задачи';

  @override
  String get supportFbModFiles => 'Файлы';

  @override
  String get supportFbModOrganization => 'Организация';

  @override
  String get supportFbModDocuments => 'Документы';

  @override
  String get supportFbModMeetings => 'Встречи';

  @override
  String get supportHelpTooltip => 'Помощь';

  @override
  String get supportHelpTitle => 'Что-то непонятно?';

  @override
  String get supportHelpLead =>
      'Оператор ответит на ваш вопрос по этой странице.';

  @override
  String get supportHelpOperator => 'Связаться с оператором';

  @override
  String get supportHelpFeedback => 'Сообщить об ошибке или идее';

  @override
  String get tasksTitle => 'Мои задачи';

  @override
  String get tasksAdd => 'Добавить задачу';

  @override
  String get tasksFilterToday => 'Сегодня';

  @override
  String get tasksStageTodo => 'К выполнению';

  @override
  String get tasksStageDoing => 'В работе';

  @override
  String get tasksStageReview => 'На проверке';

  @override
  String get tasksStageDone => 'Готово';

  @override
  String get tasksSearchHint => 'Задача, дело или описание';

  @override
  String get tasksOnlyOpen => 'Только невыполненные';

  @override
  String get tasksEmptyTitle => 'Нет задач';

  @override
  String get tasksEmptyText => 'Новые задачи появятся здесь.';

  @override
  String get tasksEmptyToday => 'На сегодня ничего';

  @override
  String get tasksEmptyTodo => 'Нечего делать';

  @override
  String get tasksEmptyDoing => 'Ничего в работе';

  @override
  String get tasksEmptyReview => 'Ничего на проверке';

  @override
  String get tasksEmptyDone => 'Выполненных пока нет';

  @override
  String get tasksPriorityHigh => 'Высокий';

  @override
  String get tasksPriorityMedium => 'Средний';

  @override
  String get tasksPriorityLow => 'Низкий';

  @override
  String get tasksPriorityHighTag => 'Высокий приоритет';

  @override
  String get tasksPriorityMediumTag => 'Средний приоритет';

  @override
  String get tasksPriorityLowTag => 'Низкий приоритет';

  @override
  String tasksDue(String date) {
    return 'Срок: $date';
  }

  @override
  String get tasksDueToday => 'Срок: сегодня';

  @override
  String tasksOverdue(String date) {
    return 'Просрочено · $date';
  }

  @override
  String tasksChecklistCount(int done, int total) {
    return 'Список $done/$total';
  }

  @override
  String get tasksBlocked => 'Заблокирована';

  @override
  String get tasksBlockedHint => 'Ждёт кого-то или чего-то';

  @override
  String get tasksActionStart => 'Начать';

  @override
  String get tasksActionToReview => 'На проверку';

  @override
  String get tasksActionDone => 'Выполнено';

  @override
  String tasksActionBack(String stage) {
    return 'Вернуть в «$stage»';
  }

  @override
  String get tasksActionBlock => 'Блокировать';

  @override
  String get tasksActionUnblock => 'Продолжить';

  @override
  String get tasksMore => 'Другие действия';

  @override
  String get tasksDeleteTitle => 'Удалить задачу?';

  @override
  String tasksDeleteText(String title) {
    return 'Задача «$title» будет удалена.';
  }

  @override
  String get tasksDeleted => 'Задача удалена';

  @override
  String get tasksDeleteFailed => 'Задача не удалена';

  @override
  String get tasksMoveFailed => 'Статус задачи не изменён';

  @override
  String get tasksCheckFailed => 'Пункт не отмечен';

  @override
  String get tasksForbidden => 'Нет прав изменять эти задачи.';

  @override
  String get tasksReadOnlyTitle => 'Только просмотр';

  @override
  String tasksCaseFilter(String title) {
    return 'Дело: $title';
  }

  @override
  String get tasksCaseFilterOff => 'Все задачи';

  @override
  String get tasksCaseSelected => 'Выбранное дело';

  @override
  String get tasksFormNew => 'Новая задача';

  @override
  String get tasksFormEdit => 'Изменить задачу';

  @override
  String get tasksGroupTask => 'Задача';

  @override
  String get tasksGroupCase => 'Дело';

  @override
  String get tasksGroupDetails => 'Описание';

  @override
  String get tasksGroupChecklist => 'Чек-лист';

  @override
  String get tasksFieldTitle => 'Название';

  @override
  String get tasksFieldTitleHint => 'Что нужно сделать';

  @override
  String get tasksFieldPriority => 'Приоритет';

  @override
  String get tasksFieldDue => 'Срок';

  @override
  String get tasksDueNone => 'Не задан';

  @override
  String get tasksDueClear => 'Убрать срок';

  @override
  String get tasksFieldCase => 'Название дела';

  @override
  String get tasksFieldCaseHint => 'К какому делу относится (необязательно)';

  @override
  String get tasksCasePick => 'Выбрать из моих дел';

  @override
  String get tasksCaseSheet => 'Выберите дело';

  @override
  String get tasksCaseLinked => 'Из моих дел';

  @override
  String get tasksCaseUnlink => 'Отвязать дело';

  @override
  String get tasksCasesFailed => 'Не удалось загрузить список дел';

  @override
  String get tasksFieldDescriptionHint => 'Дополнительная информация';

  @override
  String get tasksChecklistHint => 'Текст пункта';

  @override
  String get tasksChecklistAdd => 'Добавить пункт';

  @override
  String get tasksChecklistRemove => 'Удалить пункт';

  @override
  String get tasksChecklistDone => 'Выполнен';

  @override
  String get tasksCreated => 'Задача добавлена';

  @override
  String get tasksSaved => 'Задача сохранена';

  @override
  String get tasksErrTitle => 'Введите название задачи';

  @override
  String get tasksDetailTitle => 'Задача';

  @override
  String tasksCreatedAt(String date) {
    return 'Создана: $date';
  }

  @override
  String tasksUpdatedAt(String date) {
    return 'Обновлена: $date';
  }

  @override
  String get tasksOpenCase => 'Открыть дело';

  @override
  String tasksMovedTo(String stage) {
    return 'Перемещено в «$stage»';
  }

  @override
  String get tasksFilterAll => 'Все';

  @override
  String get tasksFormNewLead =>
      'Напишите, что нужно сделать и к какому сроку.';

  @override
  String get tasksDueTomorrow => 'Завтра';

  @override
  String get tasksDueIn3Days => 'Через 3 дня';

  @override
  String get tasksDueInWeek => 'Через неделю';

  @override
  String get tasksDueNoDate => 'Без срока';

  @override
  String get tasksDuePick => 'Выберите дату';

  @override
  String get tasksChecklistCaption =>
      'Разбейте большую работу на небольшие пункты.';

  @override
  String get tasksEmptyLead =>
      'Добавьте первую задачу. Здесь вся ваша работа будет в порядке.';

  @override
  String get tasksEmptyHow => 'Как это работает?';

  @override
  String get tasksCaseScope => 'Задачи этого дела';

  @override
  String tasksStageTrack(String stage) {
    return 'Этап задачи: $stage';
  }

  @override
  String get tasksFieldClient => 'Клиент';

  @override
  String get tasksClientPick => 'Выберите клиента';

  @override
  String get tasksClientSheet => 'Выберите клиента';

  @override
  String get tasksClientUnnamed => 'Клиент без имени';

  @override
  String get tasksClientClear => 'Убрать клиента';

  @override
  String get tasksFilterOverdue => 'Просрочено';

  @override
  String get tasksEmptyOverdue => 'Просроченных задач нет. Всё вовремя!';

  @override
  String get tasksDueTodayShort => 'Сегодня';

  @override
  String get tasksDueTomorrowShort => 'Завтра';

  @override
  String get tasksTimeOverdue => 'Просрочено';

  @override
  String get tasksTimeToday => 'Сегодня';

  @override
  String get tasksTimeWeek => 'На этой неделе';

  @override
  String get tasksTimeLater => 'Позже';

  @override
  String get tasksTimeNoDue => 'Без срока';

  @override
  String get tasksNewTask => 'Новая задача';

  @override
  String get tasksClientScope => 'Задачи этого клиента';

  @override
  String get tasksIntroHelp => 'Как работают задачи';

  @override
  String get tasksIntroTitle => 'Это ваш рабочий блокнот';

  @override
  String get tasksIntroText =>
      'Здесь вы записываете, что нужно сделать по каждому делу. Я коротко всё покажу.';

  @override
  String get tasksIntroGives => 'Что это вам даёт:';

  @override
  String get tasksIntroMemoryTitle => 'Ничего не забудется';

  @override
  String get tasksIntroMemoryText =>
      'Сбор документов, звонки и подготовка к суду собраны в одном месте.';

  @override
  String get tasksIntroDeadlineTitle => 'Сроки всегда на виду';

  @override
  String get tasksIntroDeadlineText =>
      'Просроченная задача становится красной и стоит в начале списка.';

  @override
  String get tasksIntroCaseTitle => 'Порядок в каждом деле';

  @override
  String get tasksIntroCaseText =>
      'Привяжите задачу к делу. Со страницы дела откроются его задачи.';

  @override
  String get tasksIntroStagesTitle => 'Четыре этапа';

  @override
  String get tasksIntroStagesText =>
      'К выполнению, В работе, На проверке и Готово. Задача переходит на следующий этап одной кнопкой.';

  @override
  String get tasksIntroStart => 'Покажите';

  @override
  String get tasksIntroNext => 'Дальше';

  @override
  String get tasksIntroDone => 'Понятно';

  @override
  String get tasksIntroStepAdd =>
      'Новую задачу добавляют этой кнопкой. Укажите название, срок и важность. Задачу можно привязать к делу и разбить на пункты.';

  @override
  String get tasksIntroStepStages =>
      'Каждая задача проходит четыре этапа: К выполнению, В работе, На проверке и Готово. В «Сегодня» собраны задачи на сегодня и просроченные.';

  @override
  String get tasksIntroStepMove =>
      'Эта кнопка переводит задачу на следующий этап. Через три точки на карточке её можно вернуть назад, приостановить или изменить.';

  @override
  String get tasksIntroStepHelp =>
      'Это объяснение всегда можно открыть снова этой кнопкой.';

  @override
  String get transcriptQueued => 'В очереди';

  @override
  String get transcriptProcessing => 'Идёт расшифровка';

  @override
  String get transcriptLongNote =>
      'Длинная запись может обрабатываться несколько минут. Приложение можно закрыть. Мы сообщим, когда текст будет готов.';

  @override
  String get transcriptMachineNote => 'Автоматический текст. Возможны ошибки.';

  @override
  String get transcriptNoSpeech => 'В записи не найдена речь.';

  @override
  String get transcriptErrUnreadable =>
      'Запись повреждена или её формат не поддерживается.';

  @override
  String get transcriptErrTooLong =>
      'Запись слишком длинная. Расшифровываются записи до 4 часов.';

  @override
  String get transcriptErrMissing => 'Запись больше недоступна.';

  @override
  String get transcriptErrStale =>
      'Расшифровка заняла слишком много времени. Попробуйте ещё раз.';

  @override
  String get transcriptErrBusy => 'Сервис сейчас занят. Попробуйте чуть позже.';

  @override
  String get transcriptErrFailed =>
      'Не удалось расшифровать. Попробуйте ещё раз.';

  @override
  String get transcriptFailedTitle => 'Не удалось расшифровать';

  @override
  String get transcriptLangTitle => 'На каком языке запись?';

  @override
  String get transcriptLangAuto => 'Автоматически';

  @override
  String get transcriptLangAutoNote => 'Язык определит Tezkor Himoya';

  @override
  String get transcriptLangUz => 'O\'zbekcha';

  @override
  String get transcriptLangRu => 'Русский';

  @override
  String get transcriptLangHint =>
      'Если запись на русском, выберите «Русский».';

  @override
  String get transcriptCallTitle => 'Текст звонка';

  @override
  String get transcriptCallAction => 'Расшифровать';

  @override
  String get transcriptCallIntroTitle => 'Расшифровка записи звонка';

  @override
  String get transcriptCallIntroText =>
      'Текст готовит Tezkor Himoya. Клиент этот текст не видит.';

  @override
  String get transcriptErrInProgress =>
      'Расшифровать можно после остановки записи.';

  @override
  String get transcriptBlockInProgressTitle => 'Запись ещё идёт';

  @override
  String get transcriptErrNotStored =>
      'Если запись сделана на телефоне, загрузите её в «Файлы» и расшифруйте там.';

  @override
  String get transcriptBlockNotStoredTitle => 'Записи пока нет в Tezkor Himoya';

  @override
  String get transcriptErrForbidden =>
      'Текст звонка доступен только адвокатам и юристам.';

  @override
  String get transcriptErrNotParticipant => 'Вы не участник этого звонка.';

  @override
  String get transcriptBlockDeniedTitle => 'Нет доступа';

  @override
  String get transcriptErrCallNotFound => 'Звонок не найден.';

  @override
  String get transcriptBlockNotFoundTitle => 'Звонок не найден';

  @override
  String get transcriptRecheck => 'Проверить снова';

  @override
  String get transcriptCopy => 'Копировать';

  @override
  String get transcriptCopied => 'Текст скопирован';

  @override
  String get transcriptShare => 'Поделиться';

  @override
  String get transcriptLangNameUz => 'Узбекский';

  @override
  String get transcriptLangNameUzCyrl => 'Узбекский (кириллица)';

  @override
  String get transcriptLangNameRu => 'Русский';

  @override
  String transcriptSegmentA11y(String time, String text) {
    return '$time: $text';
  }

  @override
  String get urgentTitle => 'Срочный дежурный адвокат';

  @override
  String urgentMinutesN(int n) {
    return '$n мин';
  }

  @override
  String get urgentServicesTitle => 'Услуги';

  @override
  String get urgentMine => 'Мои заявки';

  @override
  String get urgentKindVideo => 'Видеоконсультация с адвокатом';

  @override
  String get urgentKindExpress => 'Экспресс-видеоконсультация';

  @override
  String get urgentKindTraffic => 'Консультация по ДТП';

  @override
  String get urgentKindChat => 'Консультация в чате';

  @override
  String get urgentKindSecondSingle => 'Второе мнение — один адвокат';

  @override
  String get urgentKindSecondGroup => 'Второе мнение — группа адвокатов';

  @override
  String get urgentKindLegacy => 'Срочная консультация';

  @override
  String get urgentGroupSecondOpinion => 'Второе мнение';

  @override
  String get urgentGroupVideo => 'Видеоконсультация с адвокатом';

  @override
  String get urgentChVideo => 'Видео';

  @override
  String get urgentChChat => 'Чат';

  @override
  String get urgentChAudio => 'Аудио';

  @override
  String get urgentDeliveryPool =>
      'Заявка встанет в очередь. Её возьмёт свободный дежурный адвокат.';

  @override
  String get urgentFormLead => 'Дежурный адвокат помогает дистанционно.';

  @override
  String get urgentChannel => 'Формат связи';

  @override
  String get urgentLawyerCount => 'Количество адвокатов';

  @override
  String urgentLawyerRange(int min, int max) {
    return 'от $min до $max';
  }

  @override
  String get urgentMeetingLen => 'Длительность встречи';

  @override
  String get urgentNextGroup =>
      'Мы подберём адвокатов под ваше дело. Когда назначим время встречи, сообщим вам.';

  @override
  String get urgentOnDuty =>
      'Если есть свободный дежурный адвокат, соединим сразу.';

  @override
  String get urgentFilesInChat =>
      'Файлы и голосовые сообщения отправляются в чате после того, как адвокат возьмёт заявку.';

  @override
  String get urgentMissPick => 'Сначала выберите услугу';

  @override
  String get urgentMineEmpty => 'Заявок нет';

  @override
  String get urgentMineEmptyText =>
      'Здесь появятся ваши заявки дежурному адвокату.';

  @override
  String get urgentByOperator => 'Создан оператором';

  @override
  String get urgentCallCalling => 'Идёт вызов';

  @override
  String get urgentCallActive => 'Звонок идёт';

  @override
  String get urgentCallEnded => 'Звонок завершён';

  @override
  String get urgentOpenChat => 'Открыть чат';

  @override
  String get urgentJoinMeeting => 'Войти во встречу';

  @override
  String get urgentStatusOpenPool => 'В очереди';

  @override
  String get urgentStatusClaimed => 'Взято в работу';

  @override
  String get urgentStatusScheduled => 'Запланировано';

  @override
  String get urgentStatusInProgress => 'В работе';

  @override
  String get urgentStatusMeetingActive => 'Идёт встреча';

  @override
  String get urgentStatusCompleted => 'Завершено';

  @override
  String get urgentStatusCancelled => 'Отменено';

  @override
  String get urgentStatusExpired => 'Истекло';

  @override
  String get urgentResultTitle => 'Результат';

  @override
  String get urgentNextAction => 'Следующий шаг';

  @override
  String get urgentCancelledTitle => 'Отменено';

  @override
  String get urgentAttachments => 'Вложения';

  @override
  String get urgentVoiceMessage => 'Голосовое сообщение';

  @override
  String get urgentCancelRequest => 'Отменить заявку';

  @override
  String get urgentCancelConfirm => 'Да, отменить';

  @override
  String get urgentCancelDefaultReason => 'Клиент отменил';

  @override
  String urgentLawyersN(int n) {
    return 'Адвокатов: $n';
  }

  @override
  String get urgentRateTitle => 'Оцените работу';

  @override
  String get urgentRateLead =>
      'Оставить оценку можно в течение 15 минут после завершения.';

  @override
  String urgentRateLeft(String time) {
    return 'Осталось $time';
  }

  @override
  String urgentRateStar(int n) {
    return 'Оценка: $n';
  }

  @override
  String get urgentRateW1 => 'Плохо';

  @override
  String get urgentRateW2 => 'Так себе';

  @override
  String get urgentRateW3 => 'Хорошо';

  @override
  String get urgentRateW4 => 'Очень хорошо';

  @override
  String get urgentRateW5 => 'Отлично';

  @override
  String get urgentRateLowTitle => 'Что пошло не так?';

  @override
  String get urgentRateLowPh => 'Что не понравилось? Напишите коротко.';

  @override
  String get urgentRateLowHint =>
      'С такой оценкой жалоба уйдёт в колл-центр, и оператор её рассмотрит.';

  @override
  String get urgentRateSubmit => 'Отправить оценку';

  @override
  String get urgentRateThanks => 'Спасибо за оценку';

  @override
  String urgentRateGiven(int n) {
    return 'Вы поставили $n';
  }

  @override
  String get urgentRateClosedTitle => 'Окно оценки закрыто';

  @override
  String get urgentRateClosedText =>
      '15 минут на оценку прошли. Оценить эту работу уже нельзя.';

  @override
  String get urgentRateCommentHint => 'Ваше мнение об адвокате';

  @override
  String get urgentReqTitle => 'Заявка';

  @override
  String urgentReqSentAt(String date) {
    return 'Отправлена: $date';
  }

  @override
  String get urgentReqWaitTime => 'Время ожидания';

  @override
  String get urgentReqDetails => 'Детали заявки';

  @override
  String get urgentReqAudioCall => 'Аудиозвонок';

  @override
  String get urgentReqMeetingAt => 'Время встречи';

  @override
  String get urgentReqHistory => 'История заявки';

  @override
  String get urgentReqV3SearchingCall =>
      'Адвокат позвонит, как только освободится';

  @override
  String get urgentReqV3SearchingQueue =>
      'Сообщим, как только заявку возьмёт свободный дежурный адвокат';

  @override
  String get urgentCancelTitle => 'Отменить заявку?';

  @override
  String get urgentCancelLead =>
      'Заявка будет закрыта, и дежурный адвокат больше не свяжется с вами.';

  @override
  String get urgentCancelReason => 'Причина';

  @override
  String get urgentCancelHint =>
      'Если помощь больше не нужна, заявку можно отменить.';

  @override
  String get urgentCancelNotAllowed => 'Эту заявку уже нельзя отменить.';

  @override
  String urgentCancelReasonLine(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get urgentComplaintSent => 'Ваша жалоба отправлена в колл-центр';

  @override
  String get urgentCallFailed =>
      'Не удалось подключиться к звонку. Заявка создана. Её статус виден здесь.';

  @override
  String get urgentActiveTitle => 'Активные заявки';

  @override
  String get urgentSeeAll => 'Все';

  @override
  String get urgentHowTitle => 'Как это работает';

  @override
  String get urgentNewRequest => 'Новая заявка';

  @override
  String get urgentChatWritten => 'Переписка';

  @override
  String get urgentStepSent => 'Отправлена';

  @override
  String get urgentStepAccepted => 'Принята';

  @override
  String get urgentStepConsult => 'Консультация';

  @override
  String get urgentStepDone => 'Завершена';

  @override
  String get urgentHeadOpenPool => 'Ищем адвоката';

  @override
  String get urgentHintBackToPool =>
      'Заявка вернулась в очередь. Сообщим, как только её возьмёт свободный дежурный адвокат.';

  @override
  String get urgentHeadCallCancelled => 'Звонок отменён';

  @override
  String get urgentHeadUnanswered => 'Адвокат не ответил';

  @override
  String get urgentHeadClaimed => 'Адвокат принял заявку';

  @override
  String get urgentHintClaimed => 'Адвокат скоро свяжется с вами.';

  @override
  String get urgentHeadScheduled => 'Встреча назначена';

  @override
  String urgentHintScheduled(String when) {
    return 'Время встречи: $when';
  }

  @override
  String get urgentHeadInProgress => 'Адвокат работает над заявкой';

  @override
  String get urgentHintInProgress => 'Новости появятся здесь и в чате.';

  @override
  String get urgentHeadMeeting => 'Встреча началась';

  @override
  String get urgentHintMeeting => 'Адвокат ждёт вас. Подключайтесь.';

  @override
  String get urgentHeadCompleted => 'Заявка завершена';

  @override
  String get urgentHeadCancelled => 'Заявка отменена';

  @override
  String get urgentHintCancelled => 'Эта заявка закрыта.';

  @override
  String get urgentHeadExpired => 'Срок заявки истёк';

  @override
  String get urgentHintExpired => 'Заявку не успели принять.';

  @override
  String get urgentOnDutyLawyer => 'Дежурный адвокат';

  @override
  String get urgentYourRequest => 'Ваша заявка';

  @override
  String get urgentLiveHeadline => 'Срочный адвокат';

  @override
  String get urgentLiveSearching => 'Ищем адвоката';

  @override
  String get urgentLiveQueued => 'Ждём дежурного адвоката';

  @override
  String get urgentLiveWaiting => 'ожидание';

  @override
  String get urgentLiveAssigned => 'Адвокат назначен';

  @override
  String urgentLiveContactSoon(String name) {
    return '$name скоро свяжется с вами';
  }

  @override
  String get urgentLiveScheduled => 'Встреча назначена';

  @override
  String urgentLiveScheduledAt(String time) {
    return 'Встреча в $time';
  }

  @override
  String get urgentLiveLeft => 'осталось';

  @override
  String get urgentLiveInProgress => 'Идёт консультация';

  @override
  String get urgentLiveDone => 'Консультация завершена';

  @override
  String get urgentLiveRateHint => 'Не забудьте оценить адвоката';

  @override
  String get urgentLiveCancelled => 'Заявка отменена';

  @override
  String get urgentLiveExpired => 'Срок заявки истёк';

  @override
  String get urgentLiveTimeCame => 'Время встречи пришло';

  @override
  String get urgentLiveEnter => 'Войти';

  @override
  String urgentLiveSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'До встречи $minutes минут',
      few: 'До встречи $minutes минуты',
      one: 'До встречи $minutes минута',
    );
    return '$_temp0';
  }

  @override
  String urgentLiveRateBy(String time) {
    return 'Оцените адвоката до $time';
  }

  @override
  String get urgentDutyMark => 'Дежурный адвокат';

  @override
  String get urgentTrackRequest => 'Заявка';

  @override
  String get urgentTrackLawyer => 'Адвокат';

  @override
  String get urgentTrackWork => 'В работе';

  @override
  String get urgentTrackResult => 'Готово';

  @override
  String get urgentCardLawyers => 'Адвокаты';

  @override
  String get urgentFilterAll => 'Все';

  @override
  String get urgentFilterActive => 'Активные';

  @override
  String get urgentFilterDone => 'Завершённые';

  @override
  String urgentListRate(String time) {
    return 'Оценить · осталось $time';
  }

  @override
  String get urgentListDone => 'Завершена';

  @override
  String get urgentListRated => 'Оценена';

  @override
  String get urgentListCancelled => 'Отменена';

  @override
  String get urgentListExpired => 'Истекла';

  @override
  String get urgentListEmptyTab => 'В этом разделе заявок нет';

  @override
  String get urgentLandingBadge => '24/7';

  @override
  String get urgentLandingBannerTitle => 'Адвокат поможет в любое время';

  @override
  String get urgentLandingBannerText =>
      'Общайтесь по видео, голосом или в чате.';

  @override
  String get urgentLandingNoServices => 'Пока нет услуг';

  @override
  String get urgentKindMetaChat => 'письменно';

  @override
  String get urgentKindAudioNote =>
      'Звонок начинается без видео. При желании включите камеру во время разговора.';

  @override
  String get urgentServiceLeadExpress =>
      'Сразу соединим со свободным дежурным адвокатом';

  @override
  String get urgentServiceLeadTraffic => 'Поговорите с адвокатом о ДТП';

  @override
  String get urgentServiceLeadVideo =>
      'Адвокат проконсультирует вас на видеовстрече';

  @override
  String get urgentServiceLeadChat => 'Консультация с адвокатом в переписке';

  @override
  String get urgentServiceLeadSingle =>
      'Другой адвокат независимо оценит ваше дело';

  @override
  String get urgentServiceLeadGroup =>
      'Несколько адвокатов вместе разберут ваше дело';

  @override
  String get urgentServiceTerms => 'Условия услуги';

  @override
  String get urgentServiceHow => 'Как проходит связь';

  @override
  String get urgentServiceHowCall => 'Звонок · можно с видео';

  @override
  String get urgentServiceHowVideo => 'Через очередь · видеовстреча';

  @override
  String get urgentServiceHowChat => 'Письменно · в защищённом чате';

  @override
  String get urgentServiceHowChoice => 'Через очередь · видео или чат';

  @override
  String get urgentServiceHowGroup => 'Время встречи назначим мы';

  @override
  String get urgentServiceQueuedCall =>
      'Если все заняты, заявка встанет в очередь, и адвокат сам вам позвонит.';

  @override
  String urgentServiceVideoMeeting(String duration) {
    return 'Видеовстреча длится $duration.';
  }

  @override
  String get urgentServiceChatHow =>
      'Вы переписываетесь с адвокатом в защищённом чате. Встреча не нужна.';

  @override
  String urgentServiceChoiceHow(String duration) {
    return 'С адвокатом вы общаетесь по видео или в чате. Видеовстреча длится $duration.';
  }

  @override
  String get urgentAreaHint =>
      'Выберите одну или несколько сфер. По ним подберём адвоката.';

  @override
  String get urgentAreaMiss => 'Выберите хотя бы одну сферу';

  @override
  String get urgentAreaCriminal => 'Уголовные дела';

  @override
  String get urgentAreaCivil => 'Гражданские дела';

  @override
  String get urgentAreaFamily => 'Семейные дела';

  @override
  String get urgentAreaLabor => 'Трудовые споры';

  @override
  String get urgentAreaAdministrative => 'Административные дела';

  @override
  String get urgentAreaEconomic => 'Экономические дела';

  @override
  String get urgentAreaTax => 'Налоговые споры';

  @override
  String get urgentAreaRow => 'Сфера';

  @override
  String get voiceNoteRecord => 'Записать голосовое';

  @override
  String get voiceNoteLabel => 'Голосовое сообщение';

  @override
  String get voiceNoteRecHint => 'Идёт запись · до 10 минут';

  @override
  String voiceNoteRecLeft(int seconds) {
    return 'Осталось секунд: $seconds';
  }

  @override
  String get voiceNotePaused => 'Пауза · можно продолжить';

  @override
  String get voiceNotePause => 'Пауза';

  @override
  String get voiceNoteResume => 'Продолжить';

  @override
  String get voiceNoteStop => 'Остановить и прослушать';

  @override
  String get voiceNoteReview => 'Прослушайте перед отправкой';

  @override
  String get voiceNoteLimitReached => 'Прошло 10 минут, запись остановлена';

  @override
  String get voiceNoteDiscard => 'Удалить запись';

  @override
  String get voiceNotePlay => 'Прослушать';

  @override
  String get voiceNoteSeek => 'Позиция в голосовом';

  @override
  String get voiceNoteSpeed => 'Скорость воспроизведения';

  @override
  String get voiceNoteMicDeniedTitle => 'Нет доступа к микрофону';

  @override
  String get voiceNoteMicDeniedText =>
      'Чтобы записать голосовое сообщение, разрешите приложению Tezkor Himoya доступ к микрофону в настройках телефона.';

  @override
  String get voiceNoteOpenSettings => 'Открыть настройки';

  @override
  String get voiceNoteInCall => 'Во время звонка голосовое не записать';

  @override
  String get voiceNoteTooShort => 'Голосовое сообщение слишком короткое';

  @override
  String get voiceNoteFailed => 'Не удалось включить микрофон';

  @override
  String get voiceNoteMini => 'Голосовое сообщение';

  @override
  String get voiceTextAction => 'Расшифровать';

  @override
  String get voiceTextLangTitle => 'На каком языке голосовое сообщение?';

  @override
  String get voiceTextLangLead =>
      'Текст готовится на самом телефоне. Голосовое сообщение никуда не отправляется.';

  @override
  String get voiceTextLangUz => 'Узбекский';

  @override
  String get voiceTextLangUzLatin => 'Узбекский (латиница)';

  @override
  String get voiceTextLangUzCyrl => 'Узбекский (кириллица)';

  @override
  String get voiceTextLangRu => 'Русский';

  @override
  String get voiceTextLangEn => 'Английский';

  @override
  String get voiceTextLangSoon => 'Скоро';

  @override
  String get voiceTextLangMissing => 'Нет на этом телефоне';

  @override
  String get voiceTextLangDownload => 'Загрузится один раз';

  @override
  String get voiceTextLangSetup => 'Нужна настройка телефона';

  @override
  String get voiceTextLoadingAudio => 'Загрузка голосового сообщения…';

  @override
  String voiceTextModel(String lang) {
    return '$lang: загрузка языковой модели';
  }

  @override
  String get voiceTextModelNote =>
      'Один раз загружается только языковая модель. Голосовое сообщение никуда не отправляется.';

  @override
  String get voiceTextRunning => 'Расшифровка…';

  @override
  String get voiceTextWaitNote =>
      'Длинное голосовое сообщение может обрабатываться несколько минут.';

  @override
  String voiceTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get voiceTextQueued => 'В очереди';

  @override
  String get voiceTextOnDevice => 'Расшифровано на телефоне';

  @override
  String get voiceTextAutoNote => 'Автоматический текст, возможны ошибки';

  @override
  String get voiceTextLowConfidence =>
      'Текст получился неточным. Язык выбран верно?';

  @override
  String get voiceTextChangeLang => 'Сменить язык';

  @override
  String get voiceTextHide => 'Скрыть текст';

  @override
  String get voiceTextShow => 'Показать текст';

  @override
  String get voiceTextMore => 'Ещё';

  @override
  String get voiceTextCopy => 'Копировать';

  @override
  String get voiceTextCopied => 'Текст скопирован';

  @override
  String voiceTextA11y(String text) {
    return 'Расшифровано на телефоне: $text';
  }

  @override
  String get voiceTextErrUzbek => 'Расшифровка узбекской речи скоро появится.';

  @override
  String get voiceTextErrLang => 'Телефон не умеет расшифровывать этот язык.';

  @override
  String voiceTextErrSetup(String lang) {
    return 'На телефоне не установлен язык диктовки ($lang): Настройки → Основные → Клавиатура → Языки диктовки.';
  }

  @override
  String get voiceTextErrDictationOff =>
      'Диктовка выключена: Настройки → Основные → Клавиатура → «Включить диктовку».';

  @override
  String get voiceTextErrModelOffline =>
      'Чтобы один раз загрузить языковую модель, нужен интернет.';

  @override
  String get voiceTextErrFormat =>
      'Не удалось прочитать формат этого голосового сообщения.';

  @override
  String get voiceTextErrEmpty => 'В голосовом сообщении не найдена речь.';

  @override
  String voiceTextErrTooLong(int minutes) {
    return 'Сообщение слишком длинное. Расшифровываем до $minutes минут.';
  }

  @override
  String get voiceTextErrPermission => 'Нет разрешения на распознавание речи.';

  @override
  String get voiceTextOpenSettings => 'Открыть настройки';

  @override
  String get voiceTextErrBusy => 'Телефон занят. Попробуйте чуть позже.';

  @override
  String get voiceTextErrFailed => 'Не удалось расшифровать.';

  @override
  String get voiceTextLangLeadServer =>
      'Узбекский и русский текст готовит Tezkor Himoya. Голосовое сообщение уже сохранено в чате.';

  @override
  String get voiceTextByServer => 'Расшифровал Tezkor Himoya';

  @override
  String voiceTextA11yServer(String text) {
    return 'Расшифровал Tezkor Himoya: $text';
  }

  @override
  String get voiceTextErrNotParticipant =>
      'Вы не участник этого чата. Поэтому расшифровать нельзя.';

  @override
  String get voiceTextErrRateLimited =>
      'Слишком много запросов. Попробуйте чуть позже.';

  @override
  String get voiceTextErrSttUnavailable =>
      'Расшифровка временно не работает. Попробуйте чуть позже.';

  @override
  String voiceTextRetryIn(String time) {
    return 'Повторить · $time';
  }

  @override
  String get voiceTextErrNotFound =>
      'Голосовое сообщение не найдено. Возможно, оно удалено.';

  @override
  String get voiceTextErrLangRejected =>
      'На этом языке расшифровать нельзя. Выберите другой язык.';

  @override
  String get workspaceTitle => 'Мои файлы';

  @override
  String get workspaceCaseTitle => 'Файлы дела';

  @override
  String get workspaceSearchHints =>
      'Введите имя файла или папки\nИмя файла или папки\nПоиск';

  @override
  String get workspaceSearchClear => 'Очистить поиск';

  @override
  String get workspaceFilterRecent => 'Недавние';

  @override
  String get workspaceFilterStarred => 'Избранное';

  @override
  String get workspacePathLabel => 'Расположение';

  @override
  String workspaceStorage(String used, String total) {
    return 'Хранилище: $used из $total';
  }

  @override
  String workspaceStorageAlmost(String used, String total) {
    return 'Хранилище почти заполнено: $used из $total';
  }

  @override
  String workspaceStorageFull(String used, String total) {
    return 'Хранилище заполнено: $used из $total';
  }

  @override
  String workspaceItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элемента',
      many: '$count элементов',
      few: '$count элемента',
      one: '$count элемент',
      zero: 'Пусто',
    );
    return '$_temp0';
  }

  @override
  String get workspaceScanPending => 'Проверяется';

  @override
  String get workspaceScanBlocked => 'Опасный файл';

  @override
  String get workspaceScanPendingOpen =>
      'Файл проходит проверку безопасности. Откройте чуть позже.';

  @override
  String get workspaceScanBlockedOpen =>
      'Файл не прошёл проверку безопасности. Открыть его нельзя.';

  @override
  String get workspaceNewFolder => 'Новая папка';

  @override
  String workspaceNewFolderLead(String place) {
    return 'Папка появится в «$place».';
  }

  @override
  String get workspaceUpload => 'Загрузить';

  @override
  String get workspaceUploadTitle => 'Добавить файлы';

  @override
  String get workspaceUploadScan => 'Сканировать документ';

  @override
  String get workspaceUploadScanHint => 'Камерой, сохранится в PDF';

  @override
  String get workspaceUploadGallery => 'Из галереи';

  @override
  String get workspaceUploadGalleryHint => 'Можно выбрать несколько фото';

  @override
  String get workspaceUploadFiles => 'Выбрать файлы';

  @override
  String workspaceUploadFilesHint(int mb) {
    return 'Несколько файлов, каждый до $mb МБ';
  }

  @override
  String workspaceScanName(String date) {
    return 'Скан $date';
  }

  @override
  String workspaceUploading(int done, int total) {
    return 'Загрузка · $done из $total';
  }

  @override
  String get workspaceUploadStop => 'Остановить';

  @override
  String workspaceUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Загружено $count файла',
      many: 'Загружено $count файлов',
      few: 'Загружено $count файла',
      one: 'Загружен $count файл',
    );
    return '$_temp0';
  }

  @override
  String workspaceUploadFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не загружено $count файла',
      many: 'Не загружено $count файлов',
      few: 'Не загружено $count файла',
      one: 'Не загружен $count файл',
    );
    return '$_temp0';
  }

  @override
  String get workspaceErrQuota =>
      'Достигнут лимит хранилища. Удалите ненужные файлы и попробуйте снова.';

  @override
  String get workspaceErrType => 'Такой тип файла не принимается';

  @override
  String workspaceErrTooBig(int mb) {
    return 'Файл больше $mb МБ';
  }

  @override
  String get workspaceErrEmpty => 'Файл пустой';

  @override
  String get workspaceErrStopped => 'Остановлено';

  @override
  String get workspaceErrPicker => 'Не удалось выбрать файл. Попробуйте снова.';

  @override
  String get workspaceEmptyRoot => 'Файлов пока нет';

  @override
  String get workspaceEmptyRootText =>
      'Храните здесь документы по делам: сканируйте, загружайте из галереи или файлов телефона.';

  @override
  String get workspaceEmptyFolder => 'Папка пуста';

  @override
  String get workspaceEmptyFolderText =>
      'Загрузите файл или создайте в ней новую папку.';

  @override
  String get workspaceRecentEmpty => 'Недавних файлов нет';

  @override
  String get workspaceRecentEmptyText =>
      'Здесь появятся 10 последних загруженных файлов.';

  @override
  String get workspaceStarredEmpty => 'Избранного нет';

  @override
  String get workspaceStarredEmptyText =>
      'Отмечайте важные файлы и папки звёздочкой через «⋮».';

  @override
  String workspaceSearchEmpty(String query) {
    return 'По запросу «$query» ничего не найдено';
  }

  @override
  String get workspaceSearchEmptyText => 'Попробуйте другое слово.';

  @override
  String get workspaceForbiddenTitle => 'Пока недоступно';

  @override
  String get workspaceForbiddenText =>
      'Раздел «Файлы» откроется после подтверждения вашего аккаунта.';

  @override
  String get workspaceActions => 'Действия';

  @override
  String get workspaceMenuShare => 'Поделиться';

  @override
  String get workspaceMenuComments => 'Комментарии';

  @override
  String get workspaceMenuVersions => 'Версии';

  @override
  String get workspaceMenuRename => 'Изменить имя';

  @override
  String get workspaceMenuStar => 'В избранное';

  @override
  String get workspaceMenuUnstar => 'Убрать из избранного';

  @override
  String get workspaceMenuMove => 'Переместить в другую папку';

  @override
  String get workspaceFolderName => 'Название папки';

  @override
  String get workspaceFileName => 'Имя файла';

  @override
  String get workspaceCreate => 'Создать';

  @override
  String get workspaceNameEmpty => 'Введите название';

  @override
  String get workspaceMoveTitle => 'Куда переместить?';

  @override
  String get workspaceMoveTop => 'Верхний уровень';

  @override
  String workspaceMoved(String name) {
    return '«$name» перемещено';
  }

  @override
  String get workspaceSelectMove => 'Переместить';

  @override
  String workspaceMovedMany(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Перемещено $n файлов',
      few: 'Перемещено $n файла',
      one: 'Перемещён $n файл',
    );
    return '$_temp0';
  }

  @override
  String workspaceMovedTo(String name, String folder) {
    return '«$name» перемещён в «$folder»';
  }

  @override
  String get workspaceMoveNewFolderHint => 'Создать и переместить в неё';

  @override
  String workspaceMoveSomeFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Не удалось переместить $n файлов',
      few: 'Не удалось переместить $n файла',
      one: 'Не удалось переместить $n файл',
    );
    return '$_temp0';
  }

  @override
  String get workspaceDropHere => 'Отпустите над папкой';

  @override
  String workspaceDeleteTitle(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String get workspaceDeleteFileLead =>
      'Файл будет удалён навсегда. Это нельзя отменить.';

  @override
  String get workspaceDeleteFolderLead =>
      'Папка удалится вместе со всем содержимым. Это нельзя отменить.';

  @override
  String workspaceDeleteInside(String list) {
    return 'Внутри: $list';
  }

  @override
  String workspaceFoldersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      many: '$count папок',
      few: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String workspaceFilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла',
      many: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String workspaceDeleted(String name) {
    return '«$name» удалено';
  }

  @override
  String get workspaceActionFailed => 'Не удалось выполнить действие';

  @override
  String get workspaceOpenFailed => 'Не удалось открыть файл';

  @override
  String get workspaceShareFailed => 'Не удалось поделиться файлом';

  @override
  String get workspaceOpening => 'Открывается';

  @override
  String get workspaceFileTitle => 'О файле';

  @override
  String workspaceFileAdded(String date) {
    return 'Добавлен: $date';
  }

  @override
  String workspaceCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count комментария',
      many: '$count комментариев',
      few: '$count комментария',
      one: '$count комментарий',
      zero: 'Комментариев пока нет',
    );
    return '$_temp0';
  }

  @override
  String get workspaceCommentsHint => 'Напишите заметку о файле';

  @override
  String get workspaceCommentsEmptyText =>
      'Например: к какому заседанию он нужен или о чём просил клиент.';

  @override
  String get workspaceCommentAdd => 'Добавить';

  @override
  String workspaceVersionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count версии',
      many: '$count версий',
      few: '$count версии',
      one: '$count версия',
      zero: 'Версий пока нет',
    );
    return '$_temp0';
  }

  @override
  String workspaceVersionNumber(int number) {
    return 'Версия $number';
  }

  @override
  String get workspaceVersionUnnamed => 'Версия';

  @override
  String get workspaceVersionAdd => 'Сохранить версию';

  @override
  String get workspaceVersionAddLead =>
      'Текущее состояние файла запишется в историю версий с вашим комментарием.';

  @override
  String get workspaceVersionNote => 'Комментарий (необязательно)';

  @override
  String get workspaceVersionSaved => 'Версия сохранена';

  @override
  String get workspaceVersionsEmptyText =>
      'Сохраняйте версию перед важными изменениями.';

  @override
  String get workspaceSizeUnits => 'Б|КБ|МБ|ГБ';

  @override
  String get workspaceScansFolder => 'Отсканированные документы';

  @override
  String workspaceScansCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n скана',
      many: '$n сканов',
      few: '$n скана',
      one: '$n скан',
    );
    return '$_temp0 · только на этом телефоне';
  }

  @override
  String get workspaceScansEmpty => 'Отсканируйте документ камерой';

  @override
  String get workspaceEmptyShowAll => 'Показать все';

  @override
  String get workspaceClientFolderTag => 'Папка клиента';

  @override
  String get workspaceClientsRootTag => 'Отдельная папка для каждого клиента';

  @override
  String get workspaceChatFiles => 'Файлы из чата';

  @override
  String get workspaceChatFilesFailed => 'Пока не удалось загрузить';

  @override
  String get workspaceChatFilesEmpty => 'В чате пока нет файлов';

  @override
  String workspaceChatVoices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count голосовых',
      few: '$count голосовых',
      one: '$count голосовое',
    );
    return '$_temp0';
  }

  @override
  String get workspaceChatDocs => 'Документы';

  @override
  String get workspaceChatImages => 'Фото';

  @override
  String get workspaceChatVoicesTab => 'Голосовые';

  @override
  String get workspaceChatFilesNone => 'Файлов такого типа нет';

  @override
  String get workspaceChatFromClient => 'Отправил клиент';

  @override
  String get workspaceChatFromMe => 'Отправили вы';

  @override
  String get workspaceChatVoiceNote => 'Голосовое сообщение';

  @override
  String get workspaceChatOpenChat => 'Открыть чат';

  @override
  String get workspaceChatTranscribing => 'Расшифровываем…';

  @override
  String get workspaceChatTranscribe => 'В текст';

  @override
  String get workspaceSttConvert => 'Перевести в текст';

  @override
  String workspaceSttSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count',
      many: 'Выбрано $count',
      few: 'Выбрано $count',
      one: 'Выбран $count',
    );
    return '$_temp0';
  }

  @override
  String get workspaceSttSelectAll => 'Выбрать все';

  @override
  String get workspaceSttSelectCancel => 'Отменить выбор';

  @override
  String workspaceSttSelectLimit(int max) {
    return 'За раз можно выбрать до $max файлов.';
  }

  @override
  String get workspaceSttQueued => 'В очереди';

  @override
  String get workspaceSttProcessing => 'Преобразуется';

  @override
  String get workspaceSttReady => 'Текст готов';

  @override
  String get workspaceSttFailed => 'Ошибка';

  @override
  String get workspaceSttNotAudio => 'Не аудио';

  @override
  String get workspaceSttHint =>
      'Длинные записи могут обрабатываться несколько минут. Приложение можно закрыть. Когда текст будет готов, мы сообщим.';

  @override
  String get workspaceSttLangTitle => 'На каком языке запись?';

  @override
  String get workspaceSttLangAuto => 'Автоматически';

  @override
  String get workspaceSttLangUz => 'O\'zbekcha';

  @override
  String get workspaceSttLangRu => 'Русский';

  @override
  String get workspaceSttLangRuHint =>
      'Если запись на русском, выберите «Русский».';

  @override
  String workspaceSttSheetLead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи будут преобразованы в текст.',
      many: '$count записей будут преобразованы в текст.',
      few: '$count записи будут преобразованы в текст.',
      one: '$count запись будет преобразована в текст.',
    );
    return '$_temp0';
  }

  @override
  String workspaceSttSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи поставлены в очередь',
      many: '$count записей поставлено в очередь',
      few: '$count записи поставлены в очередь',
      one: '$count запись поставлена в очередь',
    );
    return '$_temp0';
  }

  @override
  String get workspaceSttAlreadyReady => 'Текст уже готов';

  @override
  String workspaceSttSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла не аудио. Они не будут преобразованы.',
      many: '$count файлов не аудио. Они не будут преобразованы.',
      few: '$count файла не аудио. Они не будут преобразованы.',
      one: '$count файл не аудио. Он не будет преобразован.',
    );
    return '$_temp0';
  }

  @override
  String get workspaceSttRateTitle => 'Немного подождите';

  @override
  String get workspaceSttRateText => 'За час можно преобразовать до 60 файлов.';

  @override
  String workspaceSttRateWait(String time) {
    return 'Повторите через $time.';
  }

  @override
  String get workspaceSttForbidden =>
      'Преобразование в текст доступно только подтверждённым адвокатам и юристам.';

  @override
  String get workspaceSttFileForbidden => 'У вас нет доступа к этому файлу.';

  @override
  String get workspaceSttFileNotFound => 'Файл не найден. Возможно, он удалён.';

  @override
  String get workspaceSttErrUnreadable =>
      'Файл повреждён или его формат не поддерживается.';

  @override
  String get workspaceSttErrTooLong =>
      'Запись слишком длинная. Максимум 4 часа.';

  @override
  String get workspaceSttErrMissing => 'Файл больше недоступен.';

  @override
  String get workspaceSttErrStale =>
      'Преобразование заняло слишком много времени. Попробуйте ещё раз.';

  @override
  String get workspaceSttErrBusy => 'Сервис сейчас занят. Попробуйте позже.';

  @override
  String get workspaceSttErrFailed =>
      'Не удалось преобразовать в текст. Попробуйте ещё раз.';

  @override
  String get workspaceSttMenuView => 'Открыть текст';

  @override
  String get workspaceSttTitle => 'Текст записи';

  @override
  String get workspaceSttMachine =>
      'Текст подготовлен автоматически. В нём могут быть ошибки.';

  @override
  String get workspaceSttCopied => 'Текст скопирован';

  @override
  String get workspaceSttShareFailed => 'Не удалось поделиться текстом';

  @override
  String get workspaceSttTabText => 'Текст';

  @override
  String get workspaceSttTabTimes => 'По времени';

  @override
  String get workspaceSttNoSpeech => 'Речь не найдена';

  @override
  String get workspaceSttNoSpeechText => 'В записи нет распознаваемой речи.';

  @override
  String get workspaceSttNotRequested => 'Ещё не преобразовано в текст';

  @override
  String get workspaceSttNotRequestedText =>
      'Преобразуйте запись, и текст появится здесь.';

  @override
  String get workspaceSttQueuedTitle => 'Ожидает в очереди';

  @override
  String get workspaceSttProcessingTitle => 'Преобразуется в текст';

  @override
  String get workspaceSttFailedTitle => 'Не удалось преобразовать';

  @override
  String get workspaceSttLangNameUz => 'Узбекский';

  @override
  String get workspaceSttLangNameRu => 'Русский';

  @override
  String get workspaceSttExportTitle => 'Автоматически подготовленный текст';

  @override
  String workspaceSttExportName(String name) {
    return 'Текст $name';
  }

  @override
  String workspaceSttSeek(String time) {
    return 'Слушать с $time';
  }

  @override
  String get workspaceSttCaf =>
      'Запись CAF не принимается. Сохраните её в M4A или WAV.';

  @override
  String get workspaceSttOfferTitle => 'Записи загружены';

  @override
  String workspaceSttOfferText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи можно преобразовать в текст.',
      many: '$count записей можно преобразовать в текст.',
      few: '$count записи можно преобразовать в текст.',
      one: '$count запись можно преобразовать в текст.',
    );
    return '$_temp0';
  }
}

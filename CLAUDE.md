# Tezkor Himoya — Flutter mobil ilova (App Store nashri)

> Claude, bu fayl sen uchun. Kod yozishdan oldin o'qi va amal qil.
> Bu repo — asosiy loyihaning (`karimovkk/TezkorHimoyaApp`) App Store tekshiruvi uchun ajratilgan nusxasi
> (2026-11-28, egasi qarori). Asosiy repodagi o'zgarishlar bu yerga o'zi tushmaydi.

## App Store nashri — MAJBURIY QOIDALAR (2026-11-28, egasi: "to'lovga aloqasi bor narsa umuman qolmasin")

Ilovada to'lov va sotish bo'yicha hech narsa yo'q va qo'shilmaydi: to'lov tizimlari, tarif va obuna, narx va summa,
xarid yoki to'lash tugmalari, chek, bank kartalari, balans va hisob-kitob, komissiya, referal bonuslari, tarif
imkoniyatlari (oila a'zolari), pullik xususiy chat va qo'ng'iroq uzaytirish. Bunday endpointlar chaqirilmaydi,
veb-saytga yo'naltirish ham yo'q.

Egasi qarorlari:
1. **Mijoz — xizmatlar faqat ko'rish uchun.** Xizmat, mutaxassis profili, Tezkor navbatchi advokat va SOS sahifalari —
   ma'lumot. «Buyurtma berish», «So'rov yuborish», «Ulanish» tugmalari va narx yo'q. SOS'da ishonch telefoni qoladi.
2. **Mijoz «Buyurtmalar» tabi qoladi:** mavjud buyurtmalar (ular veb-saytda beriladi) — holat, chat, natija, baho.
   Summa, to'lov, chek yo'q. Hali rasmiylashtirilmagan buyurtmalar ro'yxatda ko'rinmaydi.
3. **Advokat/yurist:** buyurtmalar (yangi buyurtma oynasi, qabul/rad, ish, natija, chat, qo'ng'iroq) qoladi. Summa,
   balans, «Hisob-kitob», komissiya, tariflar, TH AI toji, narx qo'yish, paketlar yo'q. «Xizmatlarim» — ro'yxat va holat.
4. **402 (imkoniyat yoqilmagan):** faqat neytral matn — `commonFeatureUnavailable` («Bu imkoniyat hisobingizda hozircha
   yoqilmagan.»), hech qanday tugma va yo'naltirishsiz. `errorText()` buni o'zi qiladi.
5. Ish kartalaridagi 4 qadam: So'rov → **Qabul** → Jarayonda → Natija (`core/utils/case_step.dart`, `CaseStage.accept`).

Har o'zgarishdan keyin `lib/` da to'lov, narx, tarif va xaridga oid so'zlar qidiriladi — haqiqiy topilma qolmasin
(backend holat satrlari, masalan `payment_status`, faqat buyurtma ko'rinishini aniqlash uchun parsing kodida qolishi mumkin).

App Review uchun: mijoz va tasdiqlangan advokat demo hisoblari kerak (App Store Connect → App Review Information).

## DIZAYN QOIDALARI — HAR SAHIFADA MAJBURIY (2026-11-24, egasi: "umuman bunaqa xatolar qaytib takrorlanmasin")

Yangi sahifa, oyna yoki filtr qo'shishdan oldin va tekshiruvda shu ro'yxat bilan solishtiriladi.

1. **Avtomatik filtr yo'q.** Sahifaga kirilganda hammasi ko'rinadi: birinchi kapsula — «Hammasi» va u tanlangan. "Birinchi bo'sh bo'lmagan", "Yangi", "Faol" kabi filtrni o'zi yoqish taqiqlangan. Faqat havola (`?section=`, `?focus=`) oldindan tanlashi mumkin. Har filtrli sahifada "kirishda «Hammasi»" testi bo'ladi.
2. **Yetim element yo'q.** Filtr kapsulalari doim BITTA qatorda (`CapsuleFilterBar`: sig'sa — ichki joy kichrayadi, sig'masa — so'nuvchi chet bilan suriladi); `Wrap` bilan 2-qatorga 1–2 kapsula tushmaydi. Yolg'iz suzib yurgan matn yoki tugma yo'q — bo'sh holat glifli karta; to'r oxirgi qatorigacha to'la.
3. **Harakat sezilsin.** Filtr yoki ko'rinish almashganda mazmun silliq almashadi (so'nish + kichik siljish, `FilterSwitcher`); "Harakatni kamaytirish"da darhol.
4. **"Shablon" ko'rinish yo'q.** Kulrang KATTA HARF sarlavhalar va oddiy ro'yxat qatorlaridan iborat forma/sahifa qilinmaydi: tepada glifli bosh, glifli kartalar, tanlov — glifli kartochkalar, pastda bitta asosiy tugma; kirishda yengil navbatli paydo bo'lish.
5. **Oynalar (pastki oyna)** — `SheetFrame`/`ActionSheet`: tepada glif va aniq sarlavha, qisqa izoh, bitta asosiy amal; silliq ochilish; Material dialog yo'q.

## Asosiy qoidalar

- **Til:** foydalanuvchi o'zbek tilida yozadi, javoblar va izohlar o'zbek tilida.
- **Dizayn:** egasining uslubi (`docs/DIZAYN_TIZIMI.md`). Ranglar logodan: ko'k `#0055F0` (`AppColors.brandBlue`), qora-kulrang
  `#1C1C20` (`AppColors.brandInk`); shriftlar Onest (sarlavha) va Inter (matn); belgilar fonsiz, bir rangli
  (`AppGlyphs`, Phosphor — faqat `AppIcons`). Material `Icons.*`, `AlertDialog`, `DropdownButton`, `PopupMenuButton` ishlatilmaydi:
  `AppSelectField`, `showSelectSheet`, `showActionSheet`/`SheetFrame`.
- **Web loyiha** (`lex-go/law`) faqat backend shartnomasi uchun o'qiladi, dizayni olinmaydi.
- **Taxmin qilma:** endpoint yoki maydon noaniq bo'lsa — web kodda qidir yoki foydalanuvchidan so'ra.
- **Animatsiya:** tinch turganda kadr yo'q; "Harakatni kamaytirish" — `reduceMotionOf` (`core/utils/reduce_motion.dart`);
  `AnimatedSize` o'rniga `MotionSize`.
- **Matn:** tabiiy o'zbekcha, bir gapda bitta fikr, "—" bilan yopishtirilgan sun'iy gaplar yo'q, ruscha so'z yo'q;
  uz/ru/en birga. "server" so'zi ilova matnlarida ishlatilmaydi.
- **Commit:** faqat foydalanuvchi so'raganda.

## Loyiha haqida

- **Nomi:** Tezkor Himoya (eski nomi LexGo). Kodda va matnlarda faqat "Tezkor Himoya".
- **Nima:** O'zbekistondagi huquqiy xizmatlar platformasining mobil ilovasi. Mijozlarni advokat va yuristlar bilan bog'laydi.
- **Platformalar:** Android (minSdk 24), iOS (15.0+).
- **Tillar:** uz (asosiy — amaldagi lotin), uz yangi lotin (`uz_Latn`), uz kirill (`uz_Cyrl`), ru, en (2026-11-18; tepadagi bo'limga qarang).
- **Rollar:**
  - `client` → mijoz (`/c/*`);
  - `yurist` → lawyer, `advokat` va `advokat_tashkiloti` → advocate (`/s/*`);
  - boshqa rollar → `/use-web` ("veb-saytdan foydalaning").
- **Backend:** standart manzil `https://lexgo.api.cognilabs.org` va `wss://lexgo.api.cognilabs.org`. Bu PRODUCTION, test manzili hali yo'q. `--dart-define=API_BASE=... WS_BASE=...` bilan almashtiriladi.

## Stack (o'rnatilgan versiyalar)

| Soha | Tanlov |
|---|---|
| Flutter / Dart | 3.50 / 3.14. **Material: `package:material_ui/material_ui.dart`** (`flutter/material.dart` eskirgan, ishlatma). Cupertino: `cupertino_ui` |
| Holat | `flutter_riverpod` 3.5: `Notifier` / `AsyncNotifier`. Family: `AsyncNotifierProvider.autoDispose.family<N, S, A>(N.new)`, argument konstruktor orqali. Avtomatik retry o'chirilgan (`main.dart`) |
| Navigatsiya | `go_router` 18, `StatefulShellRoute.indexedStack` |
| HTTP | `dio`, faqat `ApiClient` orqali (`ref.read(apiClientProvider)`). `Dio()` ni o'zing yaratma |
| Token | `flutter_secure_storage` (`SecureStore`) |
| Real-time | `web_socket_channel` → `WsClient`; umumiy socket `userSocketProvider` |
| Qo'ng'iroq | `livekit_client` |
| Fayllar | `file_picker`, `path_provider`, `open_filex` (`FileOpener`) |
| Havolalar | `url_launcher` faqat `Links` orqali (sxema tekshiruvi) |
| Tarjima | ARB qismlari + `tool/l10n.dart` (pastda) |
| JSON | Qo'lda `fromJson` + `core/network/json_read.dart` (code generation yo'q) |

## Buyruqlar

```bash
flutter pub get
dart run tool/l10n.dart      # tarjimalarni yig'ish + flutter gen-l10n
flutter analyze              # 0 issue bo'lishi shart
flutter test
flutter run                  # standart: production backend
flutter run --dart-define=API_BASE=https://<backend> --dart-define=WS_BASE=wss://<backend>
flutter test test_preview/home_preview_test.dart          # dizayn ko'rinishi → build/previews/*.png
tool/design_tour.sh integration_test/auth_tour_test.dart # simulyatorda rasmlar → img-live/
```

## Struktura

```
lib/
├── main.dart                 ProviderScope (retry o'chiq) + Prefs + intl
├── app.dart                  MaterialApp.router: tema, til, delegatlar, lifecycle, sessiya xabarlari
├── core/
│   ├── config/env.dart       API_BASE, WS_BASE, LIVEKIT_URL, WEB_BASE, User-Agent
│   ├── providers.dart        secureStoreProvider, prefsProvider, apiClientProvider, localeProvider, langCodeProvider, themeModeProvider
│   ├── network/              api_client (refresh, 403 hodisalari, kontakt tekshiruvi, upload, download),
│   │                         api_error, json_read, paged (Page<T>), ws_client (ladder/exponential, ping)
│   ├── session/              app_user (AppUser, AppRole), role_policy (/me/navigation),
│   │                         seller_access (/lawyers/me/cabinet), session_controller (sessionProvider)
│   ├── realtime/             user_socket (/ws/users/me), badges (bildirishnoma va chat hisoblagichlari)
│   ├── calls/call_session.dart   LiveKit ulanish ma'lumoti (ekrani features/calls da)
│   ├── live_activity/        live_content (LiveKind, LiveHeader, LiveContent, LiveAlert), live_activity_service (liveActivityProvider)
│   ├── router/               routes (yo'l konstantalari), redirect (kim qayerga), app_router (kompozitsiya ildizi), navigator_keys
│   ├── storage/              secure_storage (token + keshlangan user), prefs (til, tema, mehmon AI, kutilayotgan roziliklar)
│   ├── theme/                app_colors (brend palitrasi, AppTone), app_text, app_theme (komponent uslublari)
│   ├── l10n/                 parts/<bo'lim>/{uz,ru,en}.arb → app_*.arb → gen/ (qo'lda tegma)
│   ├── utils/                phone_format, money, date_format, validators, error_text, contact_guard, links, file_opener
│   └── widgets/              app_button, app_text_field (+PasswordField), phone_field, otp_field, otp_timer, app_logo,
│                             loading_view, error_view, empty_view, async_view, status_chip, notification_bell, dialogs,
│                             tick_checkbox (web'dagi animatsiyali katakcha)
└── features/
    ├── auth/  legal/  shell/  home/  lawyers/  urgent/  calls/  documents/  orders/
    ├── chat/  ai/  notifications/  profile/  seller/  support/
    └── <bo'lim>/{data/{models/, <bo'lim>_api.dart, <bo'lim>_repository.dart}, logic/, ui/{widgets/}}
        seller/ ichida: data|logic|ui/widgets/cabinet (profil, xizmatlar, ichki sahifalar), .../home (bosh sahifa), .../work (buyurtmalar, Tezkor, hujjatlar, ishlar)
docs/
├── DIZAYN_TIZIMI.md          dizayn tizimi qoidalari
└── YANGI_LOTIN_ALIFBOSI.md   yangi lotin alifbosi tadqiqoti
test/core/, test/features/<bo'lim>/, test/helpers/app_harness.dart (widget testlari uchun MaterialApp + delegatlar)
```

**Foydali core yordamchilari:**
- **`json_read`:**
  - `pick()`: birinchi bo'sh bo'lmagan qiymat;
  - `pickDefined()`: JS `??` kabi, bo'sh matn ham qiymat hisoblanadi.
- **`Routes`:**
  - `lawyersFiltered(q:, area:, region:, type:)`;
  - `aiAsk(q)`: AI ekrani `q` ni avtomatik yuboradi;
  - `chatJoin(seller:, roomId:, callId:)`: chatni ochib, qo'ng'iroqqa qo'shiladi;
  - `chatFor(seller:, roomId:)`.
- **`ApiClient`:**
  - `get/post(cancelToken:)`;
  - muddati 30 soniyada tugaydigan token so'rovdan oldin yangilanadi.
- **`CallSession.fromJson`:** LiveKit `http(s)` manzilini `ws(s)` ga aylantiradi (`livekitWsUrl`).
- **`sessionProvider.notifier`:**
  - `patchUser({...})`: `/auth/me` qayta o'qilmaguncha foydalanuvchini lokal yangilaydi;
  - `reloadSellerAccess(throwOnError:)`.
- **`ApiClient.upload(method: 'PUT')`:** multipart PUT ham mumkin.
- **`FileOpener.share(file)`:** saqlash yoki ulashish oynasi.
- **Ochiq savollar va cheklovlar:** `docs/OCHIQ_SAVOLLAR.md`.
- **Qo'shimcha paketlar:**
  - `share_plus`: ulashish oynasi;
  - `image`: avatarni JPEG ga siqish;
  - `flutter_svg`: SVG QR kod.

**`TEZKOR_HIMOYA_FLUTTER.md` dan farqlar (sababi bilan):**
- **Sessiya:** `core/session/sessionProvider` da, `auth/logic` da emas. Hamma bo'lim joriy foydalanuvchini o'qiydi, bo'limlar esa bir-birini import qilolmaydi. `auth` bo'limi faqat kirish oqimlarini o'z ichiga oladi va oxirida `sessionProvider.notifier.signIn(...)` ni chaqiradi.
- **User socket va hisoblagichlar:** `core/realtime` da, chunki chat, bildirishnoma, qo'ng'iroq va so'rovlar birgalikda ishlatadi.
- **Yangi bo'limlar:**
  - `legal`: majburiy roziliklar va huquqiy hujjatlar;
  - `calls`: LiveKit qo'ng'iroq ekrani va kiruvchi qo'ng'iroqlar.
- **Holat vidjetlari:** alohida fayllarda (bitta faylda bitta vidjet), `AsyncView` 4 holatni bitta joyda ko'rsatadi.
- **Tarjimalar:** bo'limlarga bo'lingan (parallel ish uchun), `tool/l10n.dart` ularni birlashtiradi.

## Arxitektura qoidalari

1. **Yo'nalish:** faqat **ui → logic → data**. UI Dio'ni ham, JSON'ni ham ko'rmaydi.
2. **Importlar:**
   - Bo'lim faqat `core/` ni va O'Z papkasini import qiladi. Boshqa bo'limni import qilmaydi.
     - **Yagona istisno:** `auth` → `legal` (ro'yxatdan o'tishdagi rozilik ro'yxati). `legal` boshqa bo'limlarni import qilmaydi.
   - Ekranlar bir-birini `Routes` konstantalari (`core/router/routes.dart`) va `context.push/go` orqali ochadi.
   - `app_router.dart` ni faqat `app.dart` import qiladi.
3. **API chaqiruv:** har biri `ApiClient` orqali (`get/post/put/patch/delete/send/upload/download`). Xato bo'lsa `ApiError` tashlanadi. Uzoq so'rovlar (AI javobi, hujjat generatsiyasi) uchun `receiveTimeout: ApiClient.longReceiveTimeout`.
4. **Ekran holatlari:** har ekran 4 holatni ko'rsatadi: yuklanmoqda, xato ("Qayta urinish" bilan), bo'sh, ma'lumot. `AsyncView` (yoki `AsyncValue.when`) ishlat.
   - Xato matni: `errorText(context, e, codes: {...})`.
   - Maydon xatolari: `fieldErrorsOf(e, lang)`.
   - Qisqa xabar: `showSnack` / `showErrorSnack`.
5. **Matnlar:** kodga qattiq yozilmaydi. Har matn uchala tilda ARB qismida bo'ladi.
6. **Ranglar:** `Theme.of(context).colorScheme` va `AppTone` dan olinadi. `Color(0x...)` ni widget ichida yozma.
7. **Testlar:** har model uchun `fromJson` testi (`test/features/<bo'lim>/`), zaxira kalitlari bilan.
8. **Nomlar:** fayl va klass nomlari `snake_case.dart` va `UpperCamelCase`. Bitta faylda bitta asosiy widget yoki klass. Importlar `package:tezkor_himoya_app/...`.
9. **O'zgarishlar:** kichik va aniq bo'lsin. So'ralmagan bo'limni qayta yozma.
10. **Ekran shablonlari:** klass nomi va konstruktori `app_router.dart` da ishlatiladi. Uni o'zgartirma, faqat ixtiyoriy parametr qo'shish mumkin.

### Tarjima qo'shish

- **Joyi:** `lib/core/l10n/parts/<bo'lim>/uz.arb`, `ru.arb`, `en.arb`.
- **Kalit nomi:** bo'lim nomi bilan boshlanadi. `lawyers` → `lawyersTitle`, `seller_work` → `sellerWorkOffers`, umumiy → `commonRetry`.
- **Til:** har kalit uchala tilda (uz/ru/en) bo'ladi. Kirill (`uz_Cyrl`) va yangi lotin (`uz_Latn`) variantlari `tool/l10n.dart` bilan uz dan avtomatik yasaladi; o'z yozuvida qolishi kerak bo'lgan matn (til nomi, brend) — `parts/<bo'lim>/uz_Cyrl.arb` / `uz_Latn.arb` da qo'lda.
- **Placeholder:** `{name}`. Uning `@kalit` metama'lumoti FAQAT `uz.arb` da (shablon).
- **Yig'ish:** keyin `dart run tool/l10n.dart`. Kodda `AppLocalizations.of(context).lawyersTitle` (`core/l10n/gen/app_localizations.dart`).
- **Manba:** web'dagi tayyor tarjimalar `law/messages/{uz,ru,en}.json` da (next-intl). Kerakli matnni o'sha yerdan ol, atamalar bir xil bo'lsin.
- **Server xabarlari:** faqat o'zbekcha keladi. `errorText` ru/en uchun kod yoki statusga qarab o'z matnini beradi.

## Xavfsizlik qoidalari (MAJBURIY)

- **Tokenlar:** faqat `SecureStore` da. `Prefs`, fayl yoki logga yozma.
- **OTP kod:** hech qayerda saqlama, `print`/`debugPrint`/log qilma, analytics'ga yuborma. Parol va tokenni ham log qilma.
- **Telefon raqami:** ekranda yashirilgan ko'rinishda (`maskUzPhone`). To'liq raqam faqat egasining profilida ko'rinadi.
- **`verification_id`:** bir martalik, ishlatilgandan keyin tashla.
- **Tashqi havolalar:** faqat `Links` orqali ochiladi (https; Telegram uchun `tg://` ham).
- **Fayllar:** chat, shartnoma va hujjat fayllari faqat Bearer bilan yuklanadi (`ApiClient.download` + `FileOpener`). Oddiy havola sifatida ochilmaydi.
- **Kontakt almashish:** buni chetlab o'tadigan funksiya qo'shma.
- **Test ma'lumoti:** test va demo ma'lumotni production kodiga qo'shma.

## Yangi bo'lim qo'shish retsepti

1. **Endpoint:** `docs/web_contract_report.md` va `law/lib/services/*.ts` dan endpoint, metod, body va javob kalitlarini top.
2. **Model:** `features/<nom>/data/models/` ga model + `fromJson` (`pick`/`str`/`numOf`) + test.
3. **API:** `features/<nom>/data/<nom>_api.dart` — `ApiClient` orqali chaqiruvlar.
4. **Repository:** `features/<nom>/data/<nom>_repository.dart` — JSON → model.
5. **Controller:** `features/<nom>/logic/*_controller.dart` — `AsyncNotifier`/`Notifier`.
6. **Ekran:** `features/<nom>/ui/` — 4 holat.
7. **Router:** `core/router/routes.dart` + `app_router.dart` ga yo'l qo'sh.
8. **Tarjima:** `parts/<nom>/` ga 3 tilda matn, keyin `dart run tool/l10n.dart`.
9. **Tekshiruv:** `flutter analyze` (0 issue) va `flutter test`.

## Ish tartibi

- Ish tugagach, nima qilinganini qisqa ayt: qaysi fayllar o'zgardi va qanday tekshirildi.
- Endpoint yoki maydon topilmasa, uni o'ylab chiqarma. Web kodda qidir, topilmasa foydalanuvchidan backend savoli sifatida so'ra.
- Foydalanuvchining skrinshotlari va shaxsiy fayllarini commit qilma.

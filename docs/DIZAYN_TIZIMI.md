# Dizayn tizimi (2026-11-14)

Ilovaning o'z dizayni: mobil uchun qulay, tushunarli, yumshoq animatsiyali, premium.

**Asosiy qoida:** web frontend (`lex-go/law`) joylashuvi va dizayniga QARALMAYDI va undan KO'CHIRILMAYDI (foydalanuvchi qoidasi). Web kodi faqat backend shartnomasi uchun o'qiladi.

**Namunalar:**
- **Bosh sahifa:** `lib/features/home/ui/`.
- **Kirish sahifalari:** `lib/features/auth/ui/` (`AuthPage`).

## Ko'rinish

- **Fon:**
  - mijoz ekranlarida — `scaffoldBackgroundColor` (och kulrang `#F5F6F8`), ustida oq kartalar;
  - kirish sahifalari — oq.
- **Kartalar:** `AppCard`.
  - Burchak 20, yumshoq soya (qorong'i temada — ingichka chegara).
  - Bosilsa biroz kichrayadi.
  - Orasi 10–12.
- **Sahifa chetlari:** gorizontal 16. Bo'limlar orasi 22.
- **Gorizontal ro'yxatlar:** ekran chetigacha boradi, ichida 16 dan boshlanadi (`clipBehavior: Clip.none`).
- **Bo'lim sarlavhasi:** `SectionHeader(title, actionLabel: "Barchasi", onAction)`.
- **Matn:**
  - sarlavha — `titleLarge`/`titleMedium` (w700);
  - karta nomi — `titleSmall`;
  - izoh/meta — `bodySmall` + `onSurfaceVariant`.
  - Matn kodga yozilmaydi, hammasi ARB'da (uz/ru/en).
- **Tab ildiz ekranlari:** `AppBar(centerTitle: false, title: ...)`, fon ekran foni bilan bir xil.
- **Ichki ekranlar:** `AppBar` + orqaga (Phosphor belgisi temadan o'zi keladi).
- **Ranglar:** faqat `Theme.of(context).colorScheme`, `AppTone`, `AppColors.heroGradient/avatarGradient`. `Color(0x...)` va `Colors.*` vidjet ichida yozilmaydi.
- **Asosiy tugma:** `AppButton` (52 px).
- **Ikkinchi darajali "och" tugma:** `AppButton(kind: AppButtonKind.tonal)` yoki `FilledButton(style: AppButton.tonalStyle(context))`. Qorong'i temada kontrast uchun `primaryContainer` ishlatiladi. Tema hamma `FilledButton`'ni to'q ko'k qiladi, `FilledButton.tonal` ishlamaydi.

## Ochiladigan ro'yxatlar (foydalanuvchi talabi, 2026-11-14)

- Oddiy Material `DropdownButtonFormField`, `DropdownMenu`, `PopupMenuButton` **ishlatilmaydi**: ular ekranning yarmini egallaydi va ilova uslubiga mos emas.
- Tanlash — `AppSelectField`. Amallar ("⋯" menyu) — `showSelectSheet` (`selected` berilmaydi, xavfli amal `destructive: true`).

## Pastki menyu va tab sahifalari

- Qobiq `Scaffold(extendBody: AppTabBar.native)`: iOS 26+ da kontent shisha menyu ostidan o'tadi.
- Tab ildiz sahifasidagi ro'yxatga aniq `padding` berilgan bo'lsa, pastiga `MediaQuery.paddingOf(context).bottom` qo'shing. Aks holda oxirgi element menyu ostida qoladi.

## Qadamli oqimlar (ro'yxatdan o'tish, parolni tiklash)

- `AuthFlowScaffold`: tepada orqaga tugmasi, `StepProgress` va "1/2"; pastda mahkamlangan "Davom etish".
- Ro'yxatdan o'tishda kod kanali va kasb (advokat/yurist) — qadam emas, pastdan chiqadigan oynalar: `RegisterChannelSheet` ("Kod olish") va `ProRoleSheet` (formadagi rol joyi `RegisterRoleSlot` dan).
- Qadam mazmuni `FlowHeader` bilan boshlanadi: hamma qadamda bir xil balandlikda.
- Almashish — `StepSwitcher`: eski qadam pastga tushib yo'qoladi, yangisi joyida paydo bo'ladi.
- Yakun — `AuthDoneView` (yashil ✓, keyin ilovaga kirish).

## Bosh sahifa bannerlari (2026-11-15, foydalanuvchi namunasi)

- **Ko'rinish:** markazda bitta banner (3:1, burchak `AppTheme.radiusLg`), ikki yondan qo'shnilari ~14 pt ko'rinadi, oralig'i 10 pt. Yorug' temada yengil ko'k soya, qorong'ida soyasiz. Eski "Tezkor Navbatchi Advokat" kartasidan pastroq (telefonda ~113 pt).
- **Harakat:** har 5,2 s da keyingisiga 0,9 s davomida `easeInOutCubic` bilan suriladi — doim oldinga, cheksiz. Barmoq tekkanda to'xtaydi va hamma barmoq ko'tarilgach to'liq 5,2 s kutadi; klaviatura fokusi, boshqa tab, ustidagi ekran, ekrandan tashqarida turishi, ilova fonda, "Harakatni kamaytirish" (iOS va Android) yoki ekran o'quvchi — to'xtaydi.
- **Bosish:** surilish paytida ham ishlaydi — barmoq ostidagi banner ochiladi.
- **Silliqlik:** rasmlar zichlikka mos o'lchamda oldindan yechiladi (`ResizeImage` + `precacheImage`, oyna kengligiga bog'liq emas), har banner `RepaintBoundary` da, keyingi bannerlar oldindan quriladi. O'lchov: ~615 kadrda birontasi 16 ms dan oshmadi.
- **Keng ekran:** karusel ≤ 600 pt, yon bannerlar uning chegarasidan tashqarida chizilmaydi (faqat yonlardan kesiladi, soya qoladi).
- **Rasmlar:** foydalanuvchidan (ChatGPT), `assets/images/banners/` — 1200 px JPEG. Yangi banner shu o'lcham va nisbatda qo'shiladi.

## Belgilar: fonsiz va bir rangli (2026-11-16, foydalanuvchi talabi)

- **Fon yo'q:** ro'yxat, menyu va kartadagi belgilar (`IconTile`, `MenuTile`) to'rtburchak (yoki boshqa) fonsiz — faqat belgining o'zi, joy o'lchami avvalgidek.
- **Uslub:** "Xizmatlar" belgilari kabi — tekis to'ldirilgan ko'k shakl, ichki detallari shaffof, yumaloq burchaklar. Rasm variantlari ChatGPT'da shu namuna bilan 4 × 4 to'plamlarda yasalgan (`design/glyphs/`), ilovada `assets/images/glyphs/` va `AppGlyphs` orqali. Rasmi yo'q belgi — Phosphor (fonsiz).
- **Rang:** doim `primary`. Istisno: `error` (o'chirish, chiqish) va kulrang (nofaol). Statuslar ham rang-barang emas (mutaxassis profili: `AppTone.info`).

## Huquqiy yo'nalishlar (2026-11-16, foydalanuvchi rasmlari)

- **Karta (`LegalAreasRow`):** oq `AppCard` (burchak 20). Tepada karta chetidan 6 pt ichkarida illyustratsiya paneli — burchagi 14 (kartanikiga mos), och ko'k gradient (`AppColors.artPanelGradient`: tepada `primary` 11 %, pastda 4 %; qorong'i temada karta rangidan 24 → 10 %). Panel shart: rasmning oq qismlari (qog'oz, oq mashina, kaska) oq karta bilan qo'shilib ketmasin. Ostida nom (`titleSmall`) va kulrang izoh (`bodySmall`, 3 qatorgacha).
- **Rasmlar:** rangli illyustratsiya o'z ranglarida qoladi — "Xizmatlar" belgilaridek tema rangiga bo'yalmaydi. Manba 1254 px (shaffof fon) → shaffof chetlari kesilib, 375×300 (5:4) kanvasga sig'diriladi: hammasi bir xil balandlikda, kartada 125×100 pt. Birinchi yuklanishda 220 ms da paydo bo'ladi (keshdan — darhol).
- **O'lchamlar:** karta eni = (ekran − 40) / 2,15 — ikki karta va uchinchisining chekkasi doim ko'rinadi (surish mumkinligi bilinadi). 390 pt+ da o'zbekcha eng uzun nom ("Iste'molchi huquqlari") ham bir qatorda. Kartalar bir xil balandlikda — eng ko'p matnlisiga tenglashadi (`IntrinsicHeight`). Katta matnda karta eng uzun so'z sig'adigan darajada kengayadi.
- **Silliqlik (simulyator, debug):** barmoq bilan surishda 544 kadrning birortasi 16 ms dan oshmadi, qurish ≤ 3 ms, chizish ≤ 2 ms (`integration_test/legal_areas_tour_test.dart` → `TIMINGS`).
- **Yangi yo'nalish qo'shilsa:** rasm `design/yonalishlar/` ga, ilovaga `assets/images/areas/<kalit>.png` (375×300, shaffof chetlari kesilgan), kalit `homeLegalAreas` ga.

## "Jarayondagi ishlar" kartasi (2026-11-16, foydalanuvchi namunasi)

- **Tuzilma:** tepada chapda ish raqami ("ISH" + ko'k `#MP-…`) va xizmat nomi, o'ngda mutaxassis (kulrang "Mutaxassis", qalin ism, 38 pt bosh harfli avatar `AppColors.avatarGradient`); o'rtada 4 qadamli kuzatuv (`HomeOrderTrack`); eng pastda 44 pt "Chatni ochish" (to'liq kenglikda; chat yopiq bo'lsa tugma yo'q). ID "Mutaxassis" yozuvi bilan bir tayanch chizig'ida; backendning mijozga matni ko'rsatilmaydi; karta bosilsa ish ochiladi.
- **Kuzatuv (uchinchi variant, foydalanuvchi namunasi — belgilar doira ichida):** har qadam — chiziq ustidagi 42 pt doira, ichida 22 pt belgi; ostida qisqa nom (12 pt, o'rtada). Ustunlar karta chetidan chetigacha yoyilgan: kengligi — doira (nur bilan) va nom kengligi, oralig'i teng (sig'masa — 4 teng ustun, nom bir necha qatorda). Chiziq 4 pt, doiralar ortida.
  - O'tilgan: to'q (`onSurface`) doira, ichida karta rangidagi belgi; nom to'q w700.
  - Hozirgi: ko'k (`primary`) doira, atrofida 5 pt nur (`primary` 18 %), ichida `onPrimary` belgi; nom ko'k w700. Chiziq unga to'qdan ko'kka o'tib keladi.
  - Keyingi: och kulrang doira (karta ustida `onSurface` 8 %, qorong'ida 14 %), belgi va nom `onSurfaceVariant` 55 % (qorong'ida 60 %).
  - Ochilganda chiziq 0,9 s `easeOutCubic` bilan to'ladi, doiralar chiziq yetganda rang oladi.

## Live Activity — Dynamic Island va ekran qulfi (iOS 16.2+, 2026-11-15)

Foydalanuvchi so'rovi: "wow effekt", chiroyli va qulay. To'rt tur: Tezkor advokat so'rovi, qo'ng'iroq, advokatning javob muddati, yordam murojaati.

- **Kod:** dizayn — `ios/TezkorLiveActivity/LiveActivityViews.swift` (SwiftUI), ma'lumot — `TezkorActivityAttributes.swift`, ko'prik — `ios/Runner/LiveActivityBridge.swift`, Dart — `lib/core/live_activity/`. Matnlar Flutter'dan (ARB) tayyor keladi.
- **Tuzilma (ekran qulfi va kengaygan orol bir xil):** tepada logo + "Tezkor Himoya" va tur kapsulasi; pastda **bitta qatorda** belgi (avatar, muddat halqasi yoki rangli belgi) — sarlavha va izoh — katta taymer (ostida "qoldi"/"kutilmoqda"); eng pastda qadamlar chizig'i. **Matn belgidan pastga tushmaydi** (foydalanuvchi talabi): Dynamic Island'ning markaziy hududi ishlatilmaydi, chunki u kamera ostiga tushib matnni pastga surardi.
- **Ixcham orol:** chapda rangli doiradagi belgi, o'ngda taymer (yoki operator/advokat bosh harflari, o'qilmagan javoblar soni). **Minimal:** belgi yoki muddat halqasi.
- **Ranglar:** orol foni qora; ko'k `#3B74FF` (brend ko'kining qorong'i fondagi varianti, WCAG AA), qo'ng'iroq — yashil, javob muddati — sariq (o'tsa qizil), yordam — moviy, tugagan — yashil. Ekran qulfi kartasi: to'q ko'k → `#1C1C20` gradient va burchakda tur rangidagi nur.
- **O'zi yuradigan qismlar:** taymerlar va muddat halqasi tizimda yuradi (ilova fonda bo'lsa ham). Muddat o'tganda (`staleAt`) karta o'zi qizil "Javob muddati tugadi" holatiga o'tadi.
- **Alert:** muhim o'zgarishda (advokat biriktirildi, operator javob berdi...) orol bir lahza kattalashadi.
- **Maxfiylik:** ekran qulfida xabar matni, mavzu va telefon raqami ko'rsatilmaydi.
- **Tekshiruv:** `tool/design_tour.sh integration_test/live_activity_tour_test.dart` → `img-live/32_live_activity/` (haqiqiy orol `SHOTB` — niqob qora, aks holda orol rasmga tushmaydi; `maket/` — ekran qulfi va orol maketlari, `ImageRenderer`. Maketda muddat halqasi o'rniga belgi chiqadi — `ProgressView(timerInterval:)` faqat haqiqiy Live Activity'da chiziladi).

## Ikonkalar — `AppIcons` (Phosphor)

- **Faqat `AppIcons.*`.** Material `Icons.*` taqiqlangan. Kerakli ikonka yo'q bo'lsa — `lib/core/theme/app_icons.dart` ga qo'shishni so'rang (bo'lim agenti o'zi qo'shmaydi).
- **Holatlar:**
  - **Regular (kontur):** oddiy holat.
  - **Fill:** tanlangan/faol holat.
  - **Duotone (`duo*`):** katta bezak (`IconBadge`, bo'sh holat, bosh sahifadagi "Xizmatlar" kartalari). Duotone har doim `DuoIcon` orqali chiziladi; `IconBadge` esa uni o'z jadvalidagi qalin bir rangli rasmga almashtiradi (`StateGlyphs`).
- **O'lchamlar:**
  - matn ichida — 16–18;
  - tugma va qator — 20–22;
  - `IconTile` — 38–44;
  - `IconBadge` — 56–90 (joy; belgining o'zi joyning ~70 %i), `EmptyView`/`ErrorView` — 90.

## Tayyor vidjetlar (`lib/core/widgets/`)

| Vidjet | Qayerda |
|---|---|
| `AppCard` | har qanday karta (bosiladigan bo'lsa `onTap`) |
| `SectionHeader` | bo'lim nomi + "Barchasi ›" |
| `MenuTile` / `MenuGroup` | profil, sozlamalar, ro'yxat menyulari (belgi + nom + izoh + ›) |
| `IconTile` | yumaloq kvadrat belgi (tanlanganda to'liq rang) |
| `IconBadge` | holat belgisi (2026-11-19): **fonsiz** (doira yo'q), ilovaning qalin bir rangli belgisi (`StateGlyphs` → `assets/images/glyphs/…`; rasmi yo'q yoki harakati rasmga sig'maydiganlari — lupa, "×"/"✓" doira, soat, kalit — kod bilan, `StateShape`), ma'nosiga mos **cheksiz harakat** (`StateMotion`: lupa ∞ bo'ylab qidiradi, yulduz uchqunlar bilan chaqnaydi, qulf silkinadi, qo'ng'iroqcha jiringlaydi, chat "yozmoqda…", qum soat ag'dariladi, soat mili "chiq-chiq" yuradi va h.k.). Ma'noga zid bo'lsa — `motion:` (`EmptyView`/`ErrorView` ham): tasdiqlanmagan "✓"/qalqon, AI sahifasidagi bo'sh tarix — `float`. Faol qism ≤ 2,6 s, keyin dam (≥ 1 s) — kadr so'ralmaydi; hamma belgi bitta umumiy "urish"da (`StateBeat`, 3,6 s; yangi belgi qo'shilganda bosqich qayta boshlanmaydi). Yashirin tab / ustida sahifa / ilova fonda — to'xtaydi; ekrandan tashqarida, ustida oyna (dialog, pastki oyna), shu sahifadagi maydonga yozilayotganda (lupadan boshqasi) — navbatni o'tkazadi va to'siq ketgach (surish to'xtaganda, yozish tugaganda, oyna yopilganda) ~0,25 s da harakat qiladi; "Harakatni kamaytirish" — tinch belgi. Kichik joyda (< 64 pt) siljish kattaroq. Ostidagi matngacha oraliq — `IconBadge.gapBelow(size)` (belgining shaffof hoshiyasi hisobga olinadi). Ko'rinish: `test_preview/state_icons_preview_test.dart` |
| `DuoIcon` | ikki ohangli belgi |
| `SuccessBadge` | muvaffaqiyat (holat belgilari oilasida): fonsiz yashil yaxlit doira, ichida "✓" o'yilib chiziladi, qisqa nurlar bir marta tarqaladi; so'ng aynan shu ko'rinishdagi jonli `IconBadge` (`duoCheckCircle`) ga o'tadi. Och doira foni yo'q |
| `FadeSlideIn` | yumshoq paydo bo'lish (ro'yxatda `delay: 40ms * i`, ko'pi bilan 6 ta element) |
| `PressScale` | bosilganda 0.97 ga kichrayish (`AppCard` da bor) |
| `Skeleton` | yuklanish shakli (spinner o'rniga ro'yxat va kartalarda) |
| `EmptyView` / `ErrorView` / `LoadingView` / `AsyncView` | 4 holat (bo'sh holatga `AppIcons.duo*` — `IconBadge` jadvalida bo'lishi shart, test tekshiradi) |
| `StatusChip` | holat belgisi (`AppTone`) |
| `TickCheckbox` | animatsiyali belgilash katakchasi |
| `AppSelectField` | tanlash maydoni (oddiy dropdown O'RNIGA): bosilsa pastdan tanlash oynasi |
| `showSelectSheet` + `SelectOption` | tanlash yoki amallar oynasi (`PopupMenuButton` o'rniga); 8 tadan ko'p variantda qidiruv |
| `HomeTopBar` | bosh sahifa sarlavhasi (hamma rol): burger, yordam, bildirishnomalar. Ism va ID sarlavhada yo'q — yon menyuda |
| `showSideMenu` | yon menyu (to'liq ko'k panel, foydalanuvchi namunasi): markazda avatar, ism (tasdiqlanganda muhr), yashirilgan telefon va ID, rol yozilmaydi; oq belgili bo'limlar chiziqlar bilan; pastda ixcham "Chiqish", ostida kichik versiya yozuvi |
| `AppTabBar` + `AppTabItem` | pastki menyu: iOS 26+ — tizimning o'z Liquid Glass `UITabBar`'i (belgilar Phosphor, 22 pt, bosilganda `TabFx` animatsiyasi), Android'da Material |
| `AppButton`, `AppTextField`, `PasswordField`, `PhoneField`, `OtpField` | forma |

## Animatsiya (kichik va silliq, ortiqcha emas)

- **Ekran ochilganda:** bo'limlar/kartalar `FadeSlideIn` bilan ketma-ket chiqadi.
- **Bosish:** `PressScale` (kartalarda).
- **Holat almashishi:** `AnimatedSwitcher` / `AnimatedContainer`, 200–260 ms.
- **Cheksiz animatsiya yo'q.** Faqat `Skeleton` yuklanish paytida ishlaydi. "Jonli" halqa bo'lsa, ko'pi bilan 3 marta.
- **"Harakatni kamaytirish":** hamma vidjetlar `MediaQuery.disableAnimationsOf` ni hurmat qiladi.

## Dizaynni tekshirish (ko'rinish/preview)

`test_preview/preview_harness.dart` — vidjetni haqiqiy shriftlar bilan iPhone o'lchamida PNG qiladi:

```dart
setUpAll(loadPreviewFonts);
await savePreview(tester, 'lawyers_list', const LawyersScreen(), overrides: [...]);
// → build/previews/lawyers_list.png (ochib ko'ring)
```

- **Namuna:** `test_preview/home_preview_test.dart`.
- **Ishga tushirish:** `flutter test test_preview/<fayl>.dart`.
- **Simulyatorda:** `tool/design_tour.sh integration_test/<tour>.dart` → `img-live/`.

## Ilova qulfi (2026-11-20)

Kod: mantiq — `lib/core/security/`, qulf ko'rinishlari — `lib/core/widgets/app_lock/`, sozlamalar — `features/profile` (`AppLockSection`, `AppLockPinScreen`).

- **Panel:** yon menyudagi ko'k gradient (`AppColors.menuGradient`), chap tepada xira TH qalqoni (oq 7 %, 300 pt; qisqa ekranda — SE, 8 — klaviaturaning birinchi qatoridan kamida 16 pt yuqorida tugaydigan qilib kichrayadi: `lockWatermarkWidth`, eng katta tugma bo'yicha — parda va iOS native parda ham shu qoida bilan), status bar oq. Qulf ekrani, parda, PIN-kod sahifasi — bitta panel (`PinPanel`, `LockPanelBackground`). Sarlavha status bar ostidan kamida 16 pt pastda (tepa qator bo'lsa — u o'zi oraliq).
- **Belgi (`LockMark`):** `mark_dark.png` — butun shakli oq 60 % (qulf ochilganda 100 %), qalqon tepasi va "T" doim 100 %. Joyi: qulfda 52 pt (yotqizilganda 40), pardada 56 pt (xavfsiz balandlikning 42 % ida — iOS native pardasi ham aynan shu joyda).
- **Matn:** sarlavha Onest 22 w700 (≤ 2 qator, `FitText` 0,8 gacha), xabar 1-qator w600, 2-qator 86 % oq (oxirgi 2 urinishda — qalin, 100 % oq, ⚠ belgi bilan), taymer 34/40 w700 raqamlar teng enli. 2–3 qatorli matn teng bo'linadi — oxirgi qatorda bitta so'z qolmaydi (`BalancedText`). "PIN-kod" kabi chiziqchali so'z qatorda bo'linmaydi (`keepHyphenated`). Matn kattalashuvi: sarlavha 1,6, xabar va havola 1,3, raqamlar 1,2 gacha.
- **Joylashuv:** bir oqim (sozlamadagi qadamlar) ichida sarlavha joyi eng baland matn bo'yicha (`PinPanel.headerReserve`) — belgi, nuqtalar va tugmalar qadam almashganda siljimaydi; "unutdingizmi" havolasi so'nadi (200 ms). Kiruvchi qo'ng'iroq yozuvi tugmalar o'lchamiga ta'sir qilmaydi — sarlavha bo'lagi 240 ms da pastga suriladi. Ichki ko'rinishlar (unutdingizmi, xato, chiqish, "Tayyor"): matn belgi ostidan (holat belgisi bo'lsa — belgi so'nib, uning o'rnida), tugmalar pastda.
- **Nuqtalar:** 4 × 14 pt, oraliq 20; bo'sh — 1,6 pt halqa (75 %), to'lgan — oq, xato — `AppColors.panelAlert` (och marjon; faqat nuqtalar uchun, matn emas).
- **Tugmalar:** raqam — oq 12 % doira (K = 56…80 pt, ekranga qarab), bosilganda 30 % va 0,94; biometrika va o'chirish — fonsiz 30 pt belgi (`AppIcons.faceId`, `fingerprint`, `backspace`); asosiy tugma — oq, yozuvi `brandInk`, 56 pt, burchak 18.
- **Holat belgilari:** faqat `IconBadge` — `duoCheckCircle` (Tayyor), `duoLock` (chiqish), `duoWarning` (xato), oq rangda.
- **Harakat (M1–M18, "harakatni kamaytirish"da hammasi darhol):** M1 tugma bosilishi 70/180 ms; M2 nuqta to'lishi 180 ms easeOutBack; M3 bo'shashi 120 ms; M4 o'chirish tugmasi 140 ms; M5 tekshiruv to'lqini (350 ms dan uzoq bo'lsa) 720 ms, to'xtaganda 120 ms da joyiga; M6 noto'g'ri — silkinish 460 ms; M7 asl holat 180 + 200 ms; M8 xabar 200/160 ms; M9 kutish ⇄ nuqtalar 260 ms; M10 sovuq ochilish — splash qalqonidan doira kengayadi (560 ms), qalqon 132 → 52 pt suzadi (520 ms), elementlar navbat bilan; M11 fondan qaytish — belgi pardadagi joyidan 300 ms da (iOS: native parda olinguncha 180 ms kutadi, parda 80 ms da so'nadi); M12 qulf ochilishi — belgi "muhrlanadi", panel 540 ms da so'nadi, kontent 1,02 → 1 (pastki native menyu kontent bilan birga chiqadi); M13 parda 200 ms da so'nadi; M14 PIN-kod qadamlari 560 ms (4-nuqta 200 ms to'la ko'rinib turadi); M15 "Tayyor" 520 ms; M16 klaviatura ⇄ "unutdingizmi" 220/300 ms; M17 sozlama qatorlari 280/220 ms (sahifa yopilgach); M18 panel so'nishi 300 ms (chiqishdan keyin 600 ms kutib).
- **Tebranish:** har raqam, o'chirish — `selectionClick`; noto'g'ri — `heavyImpact`; qulf ochildi, "Tayyor", qulf o'chirildi — `mediumImpact`.
- **Ko'rinish:** `flutter test test_preview/app_lock_preview_test.dart` → `build/previews/app_lock_*.png`, `security_lock_*.png`, `pin_*.png`.


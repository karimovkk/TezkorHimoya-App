# Tezkor Himoya — mobil ilova (App Store nashri)

Tezkor Himoya — O'zbekistondagi huquqiy xizmatlar platformasining mobil ilovasi: mijozlarni advokat va yuristlar bilan
bog'laydi. Bu repo — ilovaning App Store tekshiruvi uchun tayyorlangan nashri.

## Ilovada nima bor

- **Mijoz:** xizmatlar va mutaxassislar katalogi (ma'lumot), TH AI huquqiy yordamchisi, mavjud buyurtmalar (holat, chat,
  natija, baho), xavfsiz chat, audio va video qo'ng'iroq, hujjat namunalarini ko'rish, hujjat skaneri, uchrashuv
  yozuvlari, bildirishnomalar, yordam, sozlamalar (ilova qulfi, Face ID, tillar).
- **Advokat va yurist:** buyurtmalarni qabul qilish va bajarish, mijozlar, vazifalar, kalendar, fayllar, skaner,
  uchrashuvlar, TH AI, profil, ish vaqti, guvohnoma, tajriba va yutuqlar.
- Ilovada to'lov va xarid yo'q.

## Ishga tushirish

```bash
flutter pub get
dart run tool/l10n.dart      # tarjimalarni yig'ish
flutter analyze
flutter test
flutter run                  # standart backend: https://lexgo.api.cognilabs.org
```

Tillar: o'zbekcha (lotin, yangi lotin, kirill), ruscha, inglizcha. Platformalar: iOS 15+, Android (minSdk 24).

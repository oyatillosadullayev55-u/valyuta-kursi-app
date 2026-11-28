# 🇺🇿 Valyuta kursi

O'zbekiston Markaziy bankining rasmiy kurslari asosida ishlaydigan Flutter ilovasi.

## Imkoniyatlar

- Kurslar: qidiruv, saralash, filtrlash, sevimlilar, nusxalash
- Konvertor: istalgan juftlik, sevimlilarning barchasida natija
- Tarix: 7 / 30 / 90 kunlik grafik va statistika
- Narx signallari (ilova ochiq paytda tekshiriladi)
- Hamyon: umumiy qiymat, kunlik o'zgarish, ulushlar
- Kriptovalyutalar (CoinGecko)
- Oflayn rejim: avval saqlangan ma'lumot ko'rsatiladi, keyin yangilanadi
- Yorug'/tungi mavzu, urg'u ranglari, keng ekranlar uchun yon panel

## Ishga tushirish

Flutter 3.47 yoki undan yangi versiya kerak (3.47.5 da sinalgan).

```bash
flutter pub get
flutter run
```

## Tekshirish

```bash
dart format lib test
flutter analyze
flutter test
```

## Arxitektura

Kod funksiyalar (feature) bo'yicha ajratilgan, har birida qatlamlar:

```text
lib/
├── app/         MaterialApp, navigatsiya
├── core/        Xatolar, tarmoq, kesh, format, mavzu, umumiy widgetlar
└── features/
    └── <feature>/
        ├── domain/        Toza Dart: modellar va hisob-kitoblar
        ├── data/          API va lokal saqlash (repository)
        ├── application/   Riverpod holat boshqaruvi
        └── presentation/  Ekranlar
```

Funksiyalar: `rates`, `converter`, `wallet`, `alerts`, `crypto`, `settings`.

- Bog'liqlik yo'nalishi: `presentation → application → data → domain`.
- Holat va dependency injection — [Riverpod](https://riverpod.dev).
- Masofaviy ma'lumot `ResourceNotifier` orqali: kesh → tarmoq → xatoda eski
  ma'lumot saqlanadi.
- Barcha tarmoq xatolari `AppException` turlariga aylantiriladi.
- Sozlamalar, hamyon va signallar `shared_preferences` da; kalitlar oldingi
  versiya bilan mos, yangilanganda ma'lumot yo'qolmaydi.

## Release APK

Imzo kalitini yarating va `android/key.properties` faylini to'ldiring (bu fayl
va keystore git ga qo'shilmaydi):

```properties
storeFile=C:/yo'l/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

```bash
flutter build apk --release
```

`key.properties` bo'lmasa APK debug kalit bilan imzolanadi (faqat sinov uchun).
Google Play'ga chiqarishdan oldin `com.example.valyuta_kursi` identifikatorini
o'zingiznikiga almashtiring.

## Ma'lumot manbalari

- [O'zbekiston Markaziy banki](https://cbu.uz/uz/arkhiv-kursov-valyut/json/)
- [CoinGecko API](https://www.coingecko.com/en/api)

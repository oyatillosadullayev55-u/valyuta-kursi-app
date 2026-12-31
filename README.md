# Valyuta Kursi

[![GitHub Actions](https://github.com/oyatillosadullayev55-u/valyuta-kursi-app/actions/workflows/rate-checks.yml/badge.svg)](https://github.com/oyatillosadullayev55-u/valyuta-kursi-app/actions/workflows/rate-checks.yml)

Flutter ilovasi O‘zbekiston Markaziy banki kurslari bo‘yicha valyutalarni taqqoslaydi, summani boshqa valyutaga o‘giradi va hamyon qiymatini so‘mda ko‘rsatadi. Internet bo‘lmasa, oxirgi saqlangan kurslar ochiladi.

## Imkoniyatlar

- Valyutani qidiring, ro‘yxatni saralang va kerakli kurslarni sevimlilarga qo‘shing.
- Konvertorda miqdorni bir marta kiriting. Natijani tanlangan juftlik va sevimli valyutalarda ko‘ring.
- Kurs tarixini 7, 30 yoki 90 kunlik grafikda kuzating. Narx signallari ilova ochiq paytda tekshiriladi.
- Hamyondagi ulushlar va kunlik o‘zgarishlarni ko‘ring. Kriptovalyuta narxlari CoinGecko’dan olinadi.

## Konvertor qanday hisoblaydi?

[Valyuta modeli](lib/features/rates/domain/currency.dart) e’lon qilingan kursni nominalga bo‘ladi. Masalan, 100 birlik uchun 8 500 so‘m berilgan bo‘lsa, bir birlik 85 so‘m, ikki birlik 170 so‘m bo‘ladi. Bu sinov misoli.

[Konvertor](lib/features/converter/presentation/converter_page.dart) kurs sanasini mavjud bo‘lsa ko‘rsatadi. Juda kichik qiymatlar qo‘shimcha kasr xonalari yoki ilmiy yozuvda chiqadi. Hisoblab bo‘lmagan natija nol sifatida ko‘rsatilmaydi.

## Mahalliy ishga tushirish

Flutter 3.47 yoki undan yangi versiya va Dart `^3.13.0` kerak. Versiya talablari [pubspec.yaml](pubspec.yaml) faylida. Android uchun SDK va emulyator yoki USB orqali ulangan telefon tayyorlang.

```bash
git clone https://github.com/oyatillosadullayev55-u/valyuta-kursi-app.git
cd valyuta-kursi-app
flutter doctor
flutter pub get
flutter run
```

## Kod bo‘ylab yo‘l

| Qism | Vazifasi |
| --- | --- |
| [RatesRepository](lib/features/rates/data/rates_repository.dart) | API javobini tekshiradi. Takroriy valyuta kodi kelsa, oldingi keshni saqlab qoladi. |
| [RateTable](lib/features/rates/domain/rate_table.dart) | Birlik narxlaridan foydalanib so‘m orqali hisoblaydi. |
| [ResourceNotifier](lib/core/state/resource.dart) | Avval keshni ko‘rsatadi, keyin tarmoqdan yangilaydi. |
| [Formatlash](lib/core/format/formatters.dart) | Raqam, sana va kichik kurslarning ekrandagi ko‘rinishini belgilaydi. |

Holatni Riverpod boshqaradi. `lib/features` ichida kurslar, konvertor, hamyon, signallar, kripto va sozlamalar alohida joylashgan. Sozlamalar, hamyon va signallar qurilmada `shared_preferences` orqali saqlanadi.

## Test va Android APK

Loyiha papkasida quyidagi buyruqlarni bajaring.

```bash
flutter test
flutter analyze --no-fatal-infos
flutter build apk --debug
```

Lokal APK `build/app/outputs/flutter-apk/app-debug.apk` manziliga yoziladi. [GitHub Actions](https://github.com/oyatillosadullayev55-u/valyuta-kursi-app/actions/workflows/rate-checks.yml) sahifasida muvaffaqiyatli yakunlangan ishni oching. **Artifacts** bo‘limidagi `valyuta-kursi-app-debug` arxivini yuklab, ichidagi APK’ni ajrating. GitHub sinov arxivini 14 kun saqlaydi.

[Hisoblash testlari](test/rate_integrity_test.dart) nominal, noto‘g‘ri sana, takroriy kod va buzilgan keshni tekshiradi. [Ko‘rsatish testlari](test/quote_display_test.dart) juda kichik qiymatlar, nol va mavjud bo‘lmagan natijani ajratadi.

## Tarqatish uchun APK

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

## Ma’lumot manbalari

- [O'zbekiston Markaziy banki](https://cbu.uz/uz/arkhiv-kursov-valyut/json/)
- [CoinGecko API](https://www.coingecko.com/en/api)

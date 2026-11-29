import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valyuta_kursi/app/app.dart';
import 'package:valyuta_kursi/app/app_info.dart';
import 'package:valyuta_kursi/core/network/api_client.dart';
import 'package:valyuta_kursi/core/storage/preferences.dart';
import 'package:valyuta_kursi/core/widgets/charts/line_chart.dart';

import 'helpers.dart';

Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
  Future<http.Response> Function(http.Request) handler = fakeServer,
  Size size = const Size(400, 860),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final prefs = await testPrefs(stored);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiClientProvider.overrideWithValue(testApi(handler)),
        clockProvider.overrideWithValue(() => testNow),
      ],
      child: const ValyutaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  test('AppInfo.version pubspec bilan bir xil', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${AppInfo.version}+'));
  });

  testWidgets('kurslar ko\'rinadi va qidiruv ishlaydi', (tester) async {
    await pumpApp(tester);
    expect(find.text('AQSH dollari'), findsOneWidget);
    expect(find.text('Yevro'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'yevro');
    await tester.pumpAndSettle();
    expect(find.text('AQSH dollari'), findsNothing);
    expect(find.text('Yevro'), findsOneWidget);
  });

  testWidgets('yulduzcha sevimliga qo\'shadi', (tester) async {
    final prefs = await pumpApp(tester);
    await tester.tap(find.byTooltip("Sevimlilarga qo'shish").first);
    await tester.pumpAndSettle();
    expect(prefs.getStringList('fav'), hasLength(1));
  });

  testWidgets('oflaynda xato va qayta urinish', (tester) async {
    var online = false;
    await pumpApp(
      tester,
      handler: (r) async {
        if (!online) throw http.ClientException('oflayn');
        return fakeServer(r);
      },
    );
    expect(find.text('Qayta urinish'), findsOneWidget);

    online = true;
    await tester.tap(find.text('Qayta urinish'));
    await tester.pumpAndSettle();
    expect(find.text('AQSH dollari'), findsOneWidget);
  });

  testWidgets('oflaynda saqlangan kurs va ogohlantirish', (tester) async {
    await pumpApp(
      tester,
      stored: {'cache': ratesBody},
      handler: (_) async => throw http.ClientException('oflayn'),
    );
    expect(find.text('AQSH dollari'), findsOneWidget);
    expect(find.textContaining("Saqlangan ma'lumot"), findsOneWidget);
  });

  testWidgets('konvertor natijani hisoblaydi', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    await openTab(tester, 'Konvertor');
    await tester.enterText(find.byType(TextField).last, '2');
    await tester.pump();
    // Raqam sanab chiqadi, ekran o'quvchiga esa darhol yakuniy qiymat.
    expect(find.text('24 000.00 UZS'), findsNothing);
    expect(find.bySemanticsLabel('24 000.00 UZS'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('24 000.00 UZS'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets("animatsiyalar o'chirilganda natija darhol", (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await pumpApp(tester);
    await openTab(tester, 'Konvertor');
    await tester.enterText(find.byType(TextField).last, '2');
    await tester.pump();
    expect(find.text('24 000.00 UZS'), findsOneWidget);
  });

  testWidgets('hamyonga qo\'shish va o\'chirishni qaytarish', (tester) async {
    final prefs = await pumpApp(tester);
    await openTab(tester, 'Hamyon');
    await tester.tap(find.text("Valyuta qo'shish"));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saqlash'));
    await tester.pump();
    expect(find.text('Musbat miqdor kiriting'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '100');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text("1 200 000 so'm"), findsWidgets);

    await tester.tap(find.byTooltip("O'chirish"));
    await tester.pumpAndSettle();
    expect(prefs.getStringList('wallet'), isEmpty);

    await tester.tap(find.text('Qaytarish'));
    await tester.pumpAndSettle();
    expect(prefs.getStringList('wallet'), ['USD|100.0']);
  });

  testWidgets('valyuta sahifasi va signal tekshiruvi', (tester) async {
    final prefs = await pumpApp(tester);
    await tester.tap(find.text('AQSH dollari'));
    await tester.pumpAndSettle();
    expect(find.text("12 000.00 so'm"), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text("Qo'shish"),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text("Qo'shish"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Qo'shish"));
    await tester.pumpAndSettle();

    // Joriy kursning o'zi — signal sifatida qabul qilinmaydi.
    await tester.tap(find.text('Saqlash'));
    await tester.pump();
    expect(find.textContaining('yuqori kiriting'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '12500');
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(prefs.getStringList('alerts'), ['USD|12500.0|1']);
  });

  testWidgets('ishga tushgan signal xabar qiladi', (tester) async {
    await pumpApp(
      tester,
      stored: {
        'alerts': ['USD|11000.0|1'],
      },
    );
    expect(find.textContaining('USD kursi maqsadga yetdi'), findsOneWidget);
  });

  testWidgets('kripto va sozlamalar', (tester) async {
    var cryptoCalls = 0;
    final prefs = await pumpApp(
      tester,
      handler: (r) {
        if (r.url.host == 'api.coingecko.com') cryptoCalls++;
        return fakeServer(r);
      },
    );
    expect(cryptoCalls, 0, reason: "bo'lim ochilmaguncha so'ralmaydi");

    await openTab(tester, 'Kripto');
    expect(find.text('Bitcoin'), findsOneWidget);
    expect(cryptoCalls, 1);

    await openTab(tester, 'Sozlamalar');
    await tester.tap(find.text('Tun'));
    await tester.pumpAndSettle();
    expect(prefs.getInt('theme'), ThemeMode.dark.index);
  });

  testWidgets('keng ekranda yon panel', (tester) async {
    await pumpApp(tester, size: const Size(1200, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('tor ekran va katta shriftda toshib ketmaydi', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      size: const Size(320, 640),
      stored: {
        'fav': ['EUR'],
        'wallet': ['USD|123456789.0', 'EUR|5.0'],
      },
    );
    for (final tab in ['Konvertor', 'Hamyon', 'Kripto', 'Sozlamalar']) {
      await openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('grafik, valyuta tanlash va kripto oynasi', (tester) async {
    await pumpApp(
      tester,
      size: const Size(320, 640),
      handler: (r) async {
        final segments = r.url.pathSegments.where((s) => s.isNotEmpty);
        // Tarix so'rovi: .../json/USD/2026-11-22/
        final day = DateTime.tryParse(segments.last);
        if (day == null) return fakeServer(r);
        return jsonResponse(
          jsonEncode([
            currencyJson(
              'USD',
              '${12000 + day.day}',
              date: '${day.day}.${day.month}.${day.year}',
            ),
          ]),
        );
      },
    );

    await tester.tap(find.text('USD').first);
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
    await tester.tap(find.byType(LineChart));
    await tester.tap(find.text('30 kun'));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tahlil'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await openTab(tester, 'Konvertor');
    await tester.tap(find.text('Beriladi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yevro'));
    await tester.pumpAndSettle();
    expect(find.text('13 000.00 UZS'), findsOneWidget);

    await openTab(tester, 'Kripto');
    await tester.tap(find.text('Bitcoin'));
    await tester.pumpAndSettle();
    expect(find.text('Oxirgi 7 kun (soatlik)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

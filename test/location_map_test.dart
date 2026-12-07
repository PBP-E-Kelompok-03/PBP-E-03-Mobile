import 'dart:async';

import 'package:dibuang_sayang_mobile/config.dart';
import 'package:dibuang_sayang_mobile/features/location_map/location_map_page.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/external_navigation_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/location_map_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/widgets/restaurant_map_card.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:dibuang_sayang_mobile/screens/food_home_page.dart';
import 'package:dibuang_sayang_mobile/screens/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'location_map_fixtures.dart';

Future<void> mountMap(
  WidgetTester tester,
  FakeMapRequest request, {
  double textScale = 1,
  ExternalNavigationService? navigation,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        scaffoldBackgroundColor: kBackground,
        useMaterial3: true,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('Peta Restoran')),
        body: LocationMapPage(
          service: LocationMapService(request),
          // Isolate existing map regression tests from the new Food endpoint.
          boxFetcher: (_) async => [],
          navigationService:
              navigation ??
              ExternalNavigationService(launcher: (_) async => true),
          tileProvider: MemoryTileProvider(),
        ),
      ),
    ),
  );
}

FakeMapRequest withRestaurants() => FakeMapRequest(
  (_) async => {
    'restaurants': [
      restaurantJson(),
      restaurantJson({
        'id': 2,
        'nama': 'Dapur Bento',
        'lat': -6.38,
        'lng': 106.86,
        'alamat': 'Jl. Juanda No. 2',
      }),
    ],
  },
);

void main() {
  testWidgets('Loading resolves to real map markers', (tester) async {
    final pending = Completer<dynamic>();
    final request = FakeMapRequest((_) => pending.future);
    await mountMap(tester, request);
    expect(find.text('Memuat restoran…'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    pending.complete({
      'restaurants': [restaurantJson()],
    });
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byKey(const ValueKey('restaurant-marker-1')), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Error offers retry and recovers without dummy data', (
    tester,
  ) async {
    var calls = 0;
    final request = FakeMapRequest((_) async {
      if (++calls == 1) throw StateError('Offline');
      return {
        'restaurants': [restaurantJson()],
      };
    });
    await mountMap(tester, request);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('map-error')), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.text('Senopati, Jakarta Selatan'), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('Empty and invalid coordinates are reported honestly', (
    tester,
  ) async {
    final request = FakeMapRequest(
      (_) async => {
        'restaurants': [
          restaurantJson({'lat': null}),
        ],
      },
    );
    await mountMap(tester, request);
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada restoran dengan lokasi yang valid.'),
      findsOneWidget,
    );
    expect(find.textContaining('1 data restoran tidak dapat'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.byType(RestaurantMapCard), findsNothing);
  });

  testWidgets('Search filters restaurant names locally and clears selection', (
    tester,
  ) async {
    final request = withRestaurants();
    await mountMap(tester, request);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FlutterMap));
    await tester.tap(find.byKey(const ValueKey('restaurant-marker-1')));
    await tester.pumpAndSettle();
    expect(find.text('Warung Margonda'), findsOneWidget);
    expect(find.text('Jl. Margonda No. 1'), findsOneWidget);
    expect(find.text('Mulai Rp15.000'), findsOneWidget);
    expect(find.text('3 paket tersedia'), findsOneWidget);

    final search = find.byKey(const ValueKey('restaurant-search'));
    await tester.ensureVisible(search);
    await tester.enterText(search, ' BENTO ');
    await tester.pumpAndSettle();
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
      hasLength(1),
    );
    expect(find.byKey(const ValueKey('restaurant-marker-2')), findsOneWidget);
    expect(find.byType(RestaurantMapCard), findsNothing);
    await tester.enterText(search, 'tidak ada');
    await tester.pumpAndSettle();
    expect(
      find.text('Tidak ada restoran yang cocok dengan pencarian.'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
      hasLength(2),
    );
    expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Map supports pan and zoom without refetching restaurants', (
    tester,
  ) async {
    final request = withRestaurants();
    await mountMap(tester, request);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FlutterMap));
    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    final center = controller.camera.center;
    await tester.drag(find.byType(FlutterMap), const Offset(80, 20));
    await tester.pumpAndSettle();
    expect(controller.camera.center, isNot(center));
    final zoom = controller.camera.zoom;
    await tester.tap(find.byTooltip('Perbesar peta'));
    await tester.pumpAndSettle();
    expect(controller.camera.zoom, greaterThan(zoom));
    expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
  });

  testWidgets('Failed external navigation shows a message', (tester) async {
    await mountMap(
      tester,
      withRestaurants(),
      navigation: ExternalNavigationService(launcher: (_) async => false),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FlutterMap));
    await tester.tap(find.byKey(const ValueKey('restaurant-marker-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Arahkan ke Lokasi'));
    await tester.tap(find.text('Arahkan ke Lokasi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Navigasi tidak dapat dibuka. Silakan coba lagi.'),
      findsOneWidget,
    );
  });

  testWidgets('Refresh failure retains existing data and exposes retry', (
    tester,
  ) async {
    var calls = 0;
    final request = FakeMapRequest((_) async {
      if (++calls > 1) throw StateError('Offline');
      return {
        'restaurants': [restaurantJson()],
      };
    });
    await mountMap(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Perbarui restoran'));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Data sebelumnya masih ditampilkan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('Home tabs can open LocationMap and FoodHomePage', (
    tester,
  ) async {
    final request = FakeMapRequest((url) async {
      if (url.endsWith('/map/restaurants/')) {
        return {'restaurants': []};
      }
      if (url.contains('/food/api/restaurants/')) {
        return {'restaurants': []};
      }
      if (url.contains('/food/api/boxes/')) {
        return {'surprise_boxes': []};
      }
      return [];
    });
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CookieRequest>.value(value: request),
          ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    await tester.tap(find.text('Peta'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationMapPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(request.requestedUrls, contains('$baseUrl/map/restaurants/'));

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    expect(find.byType(FoodHomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final layout in [
    (size: const Size(320, 568), scale: 1.0),
    (size: const Size(320, 568), scale: 2.0),
    (size: const Size(568, 320), scale: 1.0),
  ]) {
    testWidgets(
      'Map and card fit ${layout.size} at text scale ${layout.scale}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = layout.size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);
        await mountMap(tester, withRestaurants(), textScale: layout.scale);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final search = find.byKey(const ValueKey('restaurant-search'));
        await tester.enterText(search, 'Margonda');
        tester.view.viewInsets = const FakeViewPadding(bottom: 180);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        tester.testTextInput.hide();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('restaurant-marker-1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('restaurant-marker-1')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Arahkan ke Lokasi'));
        await tester.pumpAndSettle();
        expect(find.text('Arahkan ke Lokasi').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

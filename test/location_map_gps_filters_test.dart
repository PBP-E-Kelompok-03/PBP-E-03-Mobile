import 'dart:async';

import 'package:dibuang_sayang_mobile/config.dart';
import 'package:dibuang_sayang_mobile/features/location_map/location_map_page.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/device_location_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/external_navigation_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/location_map_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/widgets/restaurant_map_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'location_map_fixtures.dart';
import 'location_map_food_fixtures.dart';
import 'location_map_location_fakes.dart';

Future<FakeMapRequest> mountGpsMap(
  WidgetTester tester,
  FakeDeviceLocationPlatform platform, {
  double textScale = 1,
}) async {
  final request = FakeMapRequest(
    (_) async => {
      'restaurants': [
        restaurantJson(),
        restaurantJson({
          'id': 2,
          'nama': 'Dapur Bento',
          'lat': -6.38,
          'lng': 106.86,
          'min_discount_price': 25000,
        }),
        restaurantJson({
          'id': 3,
          'nama': 'Warung Pickup',
          'lat': -6.361,
          'lng': 106.831,
          'min_discount_price': 10000,
          'has_stock': true,
          'is_available': false,
          'stock_status': 'unavailable',
        }),
        restaurantJson({
          'id': 4,
          'nama': 'Warung Gratis',
          'lat': -6.365,
          'lng': 106.835,
          'min_discount_price': 0,
        }),
        restaurantJson({
          'id': 5,
          'nama': 'Warung Tanpa Harga',
          'lat': -6.362,
          'lng': 106.832,
          'min_discount_price': null,
        }),
      ],
    },
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        scaffoldBackgroundColor: kBackground,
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
          // Existing GPS fixtures have matching per-box prices and pickup data.
          boxFetcher: (_) async => [
            foodBox(id: 1, restaurantId: 1, price: 15000),
            foodBox(id: 2, restaurantId: 2, price: 25000),
            foodBox(id: 3, restaurantId: 3, price: 10000),
            foodBox(id: 4, restaurantId: 4, price: 0),
          ],
          locationService: DeviceLocationService(platform: platform),
          navigationService: ExternalNavigationService(
            launcher: (_) async => true,
          ),
          tileProvider: MemoryTileProvider(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return request;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  if (key.startsWith('restaurant-marker-')) {
    // Zoom into the target before a physical tap; nearby pins may overlap.
    final marker = tester
        .widget<MarkerLayer>(find.byType(MarkerLayer))
        .markers
        .firstWhere((marker) => marker.child.key == ValueKey(key));
    tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .move(marker.point, 17);
    await tester.pumpAndSettle();
  }
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> filterSheet(
  WidgetTester tester, {
  int? radius,
  int? price,
  bool available = false,
}) async {
  await tapKey(tester, 'open-map-filters');
  if (radius != null) await tapKey(tester, 'radius-$radius');
  if (price != null) await tapKey(tester, 'price-$price');
  if (available) await tapKey(tester, 'available-only');
  await tapKey(tester, 'apply-map-filters');
}

int restaurantMarkers(WidgetTester tester) => tester
    .widget<MarkerLayer>(find.byType(MarkerLayer))
    .markers
    .where((marker) => marker.child is IconButton)
    .length;

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
  testWidgets(
    'GPS is opt-in and cancelling filter sheet never asks permission',
    (tester) async {
      final platform = FakeDeviceLocationPlatform();
      final request = await mountGpsMap(tester, platform);
      expect(platform.serviceChecks, 0);
      expect(find.byKey(const ValueKey('user-location-marker')), findsNothing);
      await tapKey(tester, 'open-map-filters');
      await tapKey(tester, 'radius-1');
      expect(platform.serviceChecks, 0);
      await tester.ensureVisible(find.byTooltip('Tutup filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tutup filter'));
      await tester.pumpAndSettle();
      expect(find.text('Terapkan Filter'), findsNothing);
      expect(platform.serviceChecks, 0);
      expect(find.byKey(const ValueKey('filter-summary')), findsNothing);
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    },
  );

  testWidgets(
    'Lokasi Saya renders user marker, recentres camera and shows distance',
    (tester) async {
      final platform = FakeDeviceLocationPlatform();
      final request = await mountGpsMap(tester, platform);
      await tapKey(tester, 'my-location');
      expect(
        find.byKey(const ValueKey('user-location-marker')),
        findsOneWidget,
      );
      var controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      expect(
        controller.camera.center.latitude,
        closeTo(platform.position.latitude, 1e-8),
      );
      expect(
        controller.camera.center.longitude,
        closeTo(platform.position.longitude, 1e-8),
      );
      await tapKey(tester, 'restaurant-marker-1');
      expect(find.text('0,00 km · jarak garis lurus'), findsOneWidget);
      platform.position = const LatLng(-6.365, 106.835);
      await tapKey(tester, 'my-location');
      controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      expect(
        controller.camera.center.latitude,
        closeTo(platform.position.latitude, 1e-8),
      );
      expect(platform.positionRequests, 2);
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    },
  );

  testWidgets(
    'Combined filters keep counts, markers and selection consistent; reset restores all',
    (tester) async {
      final platform = FakeDeviceLocationPlatform();
      final request = await mountGpsMap(tester, platform);
      await tapKey(tester, 'my-location');
      final search = find.byKey(const ValueKey('restaurant-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, ' WARUNG ');
      await tester.pumpAndSettle();
      tester.testTextInput.hide();
      FocusManager.instance.primaryFocus?.unfocus();
      await tapKey(tester, 'restaurant-marker-3');
      expect(find.text('Di luar waktu pickup'), findsOneWidget);
      await filterSheet(tester, radius: 1, price: 20000, available: true);
      expect(find.text('2 restoran ditampilkan'), findsOneWidget);
      expect(restaurantMarkers(tester), 2);
      expect(find.byType(RestaurantMapCard), findsNothing);
      expect(find.byKey(const ValueKey('selection-cleared')), findsOneWidget);
      expect(find.byKey(const ValueKey('restaurant-marker-3')), findsNothing);
      expect(find.byKey(const ValueKey('restaurant-marker-4')), findsOneWidget);
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
      await tapKey(tester, 'reset-map-filters');
      expect(tester.widget<TextField>(search).controller!.text, '');
      expect(find.text('5 restoran ditampilkan'), findsOneWidget);
      expect(restaurantMarkers(tester), 5);
      expect(find.byKey(const ValueKey('filter-summary')), findsNothing);
      expect(
        find.byKey(const ValueKey('user-location-marker')),
        findsOneWidget,
      );
      expect(platform.positionRequests, 1);
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    },
  );

  testWidgets(
    'Selecting radius explicitly activates location, and 10 km is supported',
    (tester) async {
      final platform = FakeDeviceLocationPlatform()
        ..permission = LocationPermission.denied;
      final request = await mountGpsMap(tester, platform);
      await filterSheet(tester, radius: 10);
      expect(platform.permissionRequests, 1);
      expect(find.text('Radius 10 km'), findsOneWidget);
      expect(find.byKey(const ValueKey('radius-needs-location')), findsNothing);
      expect(restaurantMarkers(tester), 5);
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
    },
  );

  for (final problem in [
    LocationProblem.denied,
    LocationProblem.deniedForever,
    LocationProblem.serviceDisabled,
    LocationProblem.timeout,
    LocationProblem.unavailable,
  ]) {
    testWidgets('GPS $problem leaves map usable and radius visibly pending', (
      tester,
    ) async {
      final platform = FakeDeviceLocationPlatform();
      switch (problem) {
        case LocationProblem.denied:
          platform.permission = LocationPermission.denied;
          platform.requestedPermission = LocationPermission.denied;
        case LocationProblem.deniedForever:
          platform.permission = LocationPermission.deniedForever;
        case LocationProblem.serviceDisabled:
          platform.enabled = false;
        case LocationProblem.timeout:
          platform.positionError = TimeoutException('No GPS fix');
        default:
          platform.positionError = StateError('No GPS fix');
      }
      final request = await mountGpsMap(tester, platform);
      await filterSheet(tester, radius: 1);
      expect(find.text(DeviceLocationFailure(problem).message), findsOneWidget);
      expect(
        find.byKey(const ValueKey('radius-needs-location')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('user-location-marker')), findsNothing);
      expect(restaurantMarkers(tester), 5);
      if (problem == LocationProblem.deniedForever ||
          problem == LocationProblem.serviceDisabled) {
        await tapKey(tester, 'location-settings');
        expect(
          problem == LocationProblem.deniedForever
              ? platform.appSettingsOpens
              : platform.locationSettingsOpens,
          1,
        );
      }
      expect(request.requestedUrls, ['$baseUrl/map/restaurants/']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Settings failures are explained and location can be retried', (
    tester,
  ) async {
    final platform = FakeDeviceLocationPlatform()
      ..enabled = false
      ..settingsResult = false;
    await mountGpsMap(tester, platform);
    await tapKey(tester, 'my-location');
    await tapKey(tester, 'location-settings');
    expect(
      find.textContaining('Pengaturan tidak dapat dibuka.'),
      findsOneWidget,
    );
    platform.enabled = true;
    await tapKey(tester, 'my-location');
    expect(find.byKey(const ValueKey('user-location-marker')), findsOneWidget);
    expect(find.byKey(const ValueKey('location-settings')), findsNothing);
  });

  testWidgets(
    'No matches still shows the real user marker and an empty result',
    (tester) async {
      final platform = FakeDeviceLocationPlatform()
        ..position = const LatLng(0, 0);
      await mountGpsMap(tester, platform);
      await filterSheet(tester, radius: 1);
      expect(find.text('0 restoran ditampilkan'), findsOneWidget);
      expect(
        find.text('Tidak ada restoran yang cocok dengan filter.'),
        findsOneWidget,
      );
      expect(restaurantMarkers(tester), 0);
      expect(
        find.byKey(const ValueKey('user-location-marker')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Disposed page ignores a pending GPS result', (tester) async {
    final pending = Completer<LatLng>();
    final platform = FakeDeviceLocationPlatform()
      ..onPosition = () => pending.future;
    await mountGpsMap(tester, platform);
    await tapKey(tester, 'my-location');
    expect(find.text('Sedang mengambil lokasi…'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    pending.complete(platform.position);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Backgrounding cancels the active flow and resume never auto-prompts',
    (tester) async {
      final pending = Completer<LatLng>();
      final platform = FakeDeviceLocationPlatform()
        ..onPosition = () => pending.future;
      await mountGpsMap(tester, platform);
      await tapKey(tester, 'my-location');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      pending.complete(platform.position);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('user-location-marker')), findsNothing);
      expect(
        find.text(
          const DeviceLocationFailure(LocationProblem.cancelled).message,
        ),
        findsOneWidget,
      );
      expect(platform.positionRequests, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final layout in [
    (size: const Size(320, 568), scale: 1.0),
    (size: const Size(320, 568), scale: 2.0),
    (size: const Size(568, 320), scale: 1.0),
  ]) {
    testWidgets(
      'GPS and filter sheet fit ${layout.size} at scale ${layout.scale}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = layout.size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await mountGpsMap(
          tester,
          FakeDeviceLocationPlatform(),
          textScale: layout.scale,
        );
        await filterSheet(tester, radius: 1, price: 20000, available: true);
        expect(find.text('2 restoran ditampilkan'), findsOneWidget);
        await tapKey(tester, 'restaurant-marker-4');
        expect(find.text('Mulai Rp0'), findsOneWidget);
        await tester.ensureVisible(find.text('Arahkan ke Lokasi'));
        await tester.pumpAndSettle();
        expect(find.text('Arahkan ke Lokasi').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

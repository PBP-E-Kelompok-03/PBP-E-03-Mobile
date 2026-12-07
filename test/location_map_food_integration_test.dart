import 'dart:async';

import 'package:dibuang_sayang_mobile/config.dart';
import 'package:dibuang_sayang_mobile/core/app_routes.dart';
import 'package:dibuang_sayang_mobile/features/location_map/location_map_page.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/device_location_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/services/location_map_service.dart';
import 'package:dibuang_sayang_mobile/features/location_map/widgets/restaurant_map_card.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:dibuang_sayang_mobile/screens/box_list.dart';
import 'package:dibuang_sayang_mobile/screens/checkout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'location_map_fixtures.dart';
import 'location_map_food_fixtures.dart';
import 'location_map_gps_filters_test.dart'
    show tapKey, filterSheet, restaurantMarkers;
import 'location_map_location_fakes.dart';

List<Map<String, dynamic>> locations() => [
  restaurantJson(),
  restaurantJson({
    'id': 2,
    'nama': 'Dapur Bento',
    'lat': -6.365,
    'lng': 106.835,
  }),
];
List<Map<String, dynamic>> catalogue() => [
  foodBoxJson(),
  foodBoxJson(id: 22, restaurantId: 2, name: 'Sushi'),
];
List<Map<String, dynamic>> foodRestaurants() => [
  {'id': 1, 'nama': 'Warung Margonda', 'alamat': 'Alamat restoran ID 1'},
  {'id': 2, 'nama': 'Dapur Bento', 'alamat': 'Alamat restoran ID 2'},
];

FakeMapRequest foodRequest({
  List<Map<String, dynamic>>? mapRows,
  List<Map<String, dynamic>>? boxes,
}) => FakeMapRequest((url) async {
  final path = Uri.parse(url).path;
  if (path == '/map/restaurants/') {
    return {'restaurants': mapRows ?? locations()};
  }
  if (path == '/food/api/boxes/') {
    return {'surprise_boxes': boxes ?? catalogue()};
  }
  if (path == '/food/api/restaurants/') {
    return {'restaurants': foodRestaurants()};
  }
  throw StateError('Unexpected GET $url');
});

int calls(FakeMapRequest request, String path) =>
    request.requestedUrls.where((url) => Uri.parse(url).path == path).length;

Future<void> mountFoodMap(
  WidgetTester tester,
  FakeMapRequest request, {
  int? target,
  double scale = 1,
  DateTime Function()? now,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CookieRequest>.value(value: request),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('Peta Restoran')),
          body: LocationMapPage(
            service: LocationMapService(request),
            locationService: DeviceLocationService(
              platform: FakeDeviceLocationPlatform(),
            ),
            tileProvider: MemoryTileProvider(),
            initialRestaurantId: target,
            now: now,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> queryMap(WidgetTester tester, String query) async {
  final field = find.byKey(const ValueKey('restaurant-search'));
  await tester.ensureVisible(field);
  await tester.enterText(field, query);
  tester.testTextInput.hide();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  testWidgets(
    'Food loads independently and typing never refetches either API',
    (tester) async {
      final pending = Completer<dynamic>();
      final request = FakeMapRequest((url) async {
        if (Uri.parse(url).path == '/map/restaurants/') {
          return {'restaurants': locations()};
        }
        return pending.future;
      });
      await mountFoodMap(tester, request);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byKey(const ValueKey('food-loading')), findsOneWidget);
      await queryMap(tester, 'Nasi');
      expect(find.text('0 restoran ditampilkan'), findsOneWidget);
      pending.complete({'surprise_boxes': catalogue()});
      await tester.pumpAndSettle();
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      for (final query in ['Nas', 'Nasi', 'nasi ', 'MARGONDA']) {
        await queryMap(tester, query);
        expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      }
      expect(calls(request, '/map/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
    },
  );

  testWidgets(
    'Combined food filters clear invalid selection and share count/markers; reset restores',
    (tester) async {
      final request = foodRequest(
        boxes: [
          foodBoxJson(name: 'Nasi murah', price: 10000, stock: 0),
          foodBoxJson(id: 12, name: 'Nasi premium', price: 45000),
          foodBoxJson(id: 22, restaurantId: 2, name: 'Nasi gratis', price: 0),
        ],
      );
      await mountFoodMap(tester, request);
      await queryMap(tester, 'Nasi');
      expect(find.text('2 restoran ditampilkan'), findsOneWidget);
      await tapKey(tester, 'restaurant-marker-1');
      await filterSheet(tester, radius: 1, price: 20000, available: true);
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      expect(restaurantMarkers(tester), 1);
      expect(find.byType(RestaurantMapCard), findsNothing);
      expect(find.byKey(const ValueKey('selection-cleared')), findsOneWidget);
      await tapKey(tester, 'restaurant-marker-2');
      expect(find.byKey(const ValueKey('matching-box-22')), findsOneWidget);
      expect(find.byKey(const ValueKey('matching-box-11')), findsNothing);
      expect(find.textContaining('Nasi gratis · Rp0'), findsOneWidget);
      await tapKey(tester, 'reset-map-filters');
      expect(find.text('2 restoran ditampilkan'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(calls(request, '/map/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
    },
  );

  testWidgets(
    'Matching food card never advertises another package minimum price',
    (tester) async {
      final request = foodRequest(
        boxes: [
          foodBoxJson(name: 'Nasi murah', price: 10000),
          foodBoxJson(id: 12, name: 'Sushi premium', price: 45000),
        ],
      );
      await mountFoodMap(tester, request);
      await queryMap(tester, 'Sushi');
      await tapKey(tester, 'restaurant-marker-1');
      expect(find.text('Mulai Rp45.000'), findsOneWidget);
      expect(find.text('Mulai Rp15.000'), findsNothing);
      expect(find.byKey(const ValueKey('matching-box-11')), findsNothing);
      expect(find.byKey(const ValueKey('matching-box-12')), findsOneWidget);
    },
  );

  testWidgets(
    'Food failure preserves restaurant search and retry fetches only food',
    (tester) async {
      var offline = true;
      final request = FakeMapRequest((url) async {
        if (Uri.parse(url).path == '/map/restaurants/') {
          return {'restaurants': locations()};
        }
        if (offline) throw StateError('Food offline');
        return {'surprise_boxes': catalogue()};
      });
      await mountFoodMap(tester, request);
      expect(find.byKey(const ValueKey('food-error')), findsOneWidget);
      await queryMap(tester, 'Margonda');
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      await queryMap(tester, 'Nasi');
      expect(find.text('0 restoran ditampilkan'), findsOneWidget);
      offline = false;
      await tapKey(tester, 'retry-map-food');
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      expect(find.byKey(const ValueKey('food-error')), findsNothing);
      expect(calls(request, '/map/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 2);
    },
  );

  testWidgets(
    'Map failure never invents locations from food and map retry preserves food',
    (tester) async {
      var offline = true;
      final request = FakeMapRequest((url) async {
        if (Uri.parse(url).path == '/map/restaurants/') {
          if (offline) throw StateError('Map offline');
          return {'restaurants': locations()};
        }
        return {'surprise_boxes': catalogue()};
      });
      await mountFoodMap(tester, request);
      expect(find.byKey(const ValueKey('map-error')), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);
      await queryMap(tester, 'Nasi');
      offline = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      expect(calls(request, '/map/restaurants/'), 2);
      expect(calls(request, '/food/api/boxes/'), 1);
    },
  );

  testWidgets(
    'Empty food list is honest and restaurant search remains available',
    (tester) async {
      await mountFoodMap(tester, foodRequest(boxes: []));
      expect(find.byKey(const ValueKey('food-error')), findsNothing);
      await queryMap(tester, 'Nasi');
      expect(
        find.text('Tidak ada restoran yang cocok dengan pencarian.'),
        findsOneWidget,
      );
      await queryMap(tester, 'Margonda');
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
    },
  );

  testWidgets(
    'Map opens existing food list by ID and returns with filters/selection intact',
    (tester) async {
      final request = foodRequest();
      await mountFoodMap(tester, request);
      await queryMap(tester, 'Nasi');
      await filterSheet(tester, price: 20000);
      await tapKey(tester, 'restaurant-marker-1');
      await tapKey(tester, 'open-restaurant-food');
      expect(find.byType(BoxListPage), findsOneWidget);
      expect(
        tester.widget<BoxListPage>(find.byType(BoxListPage)).restaurantId,
        1,
      );
      expect(find.byKey(const ValueKey('food-box-11')), findsOneWidget);
      expect(find.byKey(const ValueKey('food-box-22')), findsNothing);
      expect(calls(request, '/food/api/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1); // Shared loaded catalogue.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BoxListPage), findsNothing);
      expect(find.byType(RestaurantMapCard), findsOneWidget);
      expect(find.text('1 restoran ditampilkan'), findsOneWidget);
      expect(find.textContaining('Maks. Rp20.000'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Nasi',
      );
      expect(calls(request, '/map/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
    },
  );

  testWidgets(
    'Missing restaurant on Food route has retry and safe back navigation',
    (tester) async {
      var exists = false;
      final request = FakeMapRequest((url) async {
        switch (Uri.parse(url).path) {
          case '/map/restaurants/':
            return {'restaurants': locations()};
          case '/food/api/boxes/':
            return {'surprise_boxes': catalogue()};
          default:
            return {'restaurants': exists ? foodRestaurants() : []};
        }
      });
      await mountFoodMap(tester, request);
      await tapKey(tester, 'restaurant-marker-1');
      await tapKey(tester, 'open-restaurant-food');
      expect(
        find.text('Restoran tidak ditemukan atau sudah tidak tersedia.'),
        findsOneWidget,
      );
      exists = true;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('food-box-11')), findsOneWidget);
      expect(find.byKey(const ValueKey('food-box-22')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(RestaurantMapCard), findsOneWidget);
    },
  );

  testWidgets(
    'Scoped Food list loads by ID once and uses the existing checkout',
    (tester) async {
      final request = foodRequest();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider(create: (_) => OrderProvider()),
          ],
          child: const MaterialApp(
            onGenerateRoute: AppRoutes.onGenerateRoute,
            home: BoxListPage(restaurantId: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls(request, '/food/api/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
      expect(Uri.parse(request.requestedUrls.last).queryParameters, {
        'restaurant_id': '1',
      });
      await tester.tap(find.byKey(const ValueKey('food-box-11')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutPage), findsOneWidget);
      final checkout = tester.widget<CheckoutPage>(find.byType(CheckoutPage));
      expect(checkout.box.id, 11);
      expect(checkout.box.restaurantId, 1);
      expect(checkout.box.alamat, 'Alamat restoran ID 1');
      final route = ModalRoute.of(tester.element(find.byType(CheckoutPage)))!;
      expect(route.settings.name, AppRoutes.checkout);
      expect(route.settings.arguments, same(checkout.box));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(calls(request, '/food/api/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
    },
  );

  testWidgets(
    'Legacy unscoped BoxList keeps its order endpoint and checkout flow',
    (tester) async {
      final request = FakeMapRequest((url) async => [foodBoxJson()]);
      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: request,
          child: const MaterialApp(
            onGenerateRoute: AppRoutes.onGenerateRoute,
            home: BoxListPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(request.requestedUrls, ['$baseUrl/api/order/boxes/']);
      await tester.tap(find.byKey(const ValueKey('food-box-11')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutPage), findsOneWidget);
      final checkout = tester.widget<CheckoutPage>(find.byType(CheckoutPage));
      expect(checkout.box.id, 11);
      final route = ModalRoute.of(tester.element(find.byType(CheckoutPage)))!;
      expect(route.settings.name, AppRoutes.checkout);
      expect(route.settings.arguments, same(checkout.box));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(request.requestedUrls, ['$baseUrl/api/order/boxes/']);
    },
  );

  testWidgets(
    'Initial restaurant ID selects its marker and centres the camera',
    (tester) async {
      await mountFoodMap(tester, foodRequest(), target: 2);
      final card = tester.widget<RestaurantMapCard>(
        find.byType(RestaurantMapCard),
      );
      expect(card.restaurant.id, 2);
      final camera = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera;
      expect(camera.center.latitude, closeTo(-6.365, 1e-7));
      expect(camera.center.longitude, closeTo(106.835, 1e-7));
      expect(find.byKey(const ValueKey('user-location-marker')), findsNothing);
    },
  );

  testWidgets(
    'Missing target ID reports fallback without selecting a namesake',
    (tester) async {
      await mountFoodMap(tester, foodRequest(), target: 999);
      expect(
        find.byKey(const ValueKey('map-target-not-found')),
        findsOneWidget,
      );
      expect(find.byType(RestaurantMapCard), findsNothing);
      expect(find.text('2 restoran ditampilkan'), findsOneWidget);
    },
  );

  testWidgets(
    'Public ID-based route has a back path and handles missing data',
    (tester) async {
      final request = foodRequest(mapRows: [], boxes: []);
      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: request,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).push(LocationMapPage.routeForRestaurant(123)),
                  child: const Text('Buka Peta'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Peta'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('map-target-not-found')),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Buka Peta'), findsOneWidget);
    },
  );

  testWidgets('Pending Food response cannot update a disposed page', (
    tester,
  ) async {
    final pending = Completer<dynamic>();
    final request = FakeMapRequest(
      (url) async => Uri.parse(url).path == '/map/restaurants/'
          ? {'restaurants': locations()}
          : pending.future,
    );
    await mountFoodMap(tester, request);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    pending.complete({'surprise_boxes': catalogue()});
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Pickup boundary updates availability and clears selection without fetching',
    (tester) async {
      var now = DateTime.utc(2026, 12, 7, 5);
      final request = foodRequest(
        boxes: [
          foodBoxJson(
            overrides: {
              'pickup_end': now
                  .add(const Duration(seconds: 10))
                  .toIso8601String(),
            },
          ),
        ],
      );
      await mountFoodMap(tester, request, now: () => now);
      await queryMap(tester, 'Nasi');
      await filterSheet(tester, available: true);
      await tapKey(tester, 'restaurant-marker-1');
      expect(find.byType(RestaurantMapCard), findsOneWidget);
      now = now.add(const Duration(seconds: 11));
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(find.text('0 restoran ditampilkan'), findsOneWidget);
      expect(find.byType(RestaurantMapCard), findsNothing);
      expect(find.byKey(const ValueKey('selection-cleared')), findsOneWidget);
      expect(calls(request, '/map/restaurants/'), 1);
      expect(calls(request, '/food/api/boxes/'), 1);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    },
  );

  for (final layout in [
    (size: const Size(320, 568), scale: 1.0),
    (size: const Size(320, 568), scale: 2.0),
    (size: const Size(568, 320), scale: 1.0),
  ]) {
    testWidgets(
      'Food matching card and list fit ${layout.size} scale ${layout.scale}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = layout.size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await mountFoodMap(tester, foodRequest(), scale: layout.scale);
        await queryMap(tester, 'Nasi');
        await tapKey(tester, 'restaurant-marker-1');
        expect(find.byKey(const ValueKey('matching-box-11')), findsOneWidget);
        await tapKey(tester, 'open-restaurant-food');
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('food-box-11')),
          120,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('food-box-11')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(RestaurantMapCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

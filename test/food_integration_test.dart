import 'package:dibuang_sayang_mobile/features/location_map/location_map_page.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:dibuang_sayang_mobile/screens/food_home_page.dart';
import 'package:dibuang_sayang_mobile/screens/home.dart';
import 'package:dibuang_sayang_mobile/screens/order_list.dart';
import 'package:dibuang_sayang_mobile/screens/restaurant_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class _FakeHomeRequest extends CookieRequest {
  _FakeHomeRequest() {
    jsonData = {'username': 'dimas', 'role': 'buyer'};
  }

  @override
  Future<dynamic> get(String url) async {
    if (url.contains('/api/order/orders/')) {
      return <dynamic>[];
    }
    if (url.contains('/map/restaurants/')) {
      return {'restaurants': <dynamic>[]};
    }
    if (url.contains('/food/api/restaurants/1/')) {
      return {
        'restaurant': {
          'id': 1,
          'owner_id': 2,
          'nama': 'The Daily Knead Bakery',
          'alamat': 'Jl. Panglima Polim No. 42, Kebayoran Baru',
          'lat': -6.244,
          'lng': 106.798,
          'jam_buka': '19:30',
          'jam_tutup': '21:00',
          'image_url': '',
          'jumlah_paket': 1,
          'total_stok': 3,
          'harga_diskon_min': 35000,
          'harga_normal_min': 100000,
          'diskon_persen_max': 65,
          'rating_avg': 4.9,
          'review_count': 12,
          'surprise_boxes': [
            {
              'id': 10,
              'restaurant_id': 1,
              'restaurant_nama': 'The Daily Knead Bakery',
              'alamat': 'Jl. Panglima Polim No. 42, Kebayoran Baru',
              'nama_paket': 'Mystery Sweet Pastry Box',
              'harga_normal': 100000,
              'harga_diskon': 35000,
              'diskon_persen': 65,
              'stok': 3,
              'image_url': '',
            },
          ],
          'reviews': [
            {
              'id': 101,
              'reviewer': 'dimas',
              'rating': 5,
              'comment': 'Rotinya fresh banget!',
              'owner_reply': 'Terima kasih!',
              'created_at': '2026-12-01T12:00:00Z',
            },
          ],
        },
      };
    }
    if (url.contains('/food/api/restaurants/')) {
      return {
        'restaurants': [
          {
            'id': 1,
            'owner_id': 2,
            'nama': 'The Daily Knead Bakery',
            'alamat': 'Jl. Panglima Polim No. 42, Kebayoran Baru',
            'lat': -6.244,
            'lng': 106.798,
            'jam_buka': '19:30',
            'jam_tutup': '21:00',
            'image_url': '',
            'jumlah_paket': 1,
            'total_stok': 3,
            'harga_diskon_min': 35000,
            'harga_normal_min': 100000,
            'diskon_persen_max': 65,
            'rating_avg': 4.9,
            'review_count': 12,
          },
        ],
      };
    }
    return <String, dynamic>{};
  }
}

Future<void> _mountHomeAndOpenFood(WidgetTester tester) async {
  final request = _FakeHomeRequest();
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

  await tester.tap(find.text('Food'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'HomePage tab Food navigates to Peta via promo CTA Lihat gerai di peta',
      (tester) async {
    await _mountHomeAndOpenFood(tester);

    expect(find.byType(FoodHomePage), findsOneWidget);
    expect(find.text('The Daily Knead Bakery'), findsOneWidget);

    final mapCta = find.text('Lihat gerai di peta');
    await tester.ensureVisible(mapCta);
    await tester.tap(mapCta);
    await tester.pumpAndSettle();

    expect(find.byType(LocationMapPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Header location Jakarta & Depok navigates to tab Peta',
      (tester) async {
    await _mountHomeAndOpenFood(tester);

    final headerLocation = find.text('Jakarta & Depok');
    await tester.ensureVisible(headerLocation);
    await tester.tap(headerLocation);
    await tester.pumpAndSettle();

    expect(find.byType(LocationMapPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Account menu Pesanan Saya navigates to tab Pesanan',
      (tester) async {
    await _mountHomeAndOpenFood(tester);

    await tester.tap(find.byTooltip('Menu akun'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan Saya'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderListPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FoodHomePage -> RestaurantDetailPage -> Buka peta pops detail and opens tab Peta',
      (tester) async {
    await _mountHomeAndOpenFood(tester);

    final foodScrollable = find
        .descendant(
          of: find.byType(FoodHomePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final pilihButton = find.text('Pilih');
    await tester.scrollUntilVisible(
      pilihButton,
      150,
      scrollable: foodScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(pilihButton);
    await tester.pumpAndSettle();

    expect(find.byType(RestaurantDetailPage), findsOneWidget);
    expect(find.text('Mystery Sweet Pastry Box'), findsOneWidget);

    final detailScrollable = find
        .descendant(
          of: find.byType(RestaurantDetailPage),
          matching: find.byType(Scrollable),
        )
        .first;
    final bukaPetaButton = find.text('Buka peta');
    await tester.scrollUntilVisible(
      bukaPetaButton,
      150,
      scrollable: detailScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(bukaPetaButton);
    await tester.pumpAndSettle();

    expect(find.byType(RestaurantDetailPage), findsNothing);
    expect(find.byType(LocationMapPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

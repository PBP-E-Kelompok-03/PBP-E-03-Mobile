import 'package:dibuang_sayang_mobile/models/restaurant.dart';
import 'package:dibuang_sayang_mobile/screens/food_home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

List<Restaurant> _sampleRestaurants() => [
      Restaurant(
        id: 1,
        nama: 'The Daily Knead Bakery',
        alamat: 'Jl. Panglima Polim No. 42',
        jamBuka: '19:30',
        jamTutup: '21:00',
        jumlahPaket: 2,
        totalStok: 3,
        hargaDiskonMin: 35000,
        hargaNormalMin: 100000,
        diskonPersenMax: 65,
        ratingAvg: 4.9,
        reviewCount: 128,
      ),
      Restaurant(
        id: 2,
        nama: 'Green Sprout Deli',
        alamat: 'Jl. Senopati No. 12',
        jamBuka: '18:30',
        jamTutup: '20:00',
        jumlahPaket: 1,
        totalStok: 0,
        hargaDiskonMin: 28000,
        hargaNormalMin: 50000,
        diskonPersenMax: 44,
        ratingAvg: 4.3,
        reviewCount: 18,
      ),
    ];

Widget _wrapPage(Widget child) {
  return Provider<CookieRequest>(
    create: (_) => CookieRequest(),
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('renders promo banner totals and restaurant cards', (tester) async {
    await tester.pumpWidget(
      _wrapPage(
        FoodHomePage(
          fetcher: (request, {query, sort}) async => _sampleRestaurants(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 box tersisa hari ini'), findsOneWidget);
    expect(find.text('2 gerai\nbuka'), findsOneWidget);
    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
    expect(find.text('Rp 35.000'), findsOneWidget);
    expect(find.text('Hemat 65%'), findsOneWidget);
    expect(find.text('Sisa 3 box'), findsOneWidget);
    expect(find.text('Green Sprout Deli'), findsOneWidget);
  });

  testWidgets('filter chips filter visible restaurant cards', (tester) async {
    await tester.pumpWidget(
      _wrapPage(
        FoodHomePage(
          fetcher: (request, {query, sort}) async => _sampleRestaurants(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stok Tersedia'));
    await tester.pumpAndSettle();
    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
    expect(find.text('Green Sprout Deli'), findsNothing);

    await tester.tap(find.text('Hemat ≥ 50%'));
    await tester.pumpAndSettle();
    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
    expect(find.text('Green Sprout Deli'), findsNothing);
  });

  testWidgets('search submission forwards query to fetcher', (tester) async {
    String? capturedQuery;
    await tester.pumpWidget(
      _wrapPage(
        FoodHomePage(
          fetcher: (request, {query, sort}) async {
            capturedQuery = query;
            return _sampleRestaurants();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Bakery');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(capturedQuery, 'Bakery');
  });

  testWidgets('tapping map CTA and Pilih triggers callbacks', (tester) async {
    var mapOpened = false;
    Restaurant? selected;

    await tester.pumpWidget(
      _wrapPage(
        FoodHomePage(
          onOpenMap: () => mapOpened = true,
          onSelectRestaurant: (resto) => selected = resto,
          fetcher: (request, {query, sort}) async => _sampleRestaurants(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lihat gerai di peta'));
    await tester.pumpAndSettle();
    expect(mapOpened, isTrue);

    final pilihFinder = find.text('Pilih').first;
    final verticalScrollable = find
        .descendant(
          of: find.byType(FoodHomePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      pilihFinder,
      150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(pilihFinder);
    await tester.pumpAndSettle();
    expect(selected?.id, 1);
  });

  testWidgets('error state renders retry button and recovers', (tester) async {
    var shouldFail = true;
    await tester.pumpWidget(
      _wrapPage(
        FoodHomePage(
          fetcher: (request, {query, sort}) async {
            if (shouldFail) throw Exception('Koneksi gagal');
            return _sampleRestaurants();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Koneksi gagal'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
  });
}

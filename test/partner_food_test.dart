import 'package:dibuang_sayang_mobile/models/box.dart';
import 'package:dibuang_sayang_mobile/models/restaurant.dart';
import 'package:dibuang_sayang_mobile/screens/food_home_page.dart';
import 'package:dibuang_sayang_mobile/screens/my_restaurants_page.dart';
import 'package:dibuang_sayang_mobile/screens/restaurant_form_page.dart';
import 'package:dibuang_sayang_mobile/screens/surprise_box_form_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

Restaurant _partnerRestaurant() => Restaurant(
      id: 1,
      ownerId: 9,
      nama: 'The Daily Knead Bakery',
      alamat: 'Jl. Panglima Polim No. 42',
      lat: -6.244,
      lng: 106.798,
      jamBuka: '08:00',
      jamTutup: '21:00',
      jumlahPaket: 1,
      totalStok: 4,
      hargaDiskonMin: 20000,
      hargaNormalMin: 50000,
      diskonPersenMax: 60,
      surpriseBoxes: [
        Box(
          id: 10,
          restaurantId: 1,
          namaPaket: 'Mystery Pastry Box',
          restoran: 'The Daily Knead Bakery',
          alamat: 'Jl. Panglima Polim No. 42',
          hargaNormal: 50000,
          hargaDiskon: 20000,
          diskonPersen: 60,
          stok: 4,
        ),
      ],
    );

Widget _wrapWithRole(Widget child, {String role = 'partner'}) {
  final req = CookieRequest()..jsonData = {'username': 'mitra1', 'role': role};
  return Provider<CookieRequest>.value(
    value: req,
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets(
      'FoodHomePage shows partner banner for partner role and hides for buyer',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithRole(
        Scaffold(
          body: FoodHomePage(
            fetcher: (request, {query, sort}) async => [_partnerRestaurant()],
          ),
        ),
        role: 'partner',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Mitra Restoran'), findsOneWidget);
    expect(find.text('Kelola Restoran'), findsOneWidget);

    await tester.pumpWidget(
      _wrapWithRole(
        Scaffold(
          body: FoodHomePage(
            fetcher: (request, {query, sort}) async => [_partnerRestaurant()],
          ),
        ),
        role: 'buyer',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Mitra Restoran'), findsNothing);
    expect(find.text('Kelola Restoran'), findsNothing);
  });

  testWidgets(
      'MyRestaurantsPage renders owned restaurants and supports box/restaurant deletion',
      (tester) async {
    int? deletedBoxId;
    int? deletedRestaurantId;
    var callCount = 0;

    await tester.pumpWidget(
      _wrapWithRole(
        MyRestaurantsPage(
          fetcher: (request) async {
            callCount++;
            if (callCount == 1) return [_partnerRestaurant()];
            if (callCount == 2) {
              return [
                Restaurant(
                  id: 1,
                  nama: 'The Daily Knead Bakery',
                  alamat: 'Jl. Panglima Polim No. 42',
                  jamBuka: '08:00',
                  jamTutup: '21:00',
                  surpriseBoxes: const [],
                ),
              ];
            }
            return const [];
          },
          deleteBoxAction: (request, id) async {
            deletedBoxId = id;
            return {'status': true, 'message': 'Paket dihapus'};
          },
          deleteRestaurantAction: (request, id) async {
            deletedRestaurantId = id;
            return {'status': true, 'message': 'Restoran dihapus'};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
    expect(find.text('Mystery Pastry Box'), findsOneWidget);
    expect(find.text('1 restoran aktif • 4 box tersedia'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(deletedBoxId, 10);
    expect(find.text('Belum ada paket aktif di restoran ini.'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus restoran'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(deletedRestaurantId, 1);
    expect(find.text('Belum ada restoran milikmu.'), findsOneWidget);
  });

  testWidgets('MyRestaurantsPage error state shows retry and recovers',
      (tester) async {
    var shouldFail = true;
    await tester.pumpWidget(
      _wrapWithRole(
        MyRestaurantsPage(
          fetcher: (request) async {
            if (shouldFail) throw Exception('Gagal memuat restoran');
            return [_partnerRestaurant()];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat restoran'), findsOneWidget);
    shouldFail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
  });

  testWidgets('RestaurantFormPage validates required fields and submits edit',
      (tester) async {
    Map<String, dynamic>? savedPayload;
    int? savedRestoId;
    var poppedResult = false;

    await tester.pumpWidget(
      _wrapWithRole(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  final res = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RestaurantFormPage(
                        restaurant: _partnerRestaurant(),
                        onSave: (req, payload, restoId) async {
                          savedPayload = payload;
                          savedRestoId = restoId;
                          return {'status': true, 'message': 'Tersimpan'};
                        },
                      ),
                    ),
                  );
                  poppedResult = res == true;
                },
                child: const Text('Open Form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Restoran'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'The Daily Knead Bakery'),
        'Bakery Baru');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Simpan Perubahan'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(savedRestoId, 1);
    expect(savedPayload?['nama'], 'Bakery Baru');
    expect(poppedResult, isTrue);
  });

  testWidgets(
      'SurpriseBoxFormPage validates discount <= normal and submits payload',
      (tester) async {
    Map<String, dynamic>? savedPayload;
    var poppedResult = false;

    await tester.pumpWidget(
      _wrapWithRole(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  final res = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SurpriseBoxFormPage(
                        restaurant: _partnerRestaurant(),
                        onSave: (req, restoId, payload, boxId) async {
                          savedPayload = payload;
                          return {'status': true, 'message': 'Paket dibuat'};
                        },
                      ),
                    ),
                  );
                  poppedResult = res == true;
                },
                child: const Text('Open Box Form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Box Form'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Paket Surprise Box'),
      'Roti Sore',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga Normal (Rp)'),
      '50000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga Diskon (Rp)'),
      '60000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Stok Box'),
      '5',
    );
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Tambah Paket'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah Paket'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak boleh > harga normal'), findsOneWidget);
    expect(savedPayload, isNull);

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'Harga Diskon (Rp)'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga Diskon (Rp)'),
      '20000',
    );
    await tester.pumpAndSettle();
    expect(find.text('Hemat 60%'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Tambah Paket'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah Paket'));
    await tester.pumpAndSettle();

    expect(savedPayload?['nama_paket'], 'Roti Sore');
    expect(savedPayload?['harga_normal'], 50000.0);
    expect(savedPayload?['harga_diskon'], 20000.0);
    expect(savedPayload?['stok'], 5);
    expect(poppedResult, isTrue);
  });
}

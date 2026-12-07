import 'dart:async';

import 'package:dibuang_sayang_mobile/models/box.dart';
import 'package:dibuang_sayang_mobile/models/restaurant.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:dibuang_sayang_mobile/screens/order_detail.dart';
import 'package:dibuang_sayang_mobile/screens/restaurant_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

Restaurant _sampleDetail() => Restaurant(
      id: 1,
      nama: 'The Daily Knead Bakery',
      alamat: 'Jl. Panglima Polim No. 42, Kebayoran Baru',
      jamBuka: '19:30',
      jamTutup: '21:00',
      jumlahPaket: 3,
      totalStok: 3,
      hargaDiskonMin: 30000,
      hargaNormalMin: 75000,
      diskonPersenMax: 65,
      ratingAvg: 4.9,
      reviewCount: 128,
      surpriseBoxes: [
        Box(
          id: 10,
          restaurantId: 1,
          namaPaket: 'Mystery Sweet Pastry Box',
          restoran: 'The Daily Knead Bakery',
          alamat: 'Jl. Panglima Polim No. 42, Kebayoran Baru',
          hargaNormal: 100000,
          hargaDiskon: 35000,
          diskonPersen: 65,
          stok: 2,
        ),
        Box(
          id: 11,
          restaurantId: 1,
          namaPaket: 'Artisan Savory Box',
          restoran: 'The Daily Knead Bakery',
          alamat: 'Jl. Panglima Polim No. 42, Kebayoran Baru',
          hargaNormal: 100000,
          hargaDiskon: 38000,
          diskonPersen: 62,
          stok: 5,
        ),
        Box(
          id: 12,
          restaurantId: 1,
          namaPaket: 'Sold Out Bundle',
          restoran: 'The Daily Knead Bakery',
          alamat: 'Jl. Panglima Polim No. 42, Kebayoran Baru',
          hargaNormal: 75000,
          hargaDiskon: 30000,
          diskonPersen: 60,
          stok: 0,
        ),
      ],
      reviews: [
        RestaurantReview(
          id: 101,
          reviewer: 'Dimas Kurniawan',
          rating: 5,
          comment: 'Rotinya renyah, diskon 65% worth it banget!',
          ownerReply: 'Terima kasih sudah ikut menyelamatkan makanan!',
          createdAt: DateTime(2026, 12, 4),
        ),
      ],
    );

Widget _wrapDetailPage(
  Widget child, {
  CookieRequest? request,
  OrderProvider? orderProvider,
}) {
  final req = request ??
      (CookieRequest()
        ..jsonData = {'username': 'dimas', 'role': 'buyer'});
  return MultiProvider(
    providers: [
      Provider<CookieRequest>.value(value: req),
      ChangeNotifierProvider<OrderProvider>(
        create: (_) => orderProvider ?? OrderProvider(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('renders restaurant info, boxes, and customer reviews',
      (tester) async {
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('3 paket tersisa'), findsOneWidget);
    expect(find.text('Ambil 19:30 - 21:00 WIB'), findsOneWidget);
    expect(find.text('3 varian'), findsOneWidget);
    expect(find.text('Mystery Sweet Pastry Box'), findsOneWidget);
    expect(find.text('Hemat 65%'), findsOneWidget);
    expect(find.text('Sisa 2 box'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Dimas Kurniawan'), 250);
    await tester.pumpAndSettle();
    expect(find.text('Dimas Kurniawan'), findsOneWidget);
    expect(
      find.text('Balasan mitra: Terima kasih sudah ikut menyelamatkan makanan!'),
      findsOneWidget,
    );
  });

  testWidgets('selects package, enforces stock/max cap, and updates totals',
      (tester) async {
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Box 1 (stok 2) selected by default with qty 1
    expect(find.text('Rp 35.000'), findsWidgets);
    await tester.scrollUntilVisible(
        find.text('Subtotal (1x Mystery Sweet Pastry Box)'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (1x Mystery Sweet Pastry Box)'), findsOneWidget);

    // Increment to 2 (max for stok 2); second increment should not go to 3
    await tester.ensureVisible(find.byTooltip('Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Subtotal (2x Mystery Sweet Pastry Box)'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (2x Mystery Sweet Pastry Box)'), findsOneWidget);
    expect(find.text('Rp 70.000'), findsWidgets);
    expect(find.text('Rp 130.000'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah'));
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (2x Mystery Sweet Pastry Box)'), findsOneWidget);

    // Switch to Box 2 (stok 5 -> capped at 3)
    await tester.ensureVisible(find.text('+ Tambah').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Tambah').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Subtotal (1x Artisan Savory Box)'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (1x Artisan Savory Box)'), findsOneWidget);
    expect(find.text('Rp 38.000'), findsWidgets);

    await tester.ensureVisible(find.byTooltip('Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah'));
    await tester.tap(find.byTooltip('Tambah'));
    await tester.tap(find.byTooltip('Tambah')); // 4th tap capped at 3
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Subtotal (3x Artisan Savory Box)'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (3x Artisan Savory Box)'), findsOneWidget);
    expect(find.text('Rp 114.000'), findsWidgets);
    expect(find.text('Rp 186.000'), findsOneWidget);
  });

  testWidgets('tapping Buka peta invokes onOpenMap callback', (tester) async {
    var mapOpened = false;
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          onOpenMap: () => mapOpened = true,
          detailFetcher: (request, id) async => _sampleDetail(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka peta'));
    await tester.pumpAndSettle();
    expect(mapOpened, isTrue);
  });

  testWidgets('submitting reservation navigates to OrderDetailPage on success',
      (tester) async {
    int? submittedBoxId;
    int? submittedQty;
    final orderProvider = OrderProvider();

    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
          orderSubmitter: (request, boxId, jumlah) async {
            submittedBoxId = boxId;
            submittedQty = jumlah;
            return {
              'id': 77,
              'nama_paket': 'Mystery Sweet Pastry Box',
              'restoran': 'The Daily Knead Bakery',
              'alamat': 'Jl. Panglima Polim No. 42, Kebayoran Baru',
              'pembeli': 'dimas',
              'jumlah': jumlah,
              'total': '35000.00',
              'status': 'pending',
              'kode_pickup': 'DS-77ABC',
              'kedaluwarsa_pada': '2026-12-06T12:00:00Z',
            };
          },
        ),
        orderProvider: orderProvider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Konfirmasi reservasi'));
    await tester.pumpAndSettle();

    expect(submittedBoxId, 10);
    expect(submittedQty, 1);
    expect(orderProvider.byId(77), isNotNull);
    expect(find.byType(OrderDetailPage), findsOneWidget);
    expect(find.text('DS-77ABC'), findsOneWidget);
  });

  testWidgets('failed reservation shows snackbar and stays on detail page',
      (tester) async {
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
          orderSubmitter: (request, boxId, jumlah) async => {
            'error': 'Stok tidak mencukupi.',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Konfirmasi reservasi'));
    await tester.pumpAndSettle();

    expect(find.text('Stok tidak mencukupi.'), findsOneWidget);
    expect(find.byType(RestaurantDetailPage), findsOneWidget);
  });

  testWidgets('error state without initialRestaurant shows retry and recovers',
      (tester) async {
    var shouldFail = true;
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async {
            if (shouldFail) throw Exception('Gagal memuat detail');
            return _sampleDetail();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat detail'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('The Daily Knead Bakery'), findsOneWidget);
  });

  testWidgets('initialRestaurant shows loading packages instead of empty flash',
      (tester) async {
    final completer = Completer<Restaurant>();
    final initialSummary = Restaurant(
      id: 1,
      nama: 'The Daily Knead Bakery',
      alamat: 'Jl. Panglima Polim No. 42, Kebayoran Baru',
      totalStok: 3,
      jumlahPaket: 2,
    );

    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          initialRestaurant: initialSummary,
          detailFetcher: (request, id) => completer.future,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Memuat daftar paket...'), findsOneWidget);
    expect(
      find.text('Belum ada paket Surprise Box aktif di restoran ini.'),
      findsNothing,
    );

    completer.complete(_sampleDetail());
    await tester.pumpAndSettle();

    expect(find.text('Mystery Sweet Pastry Box'), findsOneWidget);
  });

  testWidgets('partner role displays Mode Mitra and disables submission',
      (tester) async {
    var submitted = false;
    final partnerReq = CookieRequest()
      ..jsonData = {'username': 'mitra1', 'role': 'partner'};

    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
          orderSubmitter: (request, boxId, jumlah) async {
            submitted = true;
            return {'id': 1};
          },
        ),
        request: partnerReq,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Mitra'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Mode Mitra'),
    );
    expect(button.onPressed, isNull);
    expect(submitted, isFalse);
  });

  testWidgets('decrementing quantity from 1 deselects active package',
      (tester) async {
    await tester.pumpWidget(
      _wrapDetailPage(
        RestaurantDetailPage(
          restaurantId: 1,
          detailFetcher: (request, id) async => _sampleDetail(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kurangi'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih paket untuk reservasi'), findsOneWidget);
  });
}

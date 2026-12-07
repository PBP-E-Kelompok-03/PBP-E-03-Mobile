import 'dart:convert';

import 'package:dibuang_sayang_mobile/config.dart';
import 'package:dibuang_sayang_mobile/models/box.dart';
import 'package:dibuang_sayang_mobile/models/restaurant.dart';
import 'package:dibuang_sayang_mobile/widgets/food_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rupiahFormatted', () {
    test('formats numbers with Indonesian thousand separators', () {
      expect(rupiahFormatted(0), 'Rp 0');
      expect(rupiahFormatted(500), 'Rp 500');
      expect(rupiahFormatted(35000), 'Rp 35.000');
      expect(rupiahFormatted(1250000), 'Rp 1.250.000');
    });
  });

  group('Box.fromJson', () {
    test('parses /api/order/boxes/ payload safely', () {
      final box = Box.fromJson({
        'id': 1,
        'nama_paket': 'Mystery Sweet Pastry Box',
        'restoran': 'The Daily Knead Bakery',
        'alamat': 'Jl. Panglima Polim No. 42',
        'harga_normal': '100000.00',
        'harga_diskon': '35000.00',
        'stok': 3,
      });

      expect(box.id, 1);
      expect(box.restoran, 'The Daily Knead Bakery');
      expect(box.diskonPersen, 65);
      expect(box.restaurantId, isNull);
      expect(box.imageUrl, isNull);
    });

    test('parses /food/api/ payload with restaurant_nama and image_url', () {
      final box = Box.fromJson({
        'id': 2,
        'restaurant_id': 10,
        'restaurant_nama': 'Gochisou Bento',
        'alamat': 'Jl. Senopati No. 5',
        'nama_paket': 'Bento Hemat',
        'harga_normal': 85000,
        'harga_diskon': 32000,
        'diskon_persen': 62,
        'stok': 2,
        'image_url': 'https://example.com/bento.jpg',
      });

      expect(box.restaurantId, 10);
      expect(box.restoran, 'Gochisou Bento');
      expect(box.diskonPersen, 62);
      expect(box.imageUrl, 'https://example.com/bento.jpg');
    });
  });

  group('Restaurant.fromJson', () {
    test('parses summary, boxes, reviews, and jamAmbilLabel', () {
      final resto = Restaurant.fromJson({
        'id': 5,
        'owner_id': 2,
        'nama': 'The Daily Knead Bakery',
        'alamat': 'Jl. Panglima Polim No. 42',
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
        'review_count': 128,
        'surprise_boxes': [
          {
            'id': 11,
            'restaurant_id': 5,
            'restaurant_nama': 'The Daily Knead Bakery',
            'alamat': 'Jl. Panglima Polim No. 42',
            'nama_paket': 'Pastry Box',
            'harga_normal': 100000,
            'harga_diskon': 35000,
            'diskon_persen': 65,
            'stok': 3,
          }
        ],
        'reviews': [
          {
            'id': 99,
            'reviewer': 'dimas',
            'rating': 5,
            'comment': 'Rotinya renyah!',
            'owner_reply': 'Terima kasih!',
            'created_at': '2026-12-01T12:00:00Z',
          }
        ],
      });

      expect(resto.id, 5);
      expect(resto.imageUrl, isNull);
      expect(resto.jamAmbilLabel, 'Ambil 19:30 - 21:00 WIB');
      expect(resto.surpriseBoxes.length, 1);
      expect(resto.reviews.length, 1);
      expect(resto.reviews.first.reviewer, 'dimas');
      expect(resto.reviews.first.createdAt, isNotNull);

      final flexibleResto = Restaurant.fromJson({
        'id': 6,
        'nama': 'Warung Malam',
        'alamat': 'Jl. Blok M',
      });
      expect(flexibleResto.jamAmbilLabel, 'Jadwal ambil fleksibel');
    });
  });

  group('tryDecodeBase64Image', () {
    test('handles valid data URI, malformed base64, HTTP URL, and null', () {
      final validBytes = base64Encode([137, 80, 78, 71]);
      final decoded = tryDecodeBase64Image('data:image/png;base64,$validBytes');
      expect(decoded, isNotNull);
      expect(decoded, [137, 80, 78, 71]);

      expect(tryDecodeBase64Image('data:image/png;base64,!!!not_base64!!!'), isNull);
      expect(tryDecodeBase64Image('https://example.com/photo.jpg'), isNull);
      expect(tryDecodeBase64Image(null), isNull);
    });
  });

  group('resolveNetworkImageUrl', () {
    test('routes external URLs through Django proxy only on web', () {
      const external = 'https://i.pinimg.com/736x/sample.jpg';
      expect(resolveNetworkImageUrl(external, isWeb: false), external);

      final proxied = resolveNetworkImageUrl(external, isWeb: true);
      expect(proxied, startsWith('$baseUrl/food/api/proxy-image/?url='));
      expect(Uri.parse(proxied).queryParameters['url'], external);

      const sameOrigin = '$baseUrl/static/images/logo.png';
      expect(resolveNetworkImageUrl(sameOrigin, isWeb: true), sameOrigin);
    });
  });
}

import 'dart:async';

import 'package:dibuang_sayang_mobile/config.dart';
import 'package:dibuang_sayang_mobile/models/box.dart';
import 'package:dibuang_sayang_mobile/services/food_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'location_map_fixtures.dart';
import 'location_map_food_fixtures.dart';

void main() {
  test(
    'Food API is read through the shared CookieRequest and existing Box',
    () async {
      final request = FakeMapRequest(
        (_) async => {
          'surprise_boxes': [foodBoxJson()],
        },
      );
      final boxes = await FoodService.fetchBoxes(request);
      expect(request.requestedUrls, ['$baseUrl/food/api/boxes/']);
      expect(boxes.single, isA<Box>());
      expect(boxes.single.restaurantId, 1);
      expect(boxes.single.pickupWindowKnown, isTrue);
    },
  );

  test('Restaurant ID is sent and also enforced locally', () async {
    final request = FakeMapRequest(
      (_) async => {
        'surprise_boxes': [foodBoxJson(), foodBoxJson(id: 12, restaurantId: 2)],
      },
    );
    final boxes = await FoodService.fetchBoxes(request, restaurantId: 2);
    expect(Uri.parse(request.requestedUrls.single).queryParameters, {
      'restaurant_id': '2',
    });
    expect(boxes.single.id, 12);
  });

  test('Empty response is a valid empty catalogue', () async {
    final request = FakeMapRequest((_) async => {'surprise_boxes': []});
    expect(await FoodService.fetchBoxes(request), isEmpty);
  });

  test('Invalid envelopes and malformed rows fail explicitly', () async {
    for (final payload in [
      [],
      {'error': 'Unavailable'},
      {
        'surprise_boxes': [null],
      },
      {
        'surprise_boxes': [
          foodBoxJson(overrides: {'harga_diskon': null}),
        ],
      },
      {
        'surprise_boxes': [
          foodBoxJson(overrides: {'harga_diskon': 'NaN'}),
        ],
      },
      {
        'surprise_boxes': [
          foodBoxJson(overrides: {'restaurant_id': null}),
        ],
      },
      {
        'surprise_boxes': [
          foodBoxJson(overrides: {'stok': -1}),
        ],
      },
      {
        'surprise_boxes': [foodBoxJson(), foodBoxJson()],
      },
    ]) {
      final request = FakeMapRequest((_) async => payload);
      await expectLater(
        FoodService.fetchBoxes(request),
        throwsA(isA<Exception>()),
      );
    }
  });

  test(
    'Network failure and timeouts propagate for partial-failure UI',
    () async {
      final request = FakeMapRequest((_) async => throw Exception('Offline'));
      await expectLater(FoodService.fetchBoxes(request), throwsException);
      final pending = Completer<dynamic>();
      final hanging = FakeMapRequest((_) => pending.future);
      await expectLater(
        FoodService.fetchBoxes(
          hanging,
          timeout: const Duration(milliseconds: 1),
        ),
        throwsA(isA<TimeoutException>()),
      );
      pending.complete({'surprise_boxes': []});
    },
  );

  test(
    'Zero prices survive parsing and missing pickup information stays unknown',
    () async {
      final row = foodBoxJson(price: 0)..remove('pickup_start');
      final request = FakeMapRequest(
        (_) async => {
          'surprise_boxes': [row],
        },
      );
      final box = (await FoodService.fetchBoxes(request)).single;
      expect(box.hargaDiskon, 0);
      expect(box.isAvailableAt(DateTime.now()), isNull);
      final addressed = box.withRestaurantAddress('Alamat dari ID restoran');
      expect(addressed.id, box.id);
      expect(addressed.restaurantId, box.restaurantId);
      expect(addressed.pickupWindowKnown, isFalse);
      expect(addressed.alamat, 'Alamat dari ID restoran');
    },
  );
}

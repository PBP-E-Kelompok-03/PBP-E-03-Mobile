import 'package:flutter_test/flutter_test.dart';
import 'package:dibuang_sayang_mobile/models/review.dart';
import 'package:dibuang_sayang_mobile/models/restaurant.dart';

void main() {
  // Data contoh dari API Django.
  Map<String, dynamic> reviewJson() {
    return {
      'id': 7,
      'order_id': 7,
      'reviewer': 'user1_test',
      'rating': 5,
      'comment': 'Makanan masih fresh',
      'tags': ['Roti segar', 'Porsi banyak', 'Worth it'],
      'owner_reply': '',
      'created_at': '2026-12-07T13:24:11Z',
      'restaurant_id': 55,
      'restaurant_name': 'Kios Mentari',
      'can_manage': true,
      'can_reply': false,
    };
  }

  group('Review Model Test', () {
    // Menguji parsing data ulasan.
    test('Berhasil membaca JSON review dari Django', () {
      final review = Review.fromJson(reviewJson());

      expect(review.id, 7);
      expect(review.orderId, 7);
      expect(review.reviewer, 'user1_test');
      expect(review.rating, 5);
      expect(review.comment, 'Makanan masih fresh');
      expect(review.restaurantId, 55);
      expect(review.restaurantName, 'Kios Mentari');
      expect(review.createdAt, DateTime.parse('2026-12-07T13:24:11Z'));
    });

    // Menguji parsing tags.
    test('Berhasil membaca tags ulasan', () {
      final review = Review.fromJson(reviewJson());

      expect(review.tags.length, 3);
      expect(review.tags, ['Roti segar', 'Porsi banyak', 'Worth it']);
    });

    test('Ulasan dapat memiliki lima tags', () {
      final json = reviewJson();
      json['tags'] = [
        'Roti segar',
        'Porsi banyak',
        'Staf ramah',
        'Tepat waktu',
        'Worth it',
      ];

      final review = Review.fromJson(json);

      expect(review.tags.length, 5);
    });

    test('Ulasan tanpa tags tetap dapat dibaca', () {
      final json = reviewJson();
      json['tags'] = [];

      final review = Review.fromJson(json);

      expect(review.tags, isEmpty);
    });

    test('JSON tanpa field tags menghasilkan list kosong', () {
      final json = reviewJson();
      json.remove('tags');

      final review = Review.fromJson(json);

      expect(review.tags, isEmpty);
    });

    test('Tags bernilai null menghasilkan list kosong', () {
      final json = reviewJson();
      json['tags'] = null;

      final review = Review.fromJson(json);

      expect(review.tags, isEmpty);
    });

    // Menguji data rating.
    test('Rating satu sampai lima dapat dibaca', () {
      for (int rating = 1; rating <= 5; rating++) {
        final json = reviewJson();
        json['rating'] = rating;

        final review = Review.fromJson(json);

        expect(review.rating, rating);
      }
    });

    // Menguji status balasan mitra.
    test('Ulasan belum memiliki balasan', () {
      final review = Review.fromJson(reviewJson());

      expect(review.hasReply, isFalse);
    });

    test('Balasan null dianggap belum dibalas', () {
      final json = reviewJson();
      json['owner_reply'] = null;

      final review = Review.fromJson(json);

      expect(review.hasReply, isFalse);
    });

    test('Balasan berupa spasi dianggap kosong', () {
      final json = reviewJson();
      json['owner_reply'] = '   ';

      final review = Review.fromJson(json);

      expect(review.hasReply, isFalse);
    });

    test('Ulasan berhasil membaca balasan mitra', () {
      final json = reviewJson();
      json['owner_reply'] = 'Terima kasih sudah memesan.';

      final review = Review.fromJson(json);

      expect(review.hasReply, isTrue);
      expect(review.ownerReply, 'Terima kasih sudah memesan.');
    });

    // Menguji informasi hak akses dari API.
    test('Membaca hak edit dan hapus pembeli', () {
      final review = Review.fromJson(reviewJson());

      expect(review.canManage, isTrue);
      expect(review.canReply, isFalse);
    });

    test('Membaca hak balas ulasan mitra', () {
      final json = reviewJson();
      json['can_manage'] = false;
      json['can_reply'] = true;

      final review = Review.fromJson(json);

      expect(review.canManage, isFalse);
      expect(review.canReply, isTrue);
    });

    test('Membaca status ulasan yang sudah dikunci', () {
      final json = reviewJson();
      json['owner_reply'] = 'Terima kasih.';
      json['can_manage'] = false;
      json['can_reply'] = false;

      final review = Review.fromJson(json);

      expect(review.hasReply, isTrue);
      expect(review.canManage, isFalse);
      expect(review.canReply, isFalse);
    });

    // Menguji data setelah edit.
    test('Membaca perubahan rating dan komentar', () {
      final json = reviewJson();
      json['rating'] = 4;
      json['comment'] = 'Makanan enak dan masih segar';

      final review = Review.fromJson(json);

      expect(review.rating, 4);
      expect(review.comment, 'Makanan enak dan masih segar');
    });

    test('Membaca perubahan tags setelah edit', () {
      final json = reviewJson();
      json['tags'] = ['Staf ramah', 'Tepat waktu'];

      final review = Review.fromJson(json);

      expect(review.tags, ['Staf ramah', 'Tepat waktu']);
    });
  });

  group('Restaurant Review Integration Test', () {
    // Data ulasan pada detail restoran.
    Map<String, dynamic> restaurantReviewJson() {
      return {
        'id': 7,
        'reviewer': 'user1_test',
        'rating': 5,
        'comment': 'Makanan masih fresh',
        'tags': ['Roti segar', 'Porsi banyak', 'Worth it'],
        'owner_reply': '',
        'created_at': '2026-12-07T13:24:11Z',
      };
    }

    test('Detail restoran berhasil membaca ulasan', () {
      final review = RestaurantReview.fromJson(restaurantReviewJson());

      expect(review.id, 7);
      expect(review.reviewer, 'user1_test');
      expect(review.rating, 5);
      expect(review.comment, 'Makanan masih fresh');
    });

    test('Detail restoran berhasil membaca tags', () {
      final review = RestaurantReview.fromJson(restaurantReviewJson());

      expect(review.tags, ['Roti segar', 'Porsi banyak', 'Worth it']);
    });

    test('Ulasan lama tanpa tags tetap dapat dibaca', () {
      final json = restaurantReviewJson();
      json.remove('tags');

      final review = RestaurantReview.fromJson(json);

      expect(review.tags, isEmpty);
    });

    test('Detail restoran berhasil membaca balasan mitra', () {
      final json = restaurantReviewJson();
      json['owner_reply'] = 'Terima kasih sudah memesan.';

      final review = RestaurantReview.fromJson(json);

      expect(review.ownerReply, 'Terima kasih sudah memesan.');
    });

    test('Restoran berhasil membaca rating dan daftar ulasan', () {
      final restaurant = Restaurant.fromJson({
        'id': 55,
        'nama': 'Kios Mentari',
        'alamat': 'Jakarta',
        'rating_avg': 5.0,
        'review_count': 1,
        'surprise_boxes': [],
        'reviews': [restaurantReviewJson()],
      });

      expect(restaurant.id, 55);
      expect(restaurant.nama, 'Kios Mentari');
      expect(restaurant.ratingAvg, 5.0);
      expect(restaurant.reviewCount, 1);
      expect(restaurant.reviews.length, 1);
      expect(restaurant.reviews.first.tags, [
        'Roti segar',
        'Porsi banyak',
        'Worth it',
      ]);
    });

    test('Tags konsisten pada kedua model ulasan', () {
      final review = Review.fromJson(reviewJson());

      final restaurantReview = RestaurantReview.fromJson(
        restaurantReviewJson(),
      );

      expect(review.tags, restaurantReview.tags);
      expect(review.rating, restaurantReview.rating);
      expect(review.comment, restaurantReview.comment);
      expect(review.id, restaurantReview.id);
    });
  });
}

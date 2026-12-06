import 'dart:convert';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/review.dart';

class ReviewService {
  final CookieRequest request;

  ReviewService(this.request);

  // Mengambil daftar ulasan.
  Future<List<Review>> fetchReviews({
    bool mine = false,
    int? restaurantId,
  }) async {
    final params = <String, String>{};

    if (mine) {
      params['mine'] = '1';
    }

    if (restaurantId != null) {
      params['restaurant'] = restaurantId.toString();
    }

    final uri = Uri.parse(
      '$baseUrl/api/review/reviews/',
    ).replace(queryParameters: params.isEmpty ? null : params);

    final response = await request.get(uri.toString());

    if (response is Map && response['reviews'] is List) {
      return (response['reviews'] as List)
          .map(
            (item) => Review.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    }

    throw Exception('Gagal memuat ulasan.');
  }

  // Mengirim ulasan baru beserta tag.
  Future<bool> createReview({
    required int orderId,
    required int rating,
    required String comment,
    List<String> tags = const [],
  }) async {
    final response = await request.postJson(
      '$baseUrl/api/review/reviews/',
      jsonEncode({
        'order_id': orderId,
        'rating': rating,
        'comment': comment,
        'tags': tags,
      }),
    );

    return response is Map && response['id'] != null;
  }

  // Mengedit rating, komentar, dan tag ulasan.
  Future<dynamic> editReview({
    required int reviewId,
    required int rating,
    required String comment,
    List<String>? tags,
  }) async {
    final data = <String, dynamic>{'rating': rating, 'comment': comment};

    // Tag lama dipertahankan jika tag tidak dikirim.
    if (tags != null) {
      data['tags'] = tags;
    }

    return await request.postJson(
      '$baseUrl/api/review/reviews/$reviewId/edit/',
      jsonEncode(data),
    );
  }

  // Menghapus ulasan.
  Future<dynamic> deleteReview(int reviewId) async {
    return await request.postJson(
      '$baseUrl/api/review/reviews/$reviewId/delete/',
      jsonEncode({}),
    );
  }

  // Membalas ulasan sebagai mitra.
  Future<dynamic> replyReview({
    required int reviewId,
    required String reply,
  }) async {
    return await request.postJson(
      '$baseUrl/api/review/reviews/$reviewId/reply/',
      jsonEncode({'owner_reply': reply}),
    );
  }
}

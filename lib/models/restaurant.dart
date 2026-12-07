import 'box.dart';

class RestaurantReview {
  final int id;
  final String reviewer;
  final int rating;
  final String comment;
  final List<String> tags;
  final String ownerReply;
  final DateTime? createdAt;

  RestaurantReview({
    required this.id,
    required this.reviewer,
    required this.rating,
    required this.comment,
    this.tags = const [],
    this.ownerReply = '',
    this.createdAt,
  });

  factory RestaurantReview.fromJson(Map<String, dynamic> json) {
    final createdRaw = json['created_at']?.toString();
    return RestaurantReview(
      id: json['id'] is int ? json['id'] as int : int.parse('${json['id']}'),
      reviewer: (json['reviewer'] ?? '').toString(),
      rating: json['rating'] is int
          ? json['rating'] as int
          : int.tryParse('${json['rating'] ?? 0}') ?? 0,
      comment: (json['comment'] ?? '').toString(),
      tags: json['tags'] is List
          ? (json['tags'] as List).whereType<String>().toList()
          : const [],
      ownerReply: (json['owner_reply'] ?? '').toString(),
      createdAt: createdRaw != null && createdRaw.isNotEmpty
          ? DateTime.tryParse(createdRaw)?.toLocal()
          : null,
    );
  }
}

class Restaurant {
  final int id;
  final int? ownerId;
  final String nama;
  final String alamat;
  final double? lat;
  final double? lng;
  final String? jamBuka;
  final String? jamTutup;
  final String? imageUrl;
  final int jumlahPaket;
  final int totalStok;
  final double? hargaDiskonMin;
  final double? hargaNormalMin;
  final int diskonPersenMax;
  final double ratingAvg;
  final int reviewCount;
  final List<Box> surpriseBoxes;
  final List<RestaurantReview> reviews;

  Restaurant({
    required this.id,
    this.ownerId,
    required this.nama,
    required this.alamat,
    this.lat,
    this.lng,
    this.jamBuka,
    this.jamTutup,
    this.imageUrl,
    this.jumlahPaket = 0,
    this.totalStok = 0,
    this.hargaDiskonMin,
    this.hargaNormalMin,
    this.diskonPersenMax = 0,
    this.ratingAvg = 0.0,
    this.reviewCount = 0,
    this.surpriseBoxes = const [],
    this.reviews = const [],
  });

  String get jamAmbilLabel {
    if (jamBuka != null &&
        jamBuka!.isNotEmpty &&
        jamTutup != null &&
        jamTutup!.isNotEmpty) {
      return 'Ambil $jamBuka - $jamTutup WIB';
    }
    return 'Jadwal ambil fleksibel';
  }

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image_url']?.toString().trim();
    final boxesJson = json['surprise_boxes'];
    final reviewsJson = json['reviews'];
    return Restaurant(
      id: json['id'] is int ? json['id'] as int : int.parse('${json['id']}'),
      ownerId: json['owner_id'] is int
          ? json['owner_id'] as int
          : int.tryParse('${json['owner_id'] ?? ''}'),
      nama: (json['nama'] ?? '').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      lat: json['lat'] != null ? double.tryParse('${json['lat']}') : null,
      lng: json['lng'] != null ? double.tryParse('${json['lng']}') : null,
      jamBuka: json['jam_buka']?.toString(),
      jamTutup: json['jam_tutup']?.toString(),
      imageUrl: rawImage != null && rawImage.isNotEmpty ? rawImage : null,
      jumlahPaket: json['jumlah_paket'] is int
          ? json['jumlah_paket'] as int
          : int.tryParse('${json['jumlah_paket'] ?? 0}') ?? 0,
      totalStok: json['total_stok'] is int
          ? json['total_stok'] as int
          : int.tryParse('${json['total_stok'] ?? 0}') ?? 0,
      hargaDiskonMin: json['harga_diskon_min'] != null
          ? double.tryParse('${json['harga_diskon_min']}')
          : null,
      hargaNormalMin: json['harga_normal_min'] != null
          ? double.tryParse('${json['harga_normal_min']}')
          : null,
      diskonPersenMax: json['diskon_persen_max'] is int
          ? json['diskon_persen_max'] as int
          : int.tryParse('${json['diskon_persen_max'] ?? 0}') ?? 0,
      ratingAvg: json['rating_avg'] != null
          ? double.tryParse('${json['rating_avg']}') ?? 0.0
          : 0.0,
      reviewCount: json['review_count'] is int
          ? json['review_count'] as int
          : int.tryParse('${json['review_count'] ?? 0}') ?? 0,
      surpriseBoxes: boxesJson is List
          ? boxesJson
                .whereType<Map<String, dynamic>>()
                .map(Box.fromJson)
                .toList()
          : const [],
      reviews: reviewsJson is List
          ? reviewsJson
                .whereType<Map<String, dynamic>>()
                .map(RestaurantReview.fromJson)
                .toList()
          : const [],
    );
  }
}

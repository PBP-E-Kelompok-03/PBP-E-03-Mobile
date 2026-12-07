class Review {
  final int id;
  final int orderId;
  final String reviewer;
  final int rating;
  final String comment;
  final List<String> tags;
  final String? ownerReply;
  final DateTime createdAt;
  final int restaurantId;
  final String restaurantName;
  final bool canManage;
  final bool canReply;

  const Review({
    required this.id,
    required this.orderId,
    required this.reviewer,
    required this.rating,
    required this.comment,
    this.tags = const [],
    required this.ownerReply,
    required this.createdAt,
    required this.restaurantId,
    required this.restaurantName,
    required this.canManage,
    required this.canReply,
  });

  // Mengubah JSON dari Django menjadi objek Review.
  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as int,
      orderId: json['order_id'] as int,
      reviewer: json['reviewer'] as String,
      rating: json['rating'] as int,
      comment: json['comment'] as String,

      // Mengubah daftar tag dari JSON menjadi List<String>.
      tags: List<String>.from(json['tags'] ?? []),

      ownerReply: json['owner_reply'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      restaurantId: json['restaurant_id'] as int,
      restaurantName: json['restaurant_name'] as String,
      canManage: json['can_manage'] as bool,
      canReply: json['can_reply'] as bool,
    );
  }

  // Mengecek apakah ulasan sudah dibalas oleh mitra.
  bool get hasReply => ownerReply != null && ownerReply!.trim().isNotEmpty;
}

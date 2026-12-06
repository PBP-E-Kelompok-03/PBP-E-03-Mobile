/// Fields returned by GET /map/restaurants/ in the local Django map service.
class RestaurantLocation {
  const RestaurantLocation._({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.availableStock,
    required this.hasStock,
    required this.isAvailable,
    required this.stockStatus,
    required this.minimumPrice,
    required this.imageUrl,
    required this.directionsUrl,
  });

  final int id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final int? availableStock;
  final bool? hasStock;
  final bool? isAvailable;
  final String? stockStatus;
  final double? minimumPrice;
  final String? imageUrl;
  final Uri? directionsUrl;

  factory RestaurantLocation.fromJson(Map<String, dynamic> json) {
    final id = _integer(json['id']);
    final name = _text(json['nama']);
    final latitude = _number(json['lat']);
    final longitude = _number(json['lng']);
    if (id == null ||
        id <= 0 ||
        name == null ||
        latitude == null ||
        latitude.abs() > 90 ||
        longitude == null ||
        longitude.abs() > 180) {
      throw const FormatException(
        'Identitas atau koordinat restoran tidak valid.',
      );
    }
    final price = _number(json['min_discount_price']);
    final stock = _integer(json['available_stock']);
    final directions = _text(json['directions_url']);
    return RestaurantLocation._(
      id: id,
      name: name,
      address: _text(json['alamat']) ?? 'Alamat belum tersedia',
      latitude: latitude,
      longitude: longitude,
      availableStock: stock != null && stock >= 0 ? stock : null,
      hasStock: json['has_stock'] is bool ? json['has_stock'] as bool : null,
      isAvailable: json['is_available'] is bool
          ? json['is_available'] as bool
          : null,
      stockStatus: _text(json['stock_status']),
      minimumPrice: price != null && price >= 0 ? price : null,
      imageUrl: _text(json['image_url']),
      directionsUrl: directions == null ? null : Uri.tryParse(directions),
    );
  }

  // is_available is the server's authoritative current pickup eligibility.
  bool get availableNow => isAvailable == true;

  String get availabilityLabel {
    if (availableNow) {
      return availableStock == null
          ? 'Paket tersedia'
          : '$availableStock paket tersedia';
    }
    switch (stockStatus) {
      case 'unavailable':
        return 'Di luar waktu pickup';
      case 'sold_out':
        return 'Stok habis';
      default:
        return isAvailable == false
            ? 'Belum tersedia untuk pickup'
            : 'Ketersediaan belum diketahui';
    }
  }

  static String? _text(dynamic value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static double? _number(dynamic value) {
    final number = value is num
        ? value.toDouble()
        : value is String
        ? double.tryParse(value)
        : null;
    return number != null && number.isFinite ? number : null;
  }

  static int? _integer(dynamic value) {
    if (value is int) return value;
    final number = _number(value);
    return number != null && number == number.truncateToDouble()
        ? number.toInt()
        : null;
  }
}

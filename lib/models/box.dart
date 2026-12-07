class Box {
  final int id;
  final int? restaurantId;
  final String namaPaket;
  final String restoran;
  final String alamat;
  final double hargaNormal;
  final double hargaDiskon;
  final int diskonPersen;
  final int stok;
  final String? imageUrl;
  final DateTime? pickupStart;
  final DateTime? pickupEnd;

  /// Missing or invalid API fields mean unknown, not an unrestricted window.
  final bool pickupWindowKnown;

  bool? isAvailableAt(DateTime now) {
    if (stok <= 0) return false;
    if (!pickupWindowKnown) return null;
    return (pickupStart == null || !now.isBefore(pickupStart!)) &&
        (pickupEnd == null || !now.isAfter(pickupEnd!));
  }

  Box withRestaurantAddress(String address) => Box(
    id: id,
    restaurantId: restaurantId,
    namaPaket: namaPaket,
    restoran: restoran,
    alamat: address,
    hargaNormal: hargaNormal,
    hargaDiskon: hargaDiskon,
    diskonPersen: diskonPersen,
    stok: stok,
    imageUrl: imageUrl,
    pickupStart: pickupStart,
    pickupEnd: pickupEnd,
    pickupWindowKnown: pickupWindowKnown,
  );

  Box({
    required this.id,
    this.restaurantId,
    required this.namaPaket,
    required this.restoran,
    required this.alamat,
    required this.hargaNormal,
    required this.hargaDiskon,
    int? diskonPersen,
    required this.stok,
    this.imageUrl,
    this.pickupStart,
    this.pickupEnd,
    this.pickupWindowKnown = false,
  }) : diskonPersen =
           diskonPersen ??
           (hargaNormal > 0
               ? ((hargaNormal - hargaDiskon) / hargaNormal * 100).round()
               : 0);

  factory Box.fromJson(Map<String, dynamic> json) {
    final normal = double.parse(json['harga_normal'].toString());
    final diskon = double.parse(json['harga_diskon'].toString());
    if (!normal.isFinite || !diskon.isFinite || normal < 0 || diskon < 0) {
      throw const FormatException('Harga paket tidak valid.');
    }
    final rawImage = json['image_url']?.toString().trim();
    final rawDiskonPersen = json['diskon_persen'];
    final start = _pickupTime(json['pickup_start']);
    final end = _pickupTime(json['pickup_end']);
    final known =
        json.containsKey('pickup_start') &&
        json.containsKey('pickup_end') &&
        (json['pickup_start'] == null || start != null) &&
        (json['pickup_end'] == null || end != null) &&
        (start == null || end == null || !end.isBefore(start));
    return Box(
      id: json['id'] is int ? json['id'] as int : int.parse('${json['id']}'),
      restaurantId: json['restaurant_id'] is int
          ? json['restaurant_id'] as int
          : int.tryParse('${json['restaurant_id'] ?? ''}'),
      namaPaket: (json['nama_paket'] ?? '').toString(),
      restoran: (json['restoran'] ?? json['restaurant_nama'] ?? '').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      hargaNormal: normal,
      hargaDiskon: diskon,
      diskonPersen: rawDiskonPersen is int
          ? rawDiskonPersen
          : int.tryParse('${rawDiskonPersen ?? ''}'),
      stok: json['stok'] is int
          ? json['stok'] as int
          : int.parse('${json['stok']}'),
      imageUrl: rawImage != null && rawImage.isNotEmpty ? rawImage : null,
      pickupStart: start,
      pickupEnd: end,
      pickupWindowKnown: known,
    );
  }

  static DateTime? _pickupTime(dynamic value) {
    if (value is! String || !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(value)) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
  }
}

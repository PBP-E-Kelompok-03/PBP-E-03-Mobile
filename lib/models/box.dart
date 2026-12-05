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
  }) : diskonPersen = diskonPersen ??
            (hargaNormal > 0
                ? ((hargaNormal - hargaDiskon) / hargaNormal * 100).round()
                : 0);

  factory Box.fromJson(Map<String, dynamic> json) {
    final normal = double.parse(json['harga_normal'].toString());
    final diskon = double.parse(json['harga_diskon'].toString());
    final rawImage = json['image_url']?.toString().trim();
    final rawDiskonPersen = json['diskon_persen'];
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
    );
  }
}

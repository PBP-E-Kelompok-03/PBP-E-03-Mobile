class Order {
  final int id;
  final String namaPaket;
  final String restoran;
  final String alamat;
  final String pembeli;
  final int jumlah;
  final double total;
  final String status;
  final String kodePickup;
  final DateTime kedaluwarsaPada;

  Order({
    required this.id,
    required this.namaPaket,
    required this.restoran,
    required this.alamat,
    required this.pembeli,
    required this.jumlah,
    required this.total,
    required this.status,
    required this.kodePickup,
    required this.kedaluwarsaPada,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'],
        namaPaket: json['nama_paket'],
        restoran: json['restoran'],
        alamat: json['alamat'],
        pembeli: json['pembeli'],
        jumlah: json['jumlah'],
        total: double.parse(json['total'].toString()),
        status: json['status'],
        // Django tidak mengirim kode_pickup ke akun mitra, jadi bisa null.
        kodePickup: (json['kode_pickup'] ?? '').toString(),
        kedaluwarsaPada: DateTime.parse(json['kedaluwarsa_pada']).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_paket': namaPaket,
        'restoran': restoran,
        'alamat': alamat,
        'pembeli': pembeli,
        'jumlah': jumlah,
        'total': total.toString(),
        'status': status,
        'kode_pickup': kodePickup,
        'kedaluwarsa_pada': kedaluwarsaPada.toUtc().toIso8601String(),
      };

  Order copyWith({String? status, int? jumlah, double? total}) => Order(
        id: id,
        namaPaket: namaPaket,
        restoran: restoran,
        alamat: alamat,
        pembeli: pembeli,
        jumlah: jumlah ?? this.jumlah,
        total: total ?? this.total,
        status: status ?? this.status,
        kodePickup: kodePickup,
        kedaluwarsaPada: kedaluwarsaPada,
      );
}

import 'package:dibuang_sayang_mobile/models/box.dart';

Map<String, dynamic> foodBoxJson({
  int id = 11,
  int restaurantId = 1,
  String name = 'Nasi Hemat',
  num price = 15000,
  int stock = 2,
  Map<String, dynamic> overrides = const {},
}) => {
  'id': id,
  'restaurant_id': restaurantId,
  'restaurant_nama': 'Nama sengaja berbeda dari nama peta',
  'nama_paket': name,
  'harga_normal': 50000,
  'harga_diskon': price,
  'stok': stock,
  'pickup_start': null,
  'pickup_end': null,
  ...overrides,
};

Box foodBox({
  int id = 11,
  int restaurantId = 1,
  String name = 'Nasi Hemat',
  num price = 15000,
  int stock = 2,
  Map<String, dynamic> overrides = const {},
}) => Box.fromJson(
  foodBoxJson(
    id: id,
    restaurantId: restaurantId,
    name: name,
    price: price,
    stock: stock,
    overrides: overrides,
  ),
);

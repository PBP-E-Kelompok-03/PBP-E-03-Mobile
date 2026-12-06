String mapRupiah(num value) {
  final digits = value.toStringAsFixed(0);
  final groups = <String>[];
  for (var end = digits.length; end > 0; end -= 3) {
    groups.insert(0, digits.substring(end > 3 ? end - 3 : 0, end));
  }
  return 'Rp${groups.join('.')}';
}

String mapDistance(double kilometres) =>
    '${kilometres.toStringAsFixed(2).replaceAll('.', ',')} km';

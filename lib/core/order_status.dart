import 'package:flutter/material.dart';

import 'app_theme.dart';

String statusLabel(String status) => const <String, String>{
      'pending': 'Menunggu',
      'confirmed': 'Diterima',
      'completed': 'Selesai',
      'cancelled': 'Dibatalkan',
      'expired': 'Kedaluwarsa',
    }[status] ??
    status;

Color statusColor(String status) => const <String, Color>{
      'pending': kOrange,
      'confirmed': kGreen,
      'completed': kDarkGreen,
      'cancelled': Colors.red,
      'expired': Colors.grey,
    }[status] ??
    Colors.grey;

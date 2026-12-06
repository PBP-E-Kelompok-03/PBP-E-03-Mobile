import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../config.dart';

Uint8List? tryDecodeBase64Image(String? imageUrl) {
  if (imageUrl == null) return null;
  final trimmed = imageUrl.trim();
  if (!trimmed.startsWith('data:image/')) return null;
  final commaIndex = trimmed.indexOf(',');
  if (commaIndex == -1 || commaIndex == trimmed.length - 1) return null;
  final payload = trimmed.substring(commaIndex + 1).replaceAll(RegExp(r'\s+'), '');
  try {
    return base64Decode(payload);
  } on FormatException {
    return null;
  }
}

class FoodImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;
  final String placeholderText;

  const FoodImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.fit = BoxFit.cover,
    this.placeholderText = 'Foto produk',
  });

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFE8EEF8),
      alignment: Alignment.center,
      child: Text(
        placeholderText,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: kMutedText,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();
    Widget child;

    final memoryBytes = tryDecodeBase64Image(trimmed);
    if (memoryBytes != null && memoryBytes.isNotEmpty) {
      child = Image.memory(
        memoryBytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    } else if (trimmed != null &&
        (trimmed.startsWith('http://') || trimmed.startsWith('https://'))) {
      child = Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, imgChild, progress) {
          if (progress == null) return imgChild;
          return _buildPlaceholder();
        },
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    } else {
      child = _buildPlaceholder();
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }
}

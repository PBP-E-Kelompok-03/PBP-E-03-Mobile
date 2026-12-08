import 'package:flutter/material.dart';

import '../config.dart';

/// Kartu putih bersudut bulat, gayanya sama dengan halaman Food (desain Figma).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.selected = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? kPrimaryGreen : kBorderSoft, width: selected ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      ),
    );
  }
}

/// Label kecil berbentuk pil, misalnya "Hemat 50%".
class PillLabel extends StatelessWidget {
  const PillLabel(this.text, {super.key, this.color = kMintSoft, this.textColor = kPrimaryGreen});

  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

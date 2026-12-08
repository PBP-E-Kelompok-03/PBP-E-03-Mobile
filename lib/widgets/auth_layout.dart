import 'package:flutter/material.dart';

import '../config.dart';

const Color _accent = Color(0xFF40E575);

/// Gaya teks yang dipakai halaman masuk dan daftar.
TextStyle authStyle(double size, {Color color = kInkDark, bool bold = false}) {
  return TextStyle(
    color: color,
    fontSize: size,
    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
  );
}

InputDecoration authDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: authStyle(13, color: kMutedText),
    filled: true,
    fillColor: const Color(0xFFEFF4FF),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}

ButtonStyle authButtonStyle() {
  return FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    backgroundColor: kPrimaryGreen,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}

/// Kerangka halaman masuk dan daftar: header hijau tua dan panel putih.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.mitra,
    this.actionLabel,
    this.onAction,
    required this.child,
  });

  final bool mitra;

  /// Tombol di kanan atas; tidak ditampilkan kalau null.
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget child;

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Transform.scale(
                  scale: 1.2,
                  child: Image.asset('assets/logo_icon.png'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dibuang Sayang',
                  style: authStyle(15, color: Colors.white, bold: true),
                ),
              ),
              if (actionLabel != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    minimumSize: const Size(78, 28),
                  ),
                  onPressed: onAction,
                  child: Text(
                    actionLabel!,
                    style: authStyle(11, color: kHeaderDarkGreen, bold: true),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            mitra
                ? 'Portal mitra & kasir,\nkelola surplus lebih cepat'
                : 'Selamatkan makanan lezat,\nkurangi jejak karbon',
            style: authStyle(20, color: Colors.white, bold: true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kHeaderDarkGreen,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan Konsumen atau Mitra di atas form.
class RoleTabs extends StatelessWidget {
  const RoleTabs({super.key, required this.mitra, required this.onChanged});

  final bool mitra;
  final ValueChanged<bool> onChanged;

  Widget _tab(String label, bool value) {
    final selected = mitra == value;
    final selectedColor = value ? kPrimaryGreen : Colors.white;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(value),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: authStyle(
              13,
              color: selected && value ? Colors.white : kInkDark,
              bold: selected,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EEFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [_tab('Konsumen', false), _tab('Mitra', true)]),
    );
  }
}

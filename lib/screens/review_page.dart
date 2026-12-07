import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/ui_helpers.dart';
import '../models/order.dart';
import '../services/review_service.dart';

// Halaman form Review & Rating.
class ReviewPage extends StatefulWidget {
  final Order order;

  const ReviewPage({super.key, required this.order});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  // State rating, komentar, dan tag ulasan.
  int rating = 0;
  final commentController = TextEditingController();
  final Set<String> selectedTags = {};

  // Mencegah pengiriman ulasan berulang.
  bool isSubmitting = false;

  // Daftar pilihan tag ulasan.
  final List<String> tags = [
    'Roti segar',
    'Porsi banyak',
    'Staf ramah',
    'Tepat waktu',
    'Worth it',
  ];

  // Menampilkan notifikasi kepada pengguna.
  void showMessage(String message, {SnackType type = SnackType.error}) {
    if (!mounted) return;

    showSnack(context, message, type: type);
  }

  // Mengirim ulasan ke Django melalui ReviewService.
  Future<void> submitReview() async {
    if (isSubmitting) return;

    final comment = commentController.text.trim();

    // Validasi rating dan komentar.
    if (rating < 1 || rating > 5) {
      showMessage('Pilih rating terlebih dahulu.', type: SnackType.warning);
      return;
    }

    if (comment.isEmpty) {
      showMessage('Isi komentar terlebih dahulu.', type: SnackType.warning);
      return;
    }

    // Mengambil sesi login pengguna.
    final request = context.read<CookieRequest>();
    final service = ReviewService(request);

    setState(() {
      isSubmitting = true;
    });

    try {
      // Mengirim rating, komentar, dan tag berdasarkan ID pesanan.
      final success = await service.createReview(
        orderId: widget.order.id,
        rating: rating,
        comment: comment,
        tags: selectedTags.toList(),
      );

      if (!mounted) return;

      // Kembali ke detail pesanan jika berhasil.
      if (success) {
        showMessage('Review berhasil dikirim!', type: SnackType.success);
        Navigator.pop(context, true);
      } else {
        showMessage('Gagal mengirim review.');
      }
    } catch (_) {
      showMessage('Terjadi kesalahan saat mengirim review.');
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  // Membersihkan controller saat halaman ditutup.
  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Warna utama sesuai desain Figma.
    const green = kPrimaryGreen;
    const orange = kBadgeOrange;

    return Scaffold(
      backgroundColor: kSurfaceSoft,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Header halaman.
              const Text(
                'Beri Ulasan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 24),

              // Kartu informasi pesanan dan form ulasan.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFE8F7F0),
                      child: Icon(Icons.check_circle, color: green),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Pesanan selesai',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Informasi restoran dan paket pesanan.
                    Text(
                      widget.order.restoran,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${widget.order.jumlah}x ${widget.order.namaPaket}',
                      style: const TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 24),

                    const Text('Bagaimana pesananmu?'),

                    const SizedBox(height: 10),

                    // Pemilihan rating bintang 1 sampai 5.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          onPressed: isSubmitting
                              ? null
                              : () {
                                  setState(() {
                                    rating = index + 1;
                                  });
                                },
                          icon: Icon(
                            index < rating ? Icons.star : Icons.star_border,
                            color: orange,
                            size: 35,
                          ),
                        );
                      }),
                    ),

                    Text(
                      rating == 0 ? 'Pilih rating' : '$rating dari 5 bintang',
                      style: const TextStyle(
                        color: green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Pilihan tag yang dapat dipilih lebih dari satu.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: tags.map((tag) {
                        return FilterChip(
                          label: Text(tag),
                          selected: selectedTags.contains(tag),
                          selectedColor: const Color(0xFFE8F7F0),
                          onSelected: isSubmitting
                              ? null
                              : (selected) {
                                  setState(() {
                                    if (selected) {
                                      selectedTags.add(tag);
                                    } else {
                                      selectedTags.remove(tag);
                                    }
                                  });
                                },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 24),

                    // Kolom komentar pengguna.
                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Komentar',
                        hintText:
                            'Tulis komentar tentang rasa makanan atau pelayanan gerai...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Tombol submit dan indikator loading.
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting ? null : submitReview,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Kirim ulasan'),
                ),
              ),

              const SizedBox(height: 12),

              // Kembali ke halaman detail pesanan.
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                child: const Text(
                  'Kembali ke detail pesanan',
                  style: TextStyle(color: green),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

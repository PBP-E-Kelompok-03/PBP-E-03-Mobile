import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config.dart';
import '../models/review.dart';
import '../services/review_service.dart';

// Halaman utama modul Review & Rating.
class ReviewListPage extends StatefulWidget {
  final VoidCallback onViewOrders;

  const ReviewListPage({super.key, required this.onViewOrders});

  @override
  State<ReviewListPage> createState() => _ReviewListPageState();
}

class _ReviewListPageState extends State<ReviewListPage> {
  static const Color green = kPrimaryGreen;
  static const Color orange = kBadgeOrange;
  static const Color background = kSurfaceSoft;

  late Future<List<Review>> _reviews;

  double _averageRating = 0;
  int _reviewCount = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _reviews = fetchReviews();
  }

  // Mengecek role pengguna.
  bool get isBuyer {
    return context.read<CookieRequest>().jsonData['role'] == 'buyer';
  }

  // Menampilkan notifikasi.
  void showMessage(String message, {SnackType type = SnackType.error}) {
    if (!mounted) return;

    showSnack(context, message, type: type);
  }

  // Mengambil daftar ulasan dari Django.
  Future<List<Review>> fetchReviews() async {
    final request = context.read<CookieRequest>();

    if (isBuyer) {
      return ReviewService(request).fetchReviews(mine: true);
    }

    // Mengambil ulasan restoran milik mitra.
    final response = await request.get('$baseUrl/api/review/reviews/');

    if (response is! Map || response['reviews'] is! List) {
      throw Exception('Gagal memuat ulasan.');
    }

    final reviews = (response['reviews'] as List)
        .map((item) => Review.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();

    // Backend harus membatasi data berdasarkan restoran mitra.
    final average = response['rating_avg'];
    final count = response['review_count'];

    _averageRating = double.tryParse(average.toString()) ?? 0.0;

    _reviewCount = int.tryParse(count.toString()) ?? reviews.length;

    return reviews;
  }

  // Memuat ulang daftar ulasan.
  Future<void> reloadReviews() async {
    if (!mounted) return;

    final future = fetchReviews();

    setState(() {
      _reviews = future;
    });

    try {
      await future;
    } catch (_) {
      // Error ditampilkan melalui FutureBuilder.
    }
  }

  // Menampilkan rating dalam bentuk lima bintang.
  Widget buildStars(int rating, {double size = 22}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          index < rating ? Icons.star : Icons.star_border,
          color: orange,
          size: size,
        ),
      ),
    );
  }

  // Mengatur format tanggal.
  String formatDate(DateTime date) {
    final localDate = date.toLocal();

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${localDate.day} '
        '${months[localDate.month - 1]} '
        '${localDate.year}';
  }

  // ==================== EDIT ULASAN ====================

  // Menampilkan dialog untuk mengedit rating dan komentar.
  Future<void> editReview(Review review) async {
    if (_isProcessing || !review.canManage || review.hasReply) {
      return;
    }

    int rating = review.rating;
    String comment = review.comment;
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Edit Ulasan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.restaurantName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: green,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Center(child: Text('Berikan rating')),

                    // Pemilihan rating bintang.
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: List.generate(
                        5,
                        (index) => IconButton(
                          iconSize: 30,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            index < rating ? Icons.star : Icons.star_border,
                            color: orange,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              rating = index + 1;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Form komentar.
                    TextFormField(
                      initialValue: review.comment,
                      maxLines: 4,
                      onChanged: (value) {
                        comment = value;

                        if (errorText != null) {
                          setDialogState(() {
                            errorText = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Komentar',
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: green),
                  onPressed: () {
                    if (comment.trim().isEmpty) {
                      setDialogState(() {
                        errorText = 'Komentar tidak boleh kosong.';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final request = context.read<CookieRequest>();

    setState(() {
      _isProcessing = true;
    });

    try {
      final response = await ReviewService(request).editReview(
        reviewId: review.id,
        rating: rating,
        comment: comment.trim(),
      );

      if (response is! Map || response['id'] != review.id) {
        throw Exception('Gagal memperbarui ulasan.');
      }

      showMessage('Ulasan berhasil diperbarui.', type: SnackType.success);
      await reloadReviews();
    } catch (_) {
      showMessage('Gagal memperbarui ulasan.');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ==================== HAPUS ULASAN ====================

  // Meminta konfirmasi sebelum menghapus ulasan.
  Future<void> deleteReview(Review review) async {
    if (_isProcessing || !review.canManage || review.hasReply) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Hapus Ulasan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Apakah kamu yakin ingin menghapus ulasan ini? '
            'Ulasan yang dihapus tidak dapat dikembalikan.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final request = context.read<CookieRequest>();

    setState(() {
      _isProcessing = true;
    });

    try {
      await ReviewService(request).deleteReview(review.id);

      if (!mounted) return;

      // Memastikan ulasan sudah tidak ada dalam daftar.
      final reviews = await fetchReviews();

      if (!mounted) return;

      if (reviews.any((item) => item.id == review.id)) {
        throw Exception('Gagal menghapus ulasan.');
      }

      setState(() {
        _reviews = Future.value(reviews);
      });

      showMessage('Ulasan berhasil dihapus.', type: SnackType.success);
    } catch (_) {
      showMessage('Gagal menghapus ulasan.');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ==================== BALAS ULASAN ====================

  // Menampilkan dialog balasan untuk mitra.
  Future<void> replyReview(Review review) async {
    if (_isProcessing || !review.canReply || review.hasReply) {
      return;
    }

    String reply = '';
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Balas Ulasan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewer,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    buildStars(review.rating),
                    const SizedBox(height: 8),
                    Text(review.comment),
                    const Divider(height: 32),

                    // Form balasan mitra.
                    TextFormField(
                      maxLines: 4,
                      onChanged: (value) {
                        reply = value;

                        if (errorText != null) {
                          setDialogState(() {
                            errorText = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Balasan',
                        hintText: 'Tulis balasan untuk pembeli...',
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: green),
                  onPressed: () {
                    if (reply.trim().isEmpty) {
                      setDialogState(() {
                        errorText = 'Balasan tidak boleh kosong.';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Kirim'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final request = context.read<CookieRequest>();

    setState(() {
      _isProcessing = true;
    });

    try {
      final response = await ReviewService(
        request,
      ).replyReview(reviewId: review.id, reply: reply.trim());

      if (response is! Map || response['id'] != review.id) {
        throw Exception('Gagal mengirim balasan.');
      }

      showMessage('Balasan berhasil dikirim.', type: SnackType.success);
      await reloadReviews();
    } catch (_) {
      showMessage('Gagal mengirim balasan.');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ==================== TAMPILAN ULASAN ====================

  // Menampilkan balasan dari mitra.
  Widget buildOwnerReply(Review review) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.storefront_outlined, color: green, size: 18),
              SizedBox(width: 8),
              Text(
                'Balasan Mitra',
                style: TextStyle(color: green, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.ownerReply ?? '', style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  // Tombol edit dan hapus untuk pembeli.
  Widget buildBuyerActions(Review review) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      children: [
        TextButton.icon(
          onPressed: _isProcessing ? null : () => editReview(review),
          icon: const Icon(Icons.edit_outlined, color: green),
          label: const Text('Edit', style: TextStyle(color: green)),
        ),
        TextButton.icon(
          onPressed: _isProcessing ? null : () => deleteReview(review),
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          label: const Text('Hapus', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  // Menampilkan satu ulasan dalam bentuk card.
  Widget buildReviewCard(Review review) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informasi restoran atau nama pembeli.
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F3EB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isBuyer ? Icons.storefront_outlined : Icons.person_outline,
                    color: green,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBuyer ? review.restaurantName : review.reviewer,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatDate(review.createdAt),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Rating bintang.
            const SizedBox(height: 16),
            Row(
              children: [
                buildStars(review.rating),
                const SizedBox(width: 8),
                Text(
                  '${review.rating}/5',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),

            // Komentar pembeli.
            const SizedBox(height: 12),
            Text(review.comment, style: const TextStyle(fontSize: 14)),

            // Menampilkan balasan jika sudah tersedia.
            if (review.hasReply) ...[
              const SizedBox(height: 16),
              buildOwnerReply(review),
            ],

            // Pembeli hanya boleh edit dan hapus sebelum dibalas.
            if (isBuyer && review.canManage && !review.hasReply) ...[
              const SizedBox(height: 12),
              const Divider(),
              Align(
                alignment: Alignment.centerRight,
                child: buildBuyerActions(review),
              ),
            ],

            // Informasi ketika ulasan sudah dibalas.
            if (isBuyer && review.hasReply) ...[
              const SizedBox(height: 12),
              const Row(
                children: [
                  Icon(Icons.lock_outline, color: Colors.grey, size: 14),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Ulasan tidak dapat diubah setelah dibalas.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],

            // Tombol balas hanya tersedia untuk mitra yang berhak.
            if (!isBuyer && review.canReply && !review.hasReply) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isProcessing ? null : () => replyReview(review),
                  style: FilledButton.styleFrom(backgroundColor: green),
                  icon: const Icon(Icons.reply),
                  label: const Text('Balas Ulasan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== RATA-RATA RATING ====================

  // Menampilkan ringkasan rating untuk mitra.
  Widget buildRatingSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        children: [
          const Text(
            'Rata-rata Rating',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            _averageRating.toStringAsFixed(1),
            style: const TextStyle(
              color: green,
              fontSize: 44,
              fontWeight: FontWeight.bold,
            ),
          ),
          buildStars(_averageRating.round().clamp(0, 5).toInt(), size: 28),
          const SizedBox(height: 8),
          Text(
            '$_reviewCount ulasan pelanggan',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // ==================== EMPTY STATE ====================

  // Tampilan ketika pembeli atau mitra belum memiliki ulasan.
  Widget buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.rate_review_outlined,
                size: 72,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              const Text(
                'Review & Rating',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Tampilan awal pembeli tetap dipertahankan.
              Text(
                isBuyer
                    ? 'Bagikan pengalamanmu setelah menikmati '
                          'Surprise Box dari restoran favoritmu!'
                    : 'Belum ada ulasan dari pelanggan restoranmu.',
                textAlign: TextAlign.center,
              ),

              if (isBuyer) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: widget.onViewOrders,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text('Lihat Pesanan'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pilih pesanan yang sudah selesai '
                  'untuk memberikan rating dan ulasan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],

              const SizedBox(height: 12),
              TextButton(
                onPressed: reloadReviews,
                child: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== ERROR STATE ====================

  // Tampilan ketika gagal mengambil data dari Django.
  Widget buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Gagal memuat ulasan.'),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: reloadReviews,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // ==================== DAFTAR ULASAN ====================

  // Menampilkan seluruh ulasan.
  Widget buildReviewList(List<Review> reviews) {
    return RefreshIndicator(
      color: green,
      onRefresh: reloadReviews,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          // Judul halaman berdasarkan role.
          Row(
            children: [
              Expanded(
                child: Text(
                  isBuyer ? 'Ulasan Saya' : 'Ulasan Pelanggan',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
              ),
              IconButton(
                onPressed: _isProcessing ? null : reloadReviews,
                icon: const Icon(Icons.refresh, color: green),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isBuyer
                ? 'Lihat dan kelola ulasan yang telah kamu berikan.'
                : 'Lihat rating dan ulasan dari pelanggan restoranmu.',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // Ringkasan rating hanya ditampilkan untuk mitra.
          if (!isBuyer) ...[buildRatingSummary(), const SizedBox(height: 20)],

          // Membuat card berdasarkan data ulasan.
          ...reviews.map(buildReviewCard),

          // Navigasi menuju halaman pesanan.
          if (isBuyer)
            FilledButton(
              onPressed: widget.onViewOrders,
              style: FilledButton.styleFrom(backgroundColor: green),
              child: const Text('Lihat Pesanan'),
            ),
        ],
      ),
    );
  }

  // ==================== HALAMAN UTAMA ====================

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: Column(
        children: [
          // Indikator ketika mengirim perubahan ke Django.
          if (_isProcessing) const LinearProgressIndicator(color: green),

          Expanded(
            child: FutureBuilder<List<Review>>(
              future: _reviews,
              builder: (context, snapshot) {
                // Data sedang dimuat.
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: green),
                  );
                }

                // Terjadi kesalahan saat mengambil data.
                if (snapshot.hasError) {
                  return buildErrorState();
                }

                final reviews = snapshot.data ?? [];

                // Belum ada ulasan.
                if (reviews.isEmpty) {
                  return buildEmptyState();
                }

                // Data ulasan berhasil dimuat.
                return buildReviewList(reviews);
              },
            ),
          ),
        ],
      ),
    );
  }
}

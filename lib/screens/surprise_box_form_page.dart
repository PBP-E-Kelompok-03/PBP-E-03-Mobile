import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/box.dart';
import '../models/restaurant.dart';
import '../services/food_service.dart';
import '../widgets/food_image.dart';

typedef BoxSaver = Future<Map<String, dynamic>> Function(
  CookieRequest request,
  int restaurantId,
  Map<String, dynamic> payload,
  int? boxId,
);

class SurpriseBoxFormPage extends StatefulWidget {
  final Restaurant restaurant;
  final Box? box;
  final BoxSaver? onSave;

  const SurpriseBoxFormPage({
    super.key,
    required this.restaurant,
    this.box,
    this.onSave,
  });

  @override
  State<SurpriseBoxFormPage> createState() => _SurpriseBoxFormPageState();
}

class _SurpriseBoxFormPageState extends State<SurpriseBoxFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaPaketController;
  late final TextEditingController _hargaNormalController;
  late final TextEditingController _hargaDiskonController;
  late final TextEditingController _stokController;
  late final TextEditingController _imageUrlController;

  bool _submitting = false;

  bool get _isEdit => widget.box != null;

  @override
  void initState() {
    super.initState();
    final b = widget.box;
    _namaPaketController = TextEditingController(text: b?.namaPaket ?? '');
    _hargaNormalController = TextEditingController(
      text: b != null ? b.hargaNormal.toStringAsFixed(0) : '',
    );
    _hargaDiskonController = TextEditingController(
      text: b != null ? b.hargaDiskon.toStringAsFixed(0) : '',
    );
    _stokController = TextEditingController(
      text: b != null ? '${b.stok}' : '',
    );
    _imageUrlController = TextEditingController(text: b?.imageUrl ?? '');
  }

  @override
  void dispose() {
    _namaPaketController.dispose();
    _hargaNormalController.dispose();
    _hargaDiskonController.dispose();
    _stokController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  int get _previewDiscountPercent {
    final normal = double.tryParse(_hargaNormalController.text.trim()) ?? 0;
    final diskon = double.tryParse(_hargaDiskonController.text.trim()) ?? 0;
    if (normal <= 0 || diskon < 0 || diskon > normal) return 0;
    return ((normal - diskon) / normal * 100).round();
  }

  String? _validateImageUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('pinterest.com/pin/') || trimmed.contains('pin.it/')) {
      return 'Gunakan link gambar langsung (bukan halaman Pinterest)';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;

    final request = context.read<CookieRequest>();
    final payload = <String, dynamic>{
      'nama_paket': _namaPaketController.text.trim(),
      'harga_normal': double.parse(_hargaNormalController.text.trim()),
      'harga_diskon': double.parse(_hargaDiskonController.text.trim()),
      'stok': int.parse(_stokController.text.trim()),
      'image_url': _imageUrlController.text.trim(),
    };

    setState(() => _submitting = true);

    try {
      final Map<String, dynamic> response;
      if (widget.onSave != null) {
        response = await widget.onSave!(
          request,
          widget.restaurant.id,
          payload,
          widget.box?.id,
        );
      } else if (_isEdit) {
        response = await FoodService.editSurpriseBox(
          request,
          widget.box!.id,
          payload,
        );
      } else {
        response = await FoodService.createSurpriseBox(
          request,
          widget.restaurant.id,
          payload,
        );
      }

      if (!mounted) return;
      if (response['status'] == true) {
        showSnack(
          context,
          response['message']?.toString() ??
              (_isEdit
                  ? 'Paket berhasil diperbarui.'
                  : 'Surprise Box berhasil ditambahkan.'),
          type: SnackType.success,
        );
        Navigator.pop(context, true);
      } else {
        showSnack(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Tidak dapat terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewDiscount = _previewDiscountPercent;

    return Scaffold(
      backgroundColor: kSurfaceSoft,
      appBar: AppBar(
        backgroundColor: kHeaderDarkGreen,
        foregroundColor: Colors.white,
        title: Text(
          _isEdit
              ? 'Edit Paket'
              : 'Tambah Paket • ${widget.restaurant.nama}',
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.restaurant.nama,
                    style: const TextStyle(
                      color: kInkDark,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _namaPaketController,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Nama Paket Surprise Box',
                      hintText: 'Contoh: Mystery Pastry Box',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama paket wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _hargaNormalController,
                          enabled: !_submitting,
                          onChanged: (_) => setState(() {}),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga Normal (Rp)',
                            hintText: '50000',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final parsed = double.tryParse(v?.trim() ?? '');
                            if (parsed == null || parsed < 0) {
                              return 'Harga normal harus >= 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _hargaDiskonController,
                          enabled: !_submitting,
                          onChanged: (_) => setState(() {}),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga Diskon (Rp)',
                            hintText: '20000',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final diskon = double.tryParse(v?.trim() ?? '');
                            if (diskon == null || diskon < 0) {
                              return 'Harga diskon harus >= 0';
                            }
                            final normal = double.tryParse(
                                _hargaNormalController.text.trim());
                            if (normal != null && diskon > normal) {
                              return 'Tidak boleh > harga normal';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (previewDiscount > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kMintSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Hemat $previewDiscount%',
                        style: const TextStyle(
                          color: kPrimaryGreen,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _stokController,
                    enabled: !_submitting,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Stok Box',
                      hintText: '5',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final parsed = int.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Stok harus bilangan bulat >= 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _imageUrlController,
                    enabled: !_submitting,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'URL / Data Foto Produk (opsional)',
                      hintText: 'https://...',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateImageUrl,
                  ),
                  const SizedBox(height: 12),
                  FoodImage(
                    imageUrl: _imageUrlController.text,
                    width: double.infinity,
                    height: 140,
                    placeholderText: 'Preview foto produk',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : Text(
                          _isEdit ? 'Simpan Paket' : 'Tambah Paket',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/restaurant.dart';
import '../services/food_service.dart';
import '../widgets/food_image.dart';

typedef RestaurantSaver = Future<Map<String, dynamic>> Function(
  CookieRequest request,
  Map<String, dynamic> payload,
  int? restaurantId,
);

class RestaurantFormPage extends StatefulWidget {
  final Restaurant? restaurant;
  final RestaurantSaver? onSave;

  const RestaurantFormPage({
    super.key,
    this.restaurant,
    this.onSave,
  });

  @override
  State<RestaurantFormPage> createState() => _RestaurantFormPageState();
}

class _RestaurantFormPageState extends State<RestaurantFormPage> {
  static final RegExp _timePattern = RegExp(r'^\d{2}:\d{2}$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _jamBukaController;
  late final TextEditingController _jamTutupController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  late final TextEditingController _imageUrlController;

  bool _submitting = false;

  bool get _isEdit => widget.restaurant != null;

  @override
  void initState() {
    super.initState();
    final r = widget.restaurant;
    _namaController = TextEditingController(text: r?.nama ?? '');
    _alamatController = TextEditingController(text: r?.alamat ?? '');
    _jamBukaController = TextEditingController(text: r?.jamBuka ?? '');
    _jamTutupController = TextEditingController(text: r?.jamTutup ?? '');
    _latController = TextEditingController(
      text: r?.lat != null ? r!.lat!.toString() : '',
    );
    _lngController = TextEditingController(
      text: r?.lng != null ? r!.lng!.toString() : '',
    );
    _imageUrlController = TextEditingController(text: r?.imageUrl ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _jamBukaController.dispose();
    _jamTutupController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(TextEditingController controller) async {
    TimeOfDay initial = const TimeOfDay(hour: 8, minute: 0);
    final raw = controller.text.trim();
    if (_timePattern.hasMatch(raw)) {
      final parts = raw.split(':');
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour != null &&
          minute != null &&
          hour >= 0 &&
          hour <= 23 &&
          minute >= 0 &&
          minute <= 59) {
        initial = TimeOfDay(hour: hour, minute: minute);
      }
    }
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => controller.text = '$hh:$mm');
  }

  String? _validateTime(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_timePattern.hasMatch(trimmed)) {
      return 'Gunakan format JJ:MM (contoh 08:00)';
    }
    final parts = trimmed.split(':');
    final hour = int.tryParse(parts[0]) ?? -1;
    final minute = int.tryParse(parts[1]) ?? -1;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return 'Jam tidak valid';
    }
    return null;
  }

  String? _validateCoordinate(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (double.tryParse(trimmed) == null) {
      return '$label harus berupa angka';
    }
    return null;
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
      'nama': _namaController.text.trim(),
      'alamat': _alamatController.text.trim(),
      'lat': _latController.text.trim().isEmpty
          ? null
          : double.tryParse(_latController.text.trim()),
      'lng': _lngController.text.trim().isEmpty
          ? null
          : double.tryParse(_lngController.text.trim()),
      'jam_buka': _jamBukaController.text.trim(),
      'jam_tutup': _jamTutupController.text.trim(),
      'image_url': _imageUrlController.text.trim(),
    };

    setState(() => _submitting = true);

    try {
      final Map<String, dynamic> response;
      if (widget.onSave != null) {
        response = await widget.onSave!(request, payload, widget.restaurant?.id);
      } else if (_isEdit) {
        response = await FoodService.editRestaurant(
          request,
          widget.restaurant!.id,
          payload,
        );
      } else {
        response = await FoodService.createRestaurant(request, payload);
      }

      if (!mounted) return;
      if (response['status'] == true) {
        showSnack(
          context,
          response['message']?.toString() ??
              (_isEdit
                  ? 'Restoran berhasil diperbarui.'
                  : 'Restoran berhasil ditambahkan.'),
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
    return Scaffold(
      backgroundColor: kSurfaceSoft,
      appBar: AppBar(
        backgroundColor: kHeaderDarkGreen,
        foregroundColor: Colors.white,
        title: Text(_isEdit ? 'Edit Restoran' : 'Tambah Restoran'),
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
                  TextFormField(
                    controller: _namaController,
                    enabled: !_submitting,
                    decoration: const InputDecoration(
                      labelText: 'Nama Restoran',
                      hintText: 'Contoh: The Daily Knead Bakery',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama restoran wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _alamatController,
                    enabled: !_submitting,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Lengkap',
                      hintText: 'Jl. Panglima Polim No. 42',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Alamat restoran wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _jamBukaController,
                          enabled: !_submitting,
                          decoration: InputDecoration(
                            labelText: 'Jam Buka',
                            hintText: '08:00',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.access_time, size: 18),
                              tooltip: 'Pilih jam buka',
                              onPressed: _submitting
                                  ? null
                                  : () => _pickTime(_jamBukaController),
                            ),
                          ),
                          validator: _validateTime,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _jamTutupController,
                          enabled: !_submitting,
                          decoration: InputDecoration(
                            labelText: 'Jam Tutup',
                            hintText: '21:00',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.access_time, size: 18),
                              tooltip: 'Pilih jam tutup',
                              onPressed: _submitting
                                  ? null
                                  : () => _pickTime(_jamTutupController),
                            ),
                          ),
                          validator: _validateTime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latController,
                          enabled: !_submitting,
                          keyboardType: const TextInputType.numberWithOptions(
                              signed: true, decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Latitude (opsional)',
                            hintText: '-6.337445',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => _validateCoordinate(v, 'Latitude'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _lngController,
                          enabled: !_submitting,
                          keyboardType: const TextInputType.numberWithOptions(
                              signed: true, decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Longitude (opsional)',
                            hintText: '106.801589',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => _validateCoordinate(v, 'Longitude'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _imageUrlController,
                    enabled: !_submitting,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'URL / Data Foto Restoran (opsional)',
                      hintText: 'https://...',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateImageUrl,
                  ),
                  const SizedBox(height: 12),
                  FoodImage(
                    imageUrl: _imageUrlController.text,
                    width: double.infinity,
                    height: 150,
                    placeholderText: 'Preview foto restoran',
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
                          _isEdit ? 'Simpan Perubahan' : 'Tambah Restoran',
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

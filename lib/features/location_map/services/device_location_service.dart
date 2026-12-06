import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Injectable device boundary; does not depend on the restaurant API.
abstract interface class DeviceLocationPlatform {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<LatLng> currentPosition(Duration timeout);
  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

class GeolocatorDevicePlatform implements DeviceLocationPlatform {
  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<LatLng> currentPosition(Duration timeout) async {
    final settings = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: timeout,
            allowBackgroundLocationUpdates: false,
            pauseLocationUpdatesAutomatically: true,
          )
        : LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeout);
    // A single fix: no position stream, background service, or API upload.
    final position = await Geolocator.getCurrentPosition(
      locationSettings: settings,
    );
    return LatLng(position.latitude, position.longitude);
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

enum LocationProblem {
  serviceDisabled,
  denied,
  deniedForever,
  timeout,
  unavailable,
  cancelled,
}

class DeviceLocationFailure implements Exception {
  const DeviceLocationFailure(this.problem);
  final LocationProblem problem;

  String get message => switch (problem) {
    LocationProblem.serviceDisabled =>
      'Layanan lokasi perangkat mati. Aktifkan GPS lalu coba lagi.',
    LocationProblem.denied =>
      'Izin lokasi ditolak. Peta tetap dapat dijelajahi tanpa GPS.',
    LocationProblem.deniedForever =>
      'Izin lokasi diblokir. Izinkan lokasi melalui pengaturan aplikasi.',
    LocationProblem.timeout =>
      'Pengambilan lokasi melewati batas waktu. Silakan coba lagi.',
    LocationProblem.unavailable =>
      'Lokasi tidak dapat diperoleh. Silakan coba lagi.',
    LocationProblem.cancelled =>
      'Pengambilan lokasi dihentikan. Ketuk Lokasi Saya untuk mencoba lagi.',
  };
}

class DeviceLocationService {
  DeviceLocationService({
    DeviceLocationPlatform? platform,
    this.timeout = const Duration(seconds: 20),
  }) : _platform = platform ?? GeolocatorDevicePlatform();

  final DeviceLocationPlatform _platform;
  final Duration timeout;

  /// Called only after an explicit user action. Permission dialogs are not
  /// timed out; the actual coordinate request has a native time limit.
  Future<LatLng> locate({bool Function()? isActive}) async {
    void ensureActive() {
      if (isActive != null && !isActive()) {
        throw const DeviceLocationFailure(LocationProblem.cancelled);
      }
    }

    try {
      ensureActive();
      final enabled = await _platform.isServiceEnabled().timeout(timeout);
      ensureActive();
      if (!enabled) {
        throw const DeviceLocationFailure(LocationProblem.serviceDisabled);
      }
      var permission = await _platform.checkPermission().timeout(timeout);
      ensureActive();
      if (permission == LocationPermission.denied) {
        permission = await _platform.requestPermission();
        ensureActive();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const DeviceLocationFailure(LocationProblem.deniedForever);
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw const DeviceLocationFailure(LocationProblem.denied);
      }
      final position = await _platform
          .currentPosition(timeout)
          .timeout(timeout);
      ensureActive();
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude.abs() > 90 ||
          position.longitude.abs() > 180) {
        throw const DeviceLocationFailure(LocationProblem.unavailable);
      }
      return position;
    } on DeviceLocationFailure {
      rethrow;
    } on TimeoutException {
      throw const DeviceLocationFailure(LocationProblem.timeout);
    } on LocationServiceDisabledException {
      throw const DeviceLocationFailure(LocationProblem.serviceDisabled);
    } on PermissionDeniedException {
      throw const DeviceLocationFailure(LocationProblem.denied);
    } catch (_) {
      throw const DeviceLocationFailure(LocationProblem.unavailable);
    }
  }

  Future<bool> openSettings(LocationProblem problem) async {
    try {
      return problem == LocationProblem.serviceDisabled
          ? await _platform.openLocationSettings()
          : await _platform.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}

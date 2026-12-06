import 'package:dibuang_sayang_mobile/features/location_map/services/device_location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class FakeDeviceLocationPlatform implements DeviceLocationPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestedPermission = LocationPermission.whileInUse;
  LatLng position = const LatLng(-6.36, 106.83);
  Object? positionError;
  bool settingsResult = true;
  Object? settingsError;
  Future<bool> Function()? onServiceCheck;
  Future<LatLng> Function()? onPosition;
  int serviceChecks = 0;
  int permissionChecks = 0;
  int permissionRequests = 0;
  int positionRequests = 0;
  int appSettingsOpens = 0;
  int locationSettingsOpens = 0;
  Duration? lastTimeout;

  @override
  Future<bool> isServiceEnabled() async {
    serviceChecks++;
    return onServiceCheck == null ? enabled : await onServiceCheck!();
  }

  @override
  Future<LocationPermission> checkPermission() async {
    permissionChecks++;
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequests++;
    return requestedPermission;
  }

  @override
  Future<LatLng> currentPosition(Duration timeout) async {
    positionRequests++;
    lastTimeout = timeout;
    if (positionError != null) throw positionError!;
    return onPosition == null ? position : await onPosition!();
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpens++;
    if (settingsError != null) throw settingsError!;
    return settingsResult;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpens++;
    if (settingsError != null) throw settingsError!;
    return settingsResult;
  }
}

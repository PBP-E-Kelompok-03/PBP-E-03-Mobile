import 'dart:async';

import 'package:dibuang_sayang_mobile/features/location_map/services/device_location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'location_map_location_fakes.dart';

Matcher failsWith(LocationProblem problem) => throwsA(
  isA<DeviceLocationFailure>().having(
    (error) => error.problem,
    'problem',
    problem,
  ),
);

void main() {
  test(
    'Constructing the service never prompts; locate obtains one position',
    () async {
      final platform = FakeDeviceLocationPlatform();
      final service = DeviceLocationService(platform: platform);
      expect(platform.serviceChecks, 0);
      expect(await service.locate(), platform.position);
      expect(platform.permissionRequests, 0);
      expect(platform.positionRequests, 1);
      expect(platform.lastTimeout, const Duration(seconds: 20));
    },
  );

  test(
    'Permission is requested on demand and a grant continues to the fix',
    () async {
      final platform = FakeDeviceLocationPlatform()
        ..permission = LocationPermission.denied;
      await DeviceLocationService(platform: platform).locate();
      expect(platform.permissionRequests, 1);
      expect(platform.positionRequests, 1);
    },
  );

  test('Denied permission does not request coordinates', () async {
    final platform = FakeDeviceLocationPlatform()
      ..permission = LocationPermission.denied
      ..requestedPermission = LocationPermission.denied;
    await expectLater(
      DeviceLocationService(platform: platform).locate(),
      failsWith(LocationProblem.denied),
    );
    expect(platform.positionRequests, 0);
  });

  for (final initiallyBlocked in [true, false]) {
    test(
      'Denied forever is reported (already blocked: $initiallyBlocked)',
      () async {
        final platform = FakeDeviceLocationPlatform()
          ..permission = initiallyBlocked
              ? LocationPermission.deniedForever
              : LocationPermission.denied
          ..requestedPermission = LocationPermission.deniedForever;
        await expectLater(
          DeviceLocationService(platform: platform).locate(),
          failsWith(LocationProblem.deniedForever),
        );
        expect(platform.permissionRequests, initiallyBlocked ? 0 : 1);
        expect(platform.positionRequests, 0);
      },
    );
  }

  test('Disabled service does not ask for permission or coordinates', () async {
    final platform = FakeDeviceLocationPlatform()..enabled = false;
    await expectLater(
      DeviceLocationService(platform: platform).locate(),
      failsWith(LocationProblem.serviceDisabled),
    );
    expect(platform.permissionChecks, 0);
    expect(platform.permissionRequests, 0);
    expect(platform.positionRequests, 0);
  });

  test('A stalled coordinate request times out', () async {
    final pending = Completer<LatLng>();
    final platform = FakeDeviceLocationPlatform()
      ..onPosition = () => pending.future;
    await expectLater(
      DeviceLocationService(
        platform: platform,
        timeout: const Duration(milliseconds: 5),
      ).locate(),
      failsWith(LocationProblem.timeout),
    );
    pending.complete(platform.position);
  });

  test(
    'Invalid coordinates and unexpected device errors are unavailable',
    () async {
      for (final position in [
        const LatLng(91, 0),
        const LatLng(0, 181),
        const LatLng(double.nan, 0),
      ]) {
        final platform = FakeDeviceLocationPlatform()..position = position;
        await expectLater(
          DeviceLocationService(platform: platform).locate(),
          failsWith(LocationProblem.unavailable),
        );
      }
      final platform = FakeDeviceLocationPlatform()
        ..positionError = StateError('Device error');
      await expectLater(
        DeviceLocationService(platform: platform).locate(),
        failsWith(LocationProblem.unavailable),
      );
    },
  );

  test('Zero coordinates are a valid real fix', () async {
    final platform = FakeDeviceLocationPlatform()
      ..position = const LatLng(0, 0);
    expect(
      await DeviceLocationService(platform: platform).locate(),
      const LatLng(0, 0),
    );
  });

  test('An inactive caller never starts the platform flow', () async {
    final platform = FakeDeviceLocationPlatform();
    await expectLater(
      DeviceLocationService(platform: platform).locate(isActive: () => false),
      failsWith(LocationProblem.cancelled),
    );
    expect(platform.serviceChecks, 0);
  });

  test(
    'Disposal during service check prevents a later permission prompt',
    () async {
      final pending = Completer<bool>();
      var active = true;
      final platform = FakeDeviceLocationPlatform()
        ..permission = LocationPermission.denied
        ..onServiceCheck = (() => pending.future);
      final future = DeviceLocationService(
        platform: platform,
      ).locate(isActive: () => active);
      final assertion = expectLater(
        future,
        failsWith(LocationProblem.cancelled),
      );
      active = false;
      pending.complete(true);
      await assertion;
      expect(platform.permissionRequests, 0);
      expect(platform.permissionChecks, 0);
    },
  );

  test(
    'Settings actions target the applicable screen and handle failure',
    () async {
      final platform = FakeDeviceLocationPlatform();
      final service = DeviceLocationService(platform: platform);
      expect(
        await service.openSettings(LocationProblem.serviceDisabled),
        isTrue,
      );
      expect(await service.openSettings(LocationProblem.deniedForever), isTrue);
      expect(platform.locationSettingsOpens, 1);
      expect(platform.appSettingsOpens, 1);
      platform.settingsResult = false;
      expect(
        await service.openSettings(LocationProblem.deniedForever),
        isFalse,
      );
      platform.settingsError = UnsupportedError('Not supported');
      expect(
        await service.openSettings(LocationProblem.serviceDisabled),
        isFalse,
      );
    },
  );
}

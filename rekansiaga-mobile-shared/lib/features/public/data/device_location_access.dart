import 'package:geolocator/geolocator.dart';

enum DeviceLocationAccessResult {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  unavailable,
}

Future<DeviceLocationAccessResult> requestDeviceLocationAccess({
  required Future<bool> Function() serviceEnabled,
  required Future<LocationPermission> Function() checkPermission,
  required Future<LocationPermission> Function() requestPermission,
  required Future<void> Function() readPosition,
}) async {
  try {
    if (!await serviceEnabled()) return DeviceLocationAccessResult.serviceDisabled;
    var permission = await checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return DeviceLocationAccessResult.deniedForever;
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return DeviceLocationAccessResult.denied;
    }
    await readPosition();
    return DeviceLocationAccessResult.granted;
  } catch (_) {
    return DeviceLocationAccessResult.unavailable;
  }
}

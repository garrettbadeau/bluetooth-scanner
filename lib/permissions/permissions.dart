import 'package:permission_handler/permission_handler.dart';

Future<bool> requestBluetoothAndStoragePermissions() async {
  if (!await Permission.storage.isGranted) {
    await Permission.storage.request();
  }

  if (!await Permission.bluetoothScan.isGranted) {
    await Permission.bluetoothScan.request();
  }

  if (!await Permission.locationWhenInUse.isGranted) {
    await Permission.locationWhenInUse.request();
  }

  return await Permission.storage.isGranted &&
      await Permission.bluetoothScan.isGranted &&
      await Permission.locationWhenInUse.isGranted;
}

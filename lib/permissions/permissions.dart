import 'package:permission_handler/permission_handler.dart';

Future<bool> requestBluetoothAndStoragePermissions() async {
  // Request Bluetooth permissions
  var btStatus = await Permission.bluetoothScan.request();
  var connectStatus = await Permission.bluetoothConnect.request();
  var locationStatus = await Permission.locationWhenInUse.request();

  // Request storage permission if writing outside app sandbox
  var storageStatus = await Permission.storage.request();

  return btStatus.isGranted &&
         connectStatus.isGranted &&
         locationStatus.isGranted &&
         storageStatus.isGranted;
}

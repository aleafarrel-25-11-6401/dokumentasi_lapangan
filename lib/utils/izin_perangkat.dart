import 'package:permission_handler/permission_handler.dart';

/// Hasil pemeriksaan izin akses perangkat.
enum StatusIzin { diizinkan, ditolak, ditolakPermanen }

/// Meminta izin kamera. Dipanggil hanya saat pengguna
/// benar-benar memilih mengambil foto dari kamera.
Future<StatusIzin> mintaIzinKamera() async {
  final status = await Permission.camera.request();
  return _petakanStatus(status);
}

/// Meminta izin galeri/foto. Dipanggil hanya saat pengguna
/// benar-benar memilih foto dari galeri.
Future<StatusIzin> mintaIzinGaleri() async {
  var status = await Permission.photos.request();
  if (status.isGranted || status.isLimited) {
    return _petakanStatus(status);
  }
  
  var storageStatus = await Permission.storage.request();
  if (storageStatus.isGranted || storageStatus.isLimited) {
    return _petakanStatus(storageStatus);
  }

  // Jika photos tidak didukung, biasanya akan return permanentlyDenied di OS lama,
  // maka kita cek hasil storageStatus.
  return _petakanStatus(storageStatus);
}

StatusIzin _petakanStatus(PermissionStatus status) {
  if (status.isGranted || status.isLimited) {
    return StatusIzin.diizinkan;
  }
  if (status.isPermanentlyDenied || status.isRestricted) {
    return StatusIzin.ditolakPermanen;
  }
  return StatusIzin.ditolak;
}

Future<void> bukaPengaturanAplikasi() async {
  await openAppSettings();
}

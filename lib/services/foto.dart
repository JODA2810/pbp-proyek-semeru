import 'dart:convert';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:image_picker/image_picker.dart';

// Fitur perangkat: kamera hanya di Android/iOS. Platform lain memakai
// pemilih berkas sebagai fallback.
bool get adaKamera =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Ambil foto lewat kamera/galeri, kembalikan base64.
/// Null jika pengguna membatalkan. Melempar exception jika gagal
/// (ditangani pemanggil untuk menampilkan pesan).
Future<String?> ambilFotoBase64() async {
  final f = await ImagePicker().pickImage(
    source: adaKamera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 600,
    imageQuality: 60,
  );
  if (f == null) return null;
  final bytes = await f.readAsBytes();
  return base64Encode(bytes);
}

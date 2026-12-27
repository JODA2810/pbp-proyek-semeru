import 'package:flutter/material.dart';

import 'app.dart';
import 'services/auth_service.dart';

export 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Muat daftar pengguna & sesi login terakhir sebelum UI tampil,
  // jadi tidak ada kedipan layar login saat sudah pernah masuk.
  await AuthService.instance.init();
  runApp(const DapurCerdasApp());
}
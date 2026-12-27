import 'package:flutter/material.dart';

import 'screens/stok/halaman_stok.dart';
import 'widgets/auth_gate.dart';

class DapurCerdasApp extends StatelessWidget {
  const DapurCerdasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DapurCerdas',
      home: AuthGate(builder: (_) => const HalamanStok()),
    );
  }
}

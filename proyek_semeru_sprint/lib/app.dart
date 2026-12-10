import 'package:flutter/material.dart';

import 'screens/stok/halaman_stok.dart';

class DapurCerdasApp extends StatelessWidget {
  const DapurCerdasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'DapurCerdas', home: HalamanStok());
  }
}

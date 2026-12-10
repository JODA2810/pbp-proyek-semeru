import 'package:flutter/material.dart';

/// Layar placeholder (skeleton) untuk fitur yang belum diisi.
class LayarKosong extends StatelessWidget {
  final String judul;
  const LayarKosong(this.judul, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(child: Text('$judul (isi menyusul di sprint 2)')),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/bahan.dart';

/// Pilihan dari dialog stok masuk/keluar.
class HasilTransaksi {
  final String jenis; // 'masuk' | 'keluar'
  final double jumlah;
  const HasilTransaksi(this.jenis, this.jumlah);
}

/// Dialog catat stok masuk/keluar untuk [b]. Null jika dialog ditutup
/// tanpa memilih (nilai tidak valid ditangani pemanggil seperti semula).
Future<HasilTransaksi?> tampilkanFormTransaksi(
  BuildContext context,
  Bahan b,
) async {
  final jml = TextEditingController();
  final hasil = await showDialog<HasilTransaksi>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(b.nama),
      content: TextField(
        controller: jml,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: 'Jumlah (${b.satuan})'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(
            ctx,
            HasilTransaksi('keluar', double.tryParse(jml.text) ?? 0),
          ),
          child: const Text('Keluar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(
            ctx,
            HasilTransaksi('masuk', double.tryParse(jml.text) ?? 0),
          ),
          child: const Text('Masuk'),
        ),
      ],
    ),
  );
  jml.dispose();
  return hasil;
}

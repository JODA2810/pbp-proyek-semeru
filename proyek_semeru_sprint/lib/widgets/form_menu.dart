import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/menu_makanan.dart';

/// Hasil form menu yang valid dari dialog.
class HasilFormMenu {
  final String nama;
  final int harga;
  const HasilFormMenu({required this.nama, required this.harga});
}

/// Dialog tambah menu ([awal] null) atau ubah menu ([awal] terisi).
/// Mengembalikan null jika dibatalkan.
Future<HasilFormMenu?> tampilkanFormMenu(
  BuildContext context, {
  MenuMakanan? awal,
}) async {
  final nama = TextEditingController(text: awal?.nama ?? '');
  final harga = TextEditingController(
    text: awal == null ? '' : '${awal.harga}',
  );

  final hasil = await showDialog<HasilFormMenu>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(awal == null ? 'Tambah menu' : 'Ubah menu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nama,
              decoration: const InputDecoration(labelText: 'Nama menu'),
            ),
            TextField(
              controller: harga,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Harga jual (Rp)',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final h = int.tryParse(harga.text) ?? 0;
            if (nama.text.trim().isEmpty || h <= 0) return;
            Navigator.pop(ctx, HasilFormMenu(nama: nama.text.trim(), harga: h));
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );

  nama.dispose();
  harga.dispose();
  return hasil;
}

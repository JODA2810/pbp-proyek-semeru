import 'package:flutter/material.dart';

/// Dialog konfirmasi hapus generik. Mengembalikan true jika pengguna
/// menekan 'Hapus'.
Future<bool> tanyaHapusDialog(
  BuildContext context, {
  required String judul,
  required String isi,
}) async {
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ya == true;
}

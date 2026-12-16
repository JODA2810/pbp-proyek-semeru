import 'package:flutter/material.dart';

import '../models/menu_makanan.dart';
import '../utils/format.dart';

/// Dialog konfirmasi bayar kasir. Mengembalikan true jika pengguna
/// menekan 'Bayar'.
Future<bool> tampilkanDialogBayar(
  BuildContext context, {
  required List<(MenuMakanan, int)> items,
  required int total,
}) async {
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Bayar?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in items)
              Text('${e.$1.nama} x${e.$2} — ${rupiah(e.$1.harga * e.$2)}'),
            const SizedBox(height: 8),
            Text(
              'Total: ${rupiah(total)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Bayar'),
        ),
      ],
    ),
  );
  return ya == true;
}

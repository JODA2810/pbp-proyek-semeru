import 'package:flutter/material.dart';

import '../models/bahan.dart';
import '../models/menu_makanan.dart';
import '../models/resep_item.dart';
import '../utils/format.dart';

/// Hasil form menu yang valid dari dialog, termasuk resepnya.
class HasilFormMenu {
  final String nama;
  final int harga;
  final List<ResepItem> resep;
  const HasilFormMenu({
    required this.nama,
    required this.harga,
    this.resep = const [],
  });
}

/// Satu baris bahan resep yang sedang diedit dalam dialog.
class _BarisResep {
  int? bahanId;
  final takaran = TextEditingController();
}

_BarisResep _barisDari(ResepItem? r) {
  final b = _BarisResep()..bahanId = r?.bahanId;
  if (r != null) b.takaran.text = fmt(r.jumlah);
  return b;
}

/// Dialog tambah menu ([awal] null) atau ubah menu ([awal] terisi).
/// [daftarBahan] menjadi pilihan untuk baris-baris resep.
/// Mengembalikan null jika dibatalkan.
Future<HasilFormMenu?> tampilkanFormMenu(
  BuildContext context, {
  MenuMakanan? awal,
  required List<Bahan> daftarBahan,
}) async {
  final nama = TextEditingController(text: awal?.nama ?? '');
  final harga = TextEditingController(
    text: awal == null ? '' : formatAngkaRibuan(awal.harga),
  );
  final barisResep = <_BarisResep>[
    for (final r in awal?.resep ?? const <ResepItem>[]) _barisDari(r),
  ];
  // Semua baris yang pernah dibuat, supaya controller baris yang sudah
  // dihapus dari dialog tetap bisa di-dispose setelah dialog tertutup.
  final semuaBaris = List<_BarisResep>.of(barisResep);

  Bahan? bahanById(int? id) {
    for (final b in daftarBahan) {
      if (b.id == id) return b;
    }
    return null;
  }

  void pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  final hasil = await showDialog<HasilFormMenu>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: Text(awal == null ? 'Tambah menu' : 'Ubah menu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama menu'),
              ),
              TextField(
                controller: harga,
                keyboardType: TextInputType.number,
                inputFormatters: const [PemformatRibuan()],
                decoration: const InputDecoration(
                  labelText: 'Harga jual (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Resep (bahan per porsi)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (daftarBahan.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Belum ada bahan. Tambah bahan dulu di halaman Bahan.',
                  ),
                )
              else ...[
                for (final (i, baris) in barisResep.indexed)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<int>(
                          initialValue: baris.bahanId,
                          hint: const Text('Bahan'),
                          decoration: const InputDecoration(labelText: 'Bahan'),
                          items: [
                            for (final b in daftarBahan)
                              DropdownMenuItem(
                                value: b.id,
                                child: Text('${b.nama} (${b.satuan})'),
                              ),
                          ],
                          onChanged: (v) => setDialog(() => baris.bahanId = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: baris.takaran,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText:
                                'Takaran${bahanById(baris.bahanId) != null ? ' (${bahanById(baris.bahanId)!.satuan})' : ''}',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus baris',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            setDialog(() => barisResep.removeAt(i)),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => setDialog(() {
                    final b = _barisDari(null);
                    barisResep.add(b);
                    semuaBaris.add(b);
                  }),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah bahan resep'),
                ),
              ],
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
              final h = parseRupiah(harga.text);
              if (nama.text.trim().isEmpty || h <= 0) return;
              final resep = <ResepItem>[];
              final terpakai = <int>{};
              for (final baris in barisResep) {
                final id = baris.bahanId;
                if (id == null) {
                  pesan('Pilih bahan untuk setiap baris resep');
                  return;
                }
                if (!terpakai.add(id)) {
                  pesan('Bahan "${bahanById(id)?.nama}" dipilih dua kali');
                  return;
                }
                final takaran =
                    double.tryParse(
                      baris.takaran.text.trim().replaceAll(',', '.'),
                    ) ??
                    0;
                if (takaran <= 0) {
                  pesan(
                    'Takaran ${bahanById(id)?.nama ?? ''} harus lebih dari 0',
                  );
                  return;
                }
                resep.add(ResepItem(bahanId: id, jumlah: takaran));
              }
              Navigator.pop(
                ctx,
                HasilFormMenu(nama: nama.text.trim(), harga: h, resep: resep),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );

  nama.dispose();
  harga.dispose();
  for (final b in semuaBaris) {
    b.takaran.dispose();
  }
  return hasil;
}

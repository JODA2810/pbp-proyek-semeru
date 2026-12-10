import 'package:flutter/material.dart';

import '../models/bahan.dart';
import '../models/kategori.dart';
import '../utils/format.dart';
import '../utils/tanggal.dart';

/// Hasil form bahan yang valid dari dialog.
class HasilFormBahan {
  final String nama;
  final String satuan;
  final double jumlah;
  final double batasMinimum;
  final int? kategoriId;
  final DateTime kedaluwarsa;
  const HasilFormBahan({
    required this.nama,
    required this.satuan,
    required this.jumlah,
    required this.batasMinimum,
    required this.kategoriId,
    required this.kedaluwarsa,
  });
}

/// Dialog tambah bahan ([awal] null) atau ubah bahan ([awal] terisi).
/// Mengembalikan null jika dibatalkan.
Future<HasilFormBahan?> tampilkanFormBahan(
  BuildContext context, {
  Bahan? awal,
  required List<Kategori> kategori,
}) async {
  final nama = TextEditingController(text: awal?.nama ?? '');
  final satuan = TextEditingController(text: awal?.satuan ?? '');
  final jumlah = TextEditingController(
    text: awal == null ? '0' : fmt(awal.jumlah),
  );
  final batas = TextEditingController(
    text: awal == null ? '0' : fmt(awal.batasMinimum),
  );
  int? kat = awal?.kategoriId;
  DateTime? tgl = awal?.kedaluwarsa;

  final hasil = await showDialog<HasilFormBahan>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: Text(awal == null ? 'Tambah bahan' : 'Ubah bahan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
              TextField(
                controller: satuan,
                decoration: InputDecoration(
                  labelText: awal == null ? 'Satuan (kg/liter/pcs)' : 'Satuan',
                ),
              ),
              TextField(
                controller: jumlah,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: awal == null ? 'Jumlah awal' : 'Jumlah',
                ),
              ),
              TextField(
                controller: batas,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Batas minimum'),
              ),
              DropdownButtonFormField<int>(
                initialValue: kat,
                hint: const Text('Kategori'),
                items: [
                  for (final k in kategori)
                    DropdownMenuItem(value: k.id, child: Text(k.nama)),
                ],
                onChanged: (v) => kat = v,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(
                  tgl == null
                      ? 'Tanggal kedaluwarsa (wajib diisi)'
                      : 'Kedaluwarsa: ${tanggal(tgl!)}',
                ),
                trailing: tgl == null
                    ? null
                    : IconButton(
                        tooltip: 'Hapus tanggal',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setDialog(() => tgl = null),
                      ),
                onTap: () async {
                  final pilih = await showDatePicker(
                    context: ctx,
                    initialDate:
                        tgl ?? DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (pilih != null) setDialog(() => tgl = pilih);
                },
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
              final j = double.tryParse(jumlah.text) ?? -1;
              final m = double.tryParse(batas.text) ?? -1;
              if (nama.text.trim().isEmpty ||
                  satuan.text.trim().isEmpty ||
                  j < 0 ||
                  m < 0) {
                return;
              }
              if (tgl == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tanggal kedaluwarsa wajib diisi'),
                  ),
                );
                return;
              }
              Navigator.pop(
                ctx,
                HasilFormBahan(
                  nama: nama.text.trim(),
                  satuan: satuan.text.trim(),
                  jumlah: j,
                  batasMinimum: m,
                  kategoriId: kat,
                  kedaluwarsa: tgl!,
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );

  nama.dispose();
  satuan.dispose();
  jumlah.dispose();
  batas.dispose();
  return hasil;
}

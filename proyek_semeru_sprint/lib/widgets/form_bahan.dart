import 'package:flutter/material.dart';

import '../models/bahan.dart';
import '../models/kategori.dart';
import '../services/penyimpanan_kategori.dart';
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

  /// Kategori baru yang dibuat dari form ini (sudah tersimpan), bila ada.
  final Kategori? kategoriBaru;
  const HasilFormBahan({
    required this.nama,
    required this.satuan,
    required this.jumlah,
    required this.batasMinimum,
    required this.kategoriId,
    required this.kedaluwarsa,
    this.kategoriBaru,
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
  const satuanLainnya = 'Lainnya…';
  final satuanBebas = TextEditingController(
    text: (awal != null && !daftarSatuan.contains(awal.satuan))
        ? awal.satuan
        : '',
  );
  String? satuanPilihan = awal == null
      ? null
      : (daftarSatuan.contains(awal.satuan) ? awal.satuan : satuanLainnya);
  final jumlah = TextEditingController(
    text: awal == null ? '0' : fmt(awal.jumlah),
  );
  final batas = TextEditingController(
    text: awal == null ? '0' : fmt(awal.batasMinimum),
  );
  int? kat = awal?.kategoriId;
  DateTime? tgl = awal?.kedaluwarsa;
  final kategoriLokal = List<Kategori>.of(kategori);
  Kategori? kategoriBaru;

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
              DropdownButtonFormField<String>(
                initialValue: satuanPilihan,
                decoration: const InputDecoration(labelText: 'Satuan'),
                hint: const Text('Pilih satuan'),
                items: [
                  for (final s in daftarSatuan)
                    DropdownMenuItem(value: s, child: Text(s)),
                  const DropdownMenuItem(
                    value: satuanLainnya,
                    child: Text(satuanLainnya),
                  ),
                ],
                onChanged: (v) => setDialog(() => satuanPilihan = v),
              ),
              if (satuanPilihan == satuanLainnya)
                TextField(
                  controller: satuanBebas,
                  decoration: const InputDecoration(
                    labelText: 'Satuan lainnya',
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
                // Key berubah bila pilihan diganti programatis (kategori baru).
                key: ValueKey('kategori-$kat-${kategoriLokal.length}'),
                initialValue: kat,
                hint: const Text('Kategori'),
                items: [
                  for (final k in kategoriLokal)
                    DropdownMenuItem(value: k.id, child: Text(k.nama)),
                ],
                onChanged: (v) => setDialog(() => kat = v),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah kategori baru'),
                  onPressed: () async {
                    final entri = await _dialogKategoriBaru(
                      ctx,
                      sudahAda: kategoriLokal,
                    );
                    if (!ctx.mounted || entri == null) return;
                    if (entri.id != 0) {
                      // Nama sudah ada: langsung pilih kategori yang itu.
                      setDialog(() => kat = entri.id);
                      return;
                    }
                    final semua = await muatKategori();
                    final baru = Kategori(
                      idKategoriBerikutnya(semua),
                      entri.nama,
                      entri.warna,
                    );
                    semua.add(baru);
                    await simpanKategori(semua);
                    if (!ctx.mounted) return;
                    kategoriBaru = baru;
                    setDialog(() {
                      kategoriLokal.add(baru);
                      kat = baru.id;
                    });
                  },
                ),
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
              final satuan = satuanPilihan == satuanLainnya
                  ? satuanBebas.text.trim()
                  : (satuanPilihan ?? '');
              if (nama.text.trim().isEmpty || j < 0 || m < 0) {
                return;
              }
              if (satuan.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Satuan wajib dipilih/diisi')),
                );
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
                  satuan: satuan,
                  jumlah: j,
                  batasMinimum: m,
                  kategoriId: kat,
                  kedaluwarsa: tgl!,
                  kategoriBaru: kategoriBaru,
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
  satuanBebas.dispose();
  jumlah.dispose();
  batas.dispose();
  return hasil;
}

/// Dialog kecil untuk kategori baru. Mengembalikan kategori yang sudah
/// ada bila nama yang diketik duplikat, kategori prototipe (id 0) bila
/// baru, atau null bila dibatalkan. Penyimpanan id asli dilakukan pemanggil.
Future<Kategori?> _dialogKategoriBaru(
  BuildContext context, {
  required List<Kategori> sudahAda,
}) async {
  final namaCtrl = TextEditingController();
  Color warnaDipilih = warnaKategoriBerikutnya(sudahAda);

  final hasil = await showDialog<Kategori>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Kategori baru'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: namaCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nama kategori'),
              ),
              const SizedBox(height: 12),
              const Text('Warna'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in paletWarnaKategori)
                    GestureDetector(
                      onTap: () => setDialog(() => warnaDipilih = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: c == warnaDipilih
                              ? Border.all(color: Colors.black, width: 2)
                              : null,
                        ),
                        child: c == warnaDipilih
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                ],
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
              final nama = namaCtrl.text.trim();
              if (nama.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nama kategori wajib diisi')),
                );
                return;
              }
              for (final k in sudahAda) {
                if (k.nama.toLowerCase() == nama.toLowerCase()) {
                  Navigator.pop(ctx, k);
                  return;
                }
              }
              Navigator.pop(ctx, Kategori(0, nama, warnaDipilih));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  namaCtrl.dispose();
  return hasil;
}

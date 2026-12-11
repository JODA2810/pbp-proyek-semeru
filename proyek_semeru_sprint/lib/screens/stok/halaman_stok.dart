import 'dart:convert';

import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/kategori.dart';
import '../../models/transaksi.dart';
import '../../services/foto.dart';
import '../../services/penyimpanan_kategori.dart';
import '../../services/penyimpanan_stok.dart';
import '../../utils/format.dart';
import '../../utils/tanggal.dart';
import '../../widgets/dialog_hapus.dart';
import '../../widgets/form_bahan.dart';
import '../../widgets/form_transaksi.dart';
import '../../widgets/panel_detail_bahan.dart';
import '../kasir/halaman_kasir.dart';
import '../kasir/halaman_menu.dart';
import '../keuangan/halaman_keuangan.dart';
import '../layar_kosong.dart';
import 'halaman_riwayat.dart';

// ---------- Halaman stok ----------
class HalamanStok extends StatefulWidget {
  const HalamanStok({super.key});

  @override
  State<HalamanStok> createState() => _HalamanStokState();
}

class _HalamanStokState extends State<HalamanStok> {
  List<Kategori> kategori = [];

  List<Bahan> daftarBahan = [];
  List<Transaksi> riwayat = [];
  int nextId = 4;
  String filter = 'semua';
  String cari = '';
  Bahan? dipilih;
  bool memuat = true;
  final TextEditingController cariCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    muat();
  }

  @override
  void dispose() {
    cariCtrl.dispose();
    super.dispose();
  }

  // ---------- Penyimpanan lokal ----------
  Future<void> muat() async {
    final hasil = await muatStok();
    final daftarKategori = await muatKategori();
    if (!mounted) return;
    setState(() {
      daftarBahan = hasil.daftarBahan;
      riwayat = hasil.riwayat;
      nextId = hasil.nextId;
      kategori = daftarKategori;
      memuat = false;
    });
  }

  /// Muat ulang kategori saja (mis. setelah kategori baru dibuat di form).
  Future<void> muatUlangKategori() async {
    final daftarKategori = await muatKategori();
    if (!mounted) return;
    setState(() => kategori = daftarKategori);
  }

  Future<void> simpan() =>
      simpanStok(daftarBahan: daftarBahan, riwayat: riwayat, nextId: nextId);

  Kategori? cariKategori(int? id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return null;
  }

  Future<void> ambilFoto(Bahan b) async {
    try {
      final base64 = await ambilFotoBase64();
      if (base64 == null) return;
      if (!mounted) return;
      setState(() => b.foto = base64);
      simpan();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto tidak bisa diambil')));
    }
  }

  // ---------- Pencarian + filter ----------
  List<Bahan> get tampil {
    final sekarang = DateTime.now();
    final kata = cari.trim().toLowerCase();
    return daftarBahan.where((b) {
      if (kata.isNotEmpty) {
        final namaKat = cariKategori(b.kategoriId)?.nama.toLowerCase() ?? '';
        if (!b.nama.toLowerCase().contains(kata) && !namaKat.contains(kata)) {
          return false;
        }
      }
      switch (filter) {
        case 'menipis':
          return b.menipis;
        case 'kedaluwarsa':
          return b.kedaluwarsa != null &&
              b.kedaluwarsa!.difference(sekarang).inHours <= 7 * 24;
        default:
          return true;
      }
    }).toList();
  }

  Future<void> formTambah() async {
    final hasil = await tampilkanFormBahan(context, kategori: kategori);
    if (hasil == null || !mounted) return;
    if (hasil.kategoriBaru != null) await muatUlangKategori();
    if (!mounted) return;
    setState(() {
      daftarBahan.add(
        Bahan(
          id: nextId++,
          nama: hasil.nama,
          satuan: hasil.satuan,
          jumlah: hasil.jumlah,
          batasMinimum: hasil.batasMinimum,
          kategoriId: hasil.kategoriId,
          kedaluwarsa: hasil.kedaluwarsa,
        ),
      );
    });
    simpan();
  }

  Future<void> formUbah(Bahan b) async {
    final hasil = await tampilkanFormBahan(
      context,
      awal: b,
      kategori: kategori,
    );
    if (hasil == null || !mounted) return;
    if (hasil.kategoriBaru != null) await muatUlangKategori();
    if (!mounted) return;
    setState(() {
      b.nama = hasil.nama;
      b.satuan = hasil.satuan;
      b.jumlah = hasil.jumlah;
      b.batasMinimum = hasil.batasMinimum;
      b.kategoriId = hasil.kategoriId;
      b.kedaluwarsa = hasil.kedaluwarsa;
    });
    simpan();
  }

  void catat(Bahan b, String jenis, double jml) {
    if (jml <= 0) return;
    if (jenis == 'keluar' && jml > b.jumlah) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stok tidak cukup (tersedia ${fmt(b.jumlah)}, diminta ${fmt(jml)})',
          ),
        ),
      );
      return;
    }
    setState(() {
      b.jumlah += jenis == 'masuk' ? jml : -jml;
      riwayat.insert(
        0,
        Transaksi(b.id, b.nama, jenis, jml, DateTime.now(), satuan: b.satuan),
      );
    });
    simpan();
  }

  void hapusBahan(Bahan b) {
    setState(() {
      daftarBahan.remove(b);
      riwayat.removeWhere((t) => t.bahanId == b.id);
      if (dipilih == b) dipilih = null;
    });
    simpan();
  }

  Future<bool> tanyaHapus(Bahan b) => tanyaHapusDialog(
    context,
    judul: 'Hapus bahan?',
    isi: 'Bahan "${b.nama}" dan riwayat transaksinya akan dihapus.',
  );

  Future<void> konfirmasiHapus(Bahan b) async {
    if (await tanyaHapus(b) && mounted) hapusBahan(b);
  }

  Future<void> formTransaksi(Bahan b) async {
    final hasil = await tampilkanFormTransaksi(context, b);
    if (hasil == null) return;
    catat(b, hasil.jenis, hasil.jumlah);
  }

  Widget panelDetail() {
    final b = dipilih;
    if (b == null || !daftarBahan.contains(b)) {
      return const Center(child: Text('Pilih bahan di sebelah kiri'));
    }
    return PanelDetailBahan(
      bahan: b,
      kategori: cariKategori(b.kategoriId),
      onCatat: () => formTransaksi(b),
      onUbah: () => formUbah(b),
      onFoto: () => ambilFoto(b),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (memuat) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final data = tampil;
    return Scaffold(
      appBar: AppBar(
        title: const Text('DapurCerdas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    HalamanRiwayat(riwayat, daftarBahan: daftarBahan),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('DapurCerdas')),
            ListTile(
              title: const Text('Menu & Resep'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HalamanMenu()),
                );
              },
            ),
            ListTile(
              title: const Text('Kasir'),
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HalamanKasir()),
                );
                // Penjualan di kasir memotong stok; muat ulang agar
                // daftar bahan dan riwayat di sini mutakhir.
                if (mounted) muat();
              },
            ),
            ListTile(
              title: const Text('Bahan Terbuang'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LayarKosong('Bahan Terbuang'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: formTambah,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          if (i == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HalamanKeuangan()),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Bahan',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Keuangan',
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final lebar = c.maxWidth >= 600;
          final daftar = Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: TextField(
                  controller: cariCtrl,
                  onChanged: (v) => setState(() => cari = v),
                  decoration: InputDecoration(
                    hintText: 'Cari bahan atau kategori',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: cari.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              cariCtrl.clear();
                              setState(() => cari = '');
                            },
                          ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in ['semua', 'menipis', 'kedaluwarsa'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f),
                            selected: filter == f,
                            onSelected: (_) => setState(() => filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: data.isEmpty
                    ? Center(
                        child: Text(
                          cari.trim().isEmpty
                              ? 'Tidak ada bahan'
                              : 'Tidak ditemukan untuk "$cari"',
                        ),
                      )
                    : ListView.builder(
                        itemCount: data.length,
                        itemBuilder: (context, i) {
                          final b = data[i];
                          final k = cariKategori(b.kategoriId);
                          return Dismissible(
                            key: ValueKey(b.id),
                            background: Container(color: Colors.red),
                            confirmDismiss: (_) => tanyaHapus(b),
                            onDismissed: (_) => hapusBahan(b),
                            child: ListTile(
                              selected: lebar && dipilih == b,
                              leading: GestureDetector(
                                onTap: () => ambilFoto(b),
                                child: b.foto != null
                                    ? CircleAvatar(
                                        backgroundImage: MemoryImage(
                                          base64Decode(b.foto!),
                                        ),
                                      )
                                    : CircleAvatar(
                                        backgroundColor:
                                            k?.warna ?? Colors.grey,
                                        child: const Icon(
                                          Icons.add_a_photo,
                                          size: 18,
                                        ),
                                      ),
                              ),
                              title: Text(b.nama),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k?.nama ?? 'Tanpa kategori'),
                                  if (b.kedaluwarsa != null)
                                    Text(
                                      'Kedaluwarsa ${tanggal(b.kedaluwarsa!)} (${sisaHari(b.kedaluwarsa!)})',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: selisihHari(b.kedaluwarsa!) <= 7
                                            ? Colors.red
                                            : null,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${fmt(b.jumlah)} ${b.satuan}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: b.menipis ? Colors.red : null,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Ubah ${b.nama}',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => formUbah(b),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus ${b.nama}',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => konfirmasiHapus(b),
                                  ),
                                ],
                              ),
                              onTap: () {
                                if (lebar) {
                                  setState(() => dipilih = b);
                                } else {
                                  formTransaksi(b);
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );

          if (!lebar) return daftar;
          return Row(
            children: [
              Expanded(flex: 1, child: daftar),
              const VerticalDivider(width: 1),
              Expanded(flex: 1, child: panelDetail()),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../models/catatan.dart';
import '../../services/penyimpanan_keuangan.dart';
import '../../utils/format.dart';
import '../../utils/tanggal.dart';
import '../../widgets/dialog_hapus.dart';
import '../../widgets/ringkasan_keuangan.dart';

class HalamanKeuangan extends StatefulWidget {
  const HalamanKeuangan({super.key});

  @override
  State<HalamanKeuangan> createState() => _HalamanKeuanganState();
}

class _HalamanKeuanganState extends State<HalamanKeuangan> {
  List<Catatan> catatan = [];
  String filter = 'semua';
  bool memuat = true;

  @override
  void initState() {
    super.initState();
    muat();
  }

  // ---------- Penyimpanan lokal ----------
  Future<void> muat() async {
    final hasil = await muatKeuangan();
    if (!mounted) return;
    setState(() {
      catatan = hasil;
      memuat = false;
    });
  }

  Future<void> simpan() => simpanKeuangan(catatan);

  // ---------- Hitungan ----------
  int get totalMasuk => catatan
      .where((c) => c.jenis == 'masuk')
      .fold(0, (jml, c) => jml + c.jumlah);

  int get totalKeluar => catatan
      .where((c) => c.jenis == 'keluar')
      .fold(0, (jml, c) => jml + c.jumlah);

  int get saldo => totalMasuk - totalKeluar;

  List<Catatan> get tampil {
    final hasil = catatan.where((c) {
      if (filter == 'pemasukan') return c.jenis == 'masuk';
      if (filter == 'pengeluaran') return c.jenis == 'keluar';
      return true;
    }).toList();
    hasil.sort((a, b) => b.tanggal.compareTo(a.tanggal)); // terbaru di atas
    return hasil;
  }

  // ---------- Tambah dan hapus ----------
  Future<void> formTambah() async {
    final jumlah = TextEditingController();
    final ket = TextEditingController();
    String jenis = 'masuk';
    DateTime tanggalPilihan = DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Catat uang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Pemasukan'),
                      selected: jenis == 'masuk',
                      onSelected: (_) => setDialog(() => jenis = 'masuk'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Pengeluaran'),
                      selected: jenis == 'keluar',
                      onSelected: (_) => setDialog(() => jenis = 'keluar'),
                    ),
                  ],
                ),
                TextField(
                  controller: jumlah,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [PemformatRibuan()],
                  decoration: const InputDecoration(
                    labelText: 'Jumlah (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                TextField(
                  controller: ket,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (misal: penjualan, beli susu)',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(
                    'Tanggal: ${tanggalJam(gabungTanggalJam(tanggalPilihan, DateTime.now()))}',
                  ),
                  onTap: () async {
                    final pilih = await showDatePicker(
                      context: ctx,
                      initialDate: tanggalPilihan,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pilih != null) {
                      setDialog(() => tanggalPilihan = pilih);
                    }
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
                final j = parseRupiah(jumlah.text);
                if (j <= 0 || ket.text.trim().isEmpty) return;
                setState(() {
                  catatan.add(
                    Catatan(
                      id: DateTime.now().millisecondsSinceEpoch,
                      jenis: jenis,
                      jumlah: j,
                      keterangan: ket.text.trim(),
                      // Tanggal dari picker + jam sekarang (tanpa pemilih jam).
                      tanggal: gabungTanggalJam(tanggalPilihan, DateTime.now()),
                    ),
                  );
                });
                simpan();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> tanyaHapus(Catatan c) => tanyaHapusDialog(
    context,
    judul: 'Hapus catatan?',
    isi: '"${c.keterangan}" (${rupiah(c.jumlah)}) akan dihapus.',
  );

  void hapus(Catatan c) {
    setState(() => catatan.removeWhere((e) => e.id == c.id));
    simpan();
  }

  // ---------- Tampilan ----------
  @override
  Widget build(BuildContext context) {
    if (memuat) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final data = tampil;
    return Scaffold(
      appBar: AppBar(title: const Text('Keuangan')),
      floatingActionButton: FloatingActionButton(
        onPressed: formTambah,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (i) {
          if (i == 0 && Navigator.canPop(context)) {
            Navigator.pop(context);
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
          final expanded = c.maxWidth >= 840;
          final medium = c.maxWidth >= 600 && !expanded;
          return Column(
            children: [
              (medium || expanded)
                  ? RingkasanBaris(
                      saldo: saldo,
                      totalMasuk: totalMasuk,
                      totalKeluar: totalKeluar,
                    )
                  : KartuRingkasan(
                      saldo: saldo,
                      totalMasuk: totalMasuk,
                      totalKeluar: totalKeluar,
                    ),
              FilterChipsKeuangan(
                filter: filter,
                onPilih: (f) => setState(() => filter = f),
              ),
              Expanded(
                child: data.isEmpty
                    ? const Center(child: Text('Belum ada catatan'))
                    : expanded
                    ? TabelCatatan(
                        data: data,
                        onKonfirmasiHapus: tanyaHapus,
                        onHapus: hapus,
                      )
                    : DaftarCatatan(
                        data: data,
                        onKonfirmasiHapus: tanyaHapus,
                        onHapus: hapus,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

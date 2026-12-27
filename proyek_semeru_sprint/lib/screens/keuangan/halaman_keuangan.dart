import 'package:flutter/material.dart';

import '../../models/catatan.dart';
import '../../services/auth_service.dart';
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

  bool get _owner => AuthService.instance.isOwner;

  @override
  void initState() {
    super.initState();
    muat();
  }

  // ---------- Helper ----------
  void _pesan(String teks) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(teks)));
  }

  /// Catatan otomatis dari kasir (penjualan) diawali teks ini.
  bool _dariKasir(Catatan c) => c.keterangan.startsWith('Penjualan kasir');

  // ---------- Penyimpanan lokal ----------
  Future<void> muat() async {
    try {
      final hasil = await muatKeuangan();
      if (!mounted) return;
      setState(() {
        catatan = hasil;
        memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => memuat = false);
      _pesan('Gagal memuat data keuangan');
    }
  }

  Future<bool> _simpan() async {
    try {
      await simpanKeuangan(catatan);
      return true;
    } catch (_) {
      _pesan('Gagal menyimpan, coba lagi');
      return false;
    }
  }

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
    String? error;

    final baru = await showDialog<Catatan>(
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
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [PemformatRibuan()],
                  decoration: const InputDecoration(
                    labelText: 'Jumlah (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                TextField(
                  controller: ket,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (misal: beli susu)',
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
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                      ),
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
            FilledButton(
              onPressed: () {
                final j = parseRupiah(jumlah.text);
                if (j <= 0) {
                  setDialog(() => error = 'Jumlah harus lebih dari 0');
                  return;
                }
                if (ket.text.trim().isEmpty) {
                  setDialog(() => error = 'Keterangan wajib diisi');
                  return;
                }
                Navigator.pop(
                  ctx,
                  Catatan(
                    id: DateTime.now().millisecondsSinceEpoch,
                    jenis: jenis,
                    jumlah: j,
                    keterangan: ket.text.trim(),
                    // Tanggal dari picker + jam sekarang.
                    tanggal: gabungTanggalJam(tanggalPilihan, DateTime.now()),
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    jumlah.dispose();
    ket.dispose();
    if (baru == null || !mounted) return;

    setState(() => catatan.add(baru));
    if (await _simpan()) {
      _pesan('Catatan disimpan');
    } else if (mounted) {
      // Batalkan dari layar supaya tidak beda dengan data tersimpan.
      setState(() => catatan.removeWhere((e) => e.id == baru.id));
    }
  }

  Future<bool> tanyaHapus(Catatan c) => tanyaHapusDialog(
    context,
    judul: 'Hapus catatan?',
    isi: _dariKasir(c)
        ? '"${c.keterangan}" (${rupiah(c.jumlah)}) adalah catatan penjualan '
              'otomatis dari kasir. Menghapusnya akan mengurangi pemasukan '
              'dan tidak mengembalikan stok. Lanjutkan?'
        : '"${c.keterangan}" (${rupiah(c.jumlah)}) akan dihapus.',
  );

  void hapus(Catatan c) {
    final indeks = catatan.indexWhere((e) => e.id == c.id);
    if (indeks < 0) return;
    setState(() => catatan.removeAt(indeks));
    _simpan().then((ok) {
      if (ok) {
        _pesan('Catatan dihapus');
      } else if (mounted) {
        // Gagal simpan: kembalikan catatan ke posisi semula.
        setState(() => catatan.insert(indeks, c));
      }
    });
  }

  // ---------- Tampilan ----------
  Widget _kosong() {
    final tema = Theme.of(context);
    final adaFilter = filter != 'semua' && catatan.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 64, color: tema.disabledColor),
            const SizedBox(height: 12),
            Text(adaFilter
                ? 'Tidak ada catatan untuk filter ini'
                : 'Belum ada catatan'),
            const SizedBox(height: 4),
            Text(
              adaFilter
                  ? 'Coba pilih filter lain.'
                  : 'Pemasukan dari kasir muncul otomatis.\n'
                        'Tekan Tambah untuk mencatat pengeluaran.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pengaman: halaman keuangan khusus owner.
    if (!_owner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Keuangan')),
        body: const Center(
          child: Text('Hanya owner yang bisa melihat keuangan'),
        ),
      );
    }
    if (memuat) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final data = tampil;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keuangan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: muat,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: formTambah,
        icon: const Icon(Icons.add),
        label: const Text('Catat'),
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
                    ? _kosong()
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
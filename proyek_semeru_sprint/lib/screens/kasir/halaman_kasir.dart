import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/menu_makanan.dart';
import '../../services/auth_service.dart';
import '../../services/penyimpanan_keuangan.dart';
import '../../services/penyimpanan_menu.dart';
import '../../services/penyimpanan_stok.dart';
import '../../services/potong_stok_resep.dart';
import '../../utils/format.dart';
import '../../widgets/dialog_bayar.dart';
import '../../widgets/keranjang.dart';
import 'halaman_menu.dart';

// ---------- Kasir ----------
class HalamanKasir extends StatefulWidget {
  /// Opsional. Kalau kosong, diambil otomatis dari sesi login.
  final bool? isOwner;

  const HalamanKasir({super.key, this.isOwner});

  @override
  State<HalamanKasir> createState() => _HalamanKasirState();
}

class _HalamanKasirState extends State<HalamanKasir> {
  List<MenuMakanan> daftarMenu = [];
  List<Bahan> daftarBahan = []; // dipakai untuk status Habis
  final Map<int, int> keranjang = {}; // menuId -> jumlah
  final cariCtrl = TextEditingController();
  String cari = '';
  bool memuat = true;
  bool memproses = false;
  bool _mengecekStok = false; // cegah tap beruntun saat cek stok

  bool get _owner => widget.isOwner ?? AuthService.instance.isOwner;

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

  // ---------- Helper ----------
  void _pesan(String teks) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(teks)));
  }

  /// Muat menu aktif + stok terbaru.
  Future<void> muat() async {
    final hasilMenu = await muatMenu();
    final stok = await muatStok();
    if (!mounted) return;
    final aktif = hasilMenu.where((m) => m.aktif).toList();
    setState(() {
      daftarMenu = aktif;
      daftarBahan = stok.daftarBahan;
      keranjang.removeWhere((id, _) => !aktif.any((m) => m.id == id));
      memuat = false;
    });
  }

  MenuMakanan? cariMenu(int id) {
    for (final m in daftarMenu) {
      if (m.id == id) return m;
    }
    return null;
  }

  List<(MenuMakanan, int)> get itemKeranjang => keranjang.entries
      .map((e) => (cariMenu(e.key), e.value))
      .where((e) => e.$1 != null && e.$2 > 0)
      .map((e) => (e.$1!, e.$2))
      .toList();

  int get total => itemKeranjang.fold(0, (jml, e) => jml + e.$1.harga * e.$2);

  // ---------- Keranjang ----------
  /// Cek stok SEBELUM menu masuk keranjang.
  Future<void> tambah(MenuMakanan m) async {
    if (_mengecekStok) return;
    _mengecekStok = true;
    try {
      final stok = await muatStok();
      if (!mounted) return;
      final jumlahBaru = (keranjang[m.id] ?? 0) + 1;

      // 1) Cek menu ini sendiri, pesannya jelas bahan mana yang kurang.
      if (!m.bisaDibuat(stok.daftarBahan, porsi: jumlahBaru)) {
        final kurang = m.bahanKurang(stok.daftarBahan, porsi: jumlahBaru);
        _pesan(
          kurang.isEmpty
              ? '${m.nama} tidak tersedia'
              : '${m.nama} tidak bisa ditambah. Bahan kurang: ${kurang.join(', ')}',
        );
        return;
      }

      // 2) Cek gabungan seluruh keranjang (bahan bisa dipakai bersama
      //    oleh beberapa menu).
      final simulasi = <(MenuMakanan, int)>[
        for (final e in itemKeranjang)
          if (e.$1.id != m.id) e,
        (m, jumlahBaru),
      ];
      final gagal = validasiPotongStok(simulasi, stok.daftarBahan);
      if (gagal != null) {
        _pesan('${m.nama}: $gagal');
        return;
      }

      setState(() {
        daftarBahan = stok.daftarBahan;
        keranjang[m.id] = jumlahBaru;
      });
    } finally {
      _mengecekStok = false;
    }
  }

  void kurang(MenuMakanan m) {
    setState(() {
      final q = (keranjang[m.id] ?? 0) - 1;
      if (q <= 0) {
        keranjang.remove(m.id);
      } else {
        keranjang[m.id] = q;
      }
    });
  }

  Future<void> kosongkan() async {
    if (keranjang.isEmpty) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua pesanan di keranjang akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
    if (ya == true && mounted) setState(() => keranjang.clear());
  }

  // ---------- Navigasi & akun ----------
  Future<void> bukaKelolaMenu() async {
    if (!_owner) {
      _pesan('Hanya owner yang bisa mengelola menu');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HalamanMenu()),
    );
    if (mounted) await muat();
  }

  Future<void> keluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: Text(
          keranjang.isEmpty
              ? 'Kamu akan kembali ke halaman login.'
              : 'Keranjang yang belum dibayar akan hilang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true) await AuthService.instance.logout();
  }

  // ---------- Pembayaran ----------
  Future<void> bayar() async {
    if (itemKeranjang.isEmpty || memproses) return;
    final items = itemKeranjang;
    final t = total;

    // Cek ulang stok terbaru (bisa berubah sejak item ditambahkan).
    final stok = await muatStok();
    if (!mounted) return;
    final gagal = validasiPotongStok(items, stok.daftarBahan);
    if (gagal != null) {
      _pesan('Tidak bisa membayar: $gagal');
      return;
    }

    final ya = await tampilkanDialogBayar(context, items: items, total: t);
    if (ya != true || !mounted) return;

    setState(() => memproses = true);
    try {
      // Nama & jumlah disimpan sebagai teks (snapshot), jadi riwayat
      // tetap utuh walau menu/bahan nanti dihapus.
      final kasir = AuthService.instance.pengguna?.nama;
      final ket =
          'Penjualan kasir: ${items.map((e) => '${e.$1.nama} x${e.$2}').join(', ')}'
          '${kasir != null ? ' (oleh $kasir)' : ''}';

      final transaksiBaru = potongStokResep(
        items,
        stok.daftarBahan,
        tanggal: DateTime.now(),
        keterangan: ket,
      );
      stok.riwayat.insertAll(0, transaksiBaru);
      await simpanStok(
        daftarBahan: stok.daftarBahan,
        riwayat: stok.riwayat,
        nextId: stok.nextId,
      );
      await tambahCatatanKeuangan('masuk', t, ket);

      if (!mounted) return;
      setState(() {
        keranjang.clear();
        daftarBahan = stok.daftarBahan;
      });
      _pesan('Pembayaran berhasil, ${rupiah(t)} masuk ke Keuangan');
    } catch (e) {
      _pesan('Pembayaran gagal disimpan, coba lagi');
    } finally {
      if (mounted) setState(() => memproses = false);
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final daftar = DaftarMenuKasir(
      daftarMenu: daftarMenu,
      keranjang: keranjang,
      cariCtrl: cariCtrl,
      cari: cari,
      onCariChanged: (v) => setState(() => cari = v),
      onBersihkanCari: () {
        cariCtrl.clear();
        setState(() => cari = '');
      },
      onPilihMenu: tambah,
      onKelolaMenu: bukaKelolaMenu,
    );
    final panelKeranjang = KeranjangWidget(
      items: itemKeranjang,
      total: total,
      memproses: memproses,
      onBayar: bayar,
      onKosongkan: kosongkan,
      onTambah: tambah,
      onKurang: kurang,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang menu & stok',
            icon: const Icon(Icons.refresh),
            onPressed: memuat ? null : muat,
          ),
          if (_owner)
            IconButton(
              tooltip: 'Kelola menu',
              icon: const Icon(Icons.restaurant_menu),
              onPressed: bukaKelolaMenu,
            ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: keluar,
          ),
        ],
      ),
      body: memuat
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth < 600) {
                  return Column(
                    children: [
                      Expanded(flex: 3, child: daftar),
                      const Divider(height: 1),
                      Expanded(flex: 2, child: panelKeranjang),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: daftar),
                    const VerticalDivider(width: 1),
                    Expanded(child: panelKeranjang),
                  ],
                );
              },
            ),
    );
  }
}

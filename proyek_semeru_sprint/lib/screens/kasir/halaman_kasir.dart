import 'package:flutter/material.dart';

import '../../models/menu_makanan.dart';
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
  const HalamanKasir({super.key});

  @override
  State<HalamanKasir> createState() => _HalamanKasirState();
}

class _HalamanKasirState extends State<HalamanKasir> {
  List<MenuMakanan> daftarMenu = [];
  final Map<int, int> keranjang = {}; // menuId -> jumlah
  final cariCtrl = TextEditingController();
  String cari = '';
  bool memuat = true;
  bool memproses = false;

  @override
  void dispose() {
    cariCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    muat();
  }

  Future<void> muat() async {
    final hasil = await muatMenu();
    if (!mounted) return;
    setState(() {
      daftarMenu = hasil;
      keranjang.removeWhere((id, _) => !hasil.any((m) => m.id == id));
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

  void tambah(MenuMakanan m) {
    setState(() => keranjang[m.id] = (keranjang[m.id] ?? 0) + 1);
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

  Future<void> bukaKelolaMenu() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HalamanMenu()),
    );
    if (mounted) await muat();
  }

  Future<void> bayar() async {
    if (itemKeranjang.isEmpty || memproses) return;
    final items = itemKeranjang;
    final t = total;

    // Periksa resep & stok dulu; bayar diblokir bila tidak bisa dipotong.
    final stok = await muatStok();
    if (!mounted) return;
    final gagal = validasiPotongStok(items, stok.daftarBahan);
    if (gagal != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(gagal)));
      return;
    }

    final ya = await tampilkanDialogBayar(context, items: items, total: t);
    if (ya != true || !mounted) return;

    setState(() => memproses = true);
    try {
      final ket =
          'Penjualan kasir: ${items.map((e) => '${e.$1.nama} x${e.$2}').join(', ')}';
      // Potong bahan sesuai resep dan catat pengurangannya ke riwayat stok.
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
      setState(() => keranjang.clear());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pembayaran berhasil, ${rupiah(t)} masuk ke Keuangan'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran gagal disimpan')),
      );
    } finally {
      if (mounted) setState(() => memproses = false);
    }
  }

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
      onKosongkan: () => setState(() => keranjang.clear()),
      onTambah: tambah,
      onKurang: kurang,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          IconButton(
            tooltip: 'Kelola menu',
            icon: const Icon(Icons.restaurant_menu),
            onPressed: bukaKelolaMenu,
          ),
        ],
      ),
      body: memuat
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, c) {
                final lebar = c.maxWidth >= 600;
                if (!lebar) {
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

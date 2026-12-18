import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/menu_makanan.dart';
import '../../models/resep_item.dart';
import '../../services/auth_service.dart';
import '../../services/penyimpanan_menu.dart';
import '../../services/penyimpanan_stok.dart';
import '../../utils/format.dart';
import '../../widgets/dialog_hapus.dart';
import '../../widgets/form_menu.dart';

// ---------- Kelola menu ----------
class HalamanMenu extends StatefulWidget {
  const HalamanMenu({super.key});

  @override
  State<HalamanMenu> createState() => _HalamanMenuState();
}

class _HalamanMenuState extends State<HalamanMenu> {
  List<MenuMakanan> daftarMenu = [];
  List<Bahan> daftarBahan = [];
  bool memuat = true;
  bool tampilNonaktif = false;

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

  Future<void> muat() async {
    final hasil = await muatMenu();
    final stok = await muatStok();
    if (!mounted) return;
    setState(() {
      daftarMenu = hasil;
      daftarBahan = stok.daftarBahan;
      memuat = false;
    });
  }

  Future<bool> _simpan() async {
    try {
      await simpanMenu(daftarMenu);
      return true;
    } catch (_) {
      _pesan('Gagal menyimpan menu, coba lagi');
      return false;
    }
  }

  Bahan? cariBahan(int id) {
    for (final b in daftarBahan) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<MenuMakanan> get _tampil => tampilNonaktif
      ? daftarMenu
      : daftarMenu.where((m) => m.aktif).toList();

  int get _jumlahNonaktif => daftarMenu.where((m) => !m.aktif).length;

  // ---------- Aksi ----------
  Future<void> formMenu([MenuMakanan? m]) async {
    // Muat ulang bahan agar pilihan resep selalu mutakhir.
    final stok = await muatStok();
    if (!mounted) return;
    daftarBahan = stok.daftarBahan;

    // Dropdown hanya menampilkan bahan aktif, kecuali bahan yang sudah
    // dipakai resep menu ini (supaya saat edit tidak hilang).
    final dipakai = m?.resep.map((r) => r.bahanId).toSet() ?? <int>{};
    final pilihan = daftarBahan
        .where((b) => b.aktif || dipakai.contains(b.id))
        .toList();

    final hasil = await tampilkanFormMenu(
      context,
      awal: m,
      daftarBahan: pilihan,
    );
    if (hasil == null || !mounted) return;

    // Simpan snapshot nama & satuan bahan di tiap item resep.
    final resepBaru = hasil.resep.map((r) {
      final b = cariBahan(r.bahanId);
      return b == null ? r : ResepItem.dariBahan(b, r.jumlah);
    }).toList();

    setState(() {
      if (m == null) {
        daftarMenu.add(
          MenuMakanan(
            id: DateTime.now().millisecondsSinceEpoch,
            nama: hasil.nama,
            harga: hasil.harga,
            resep: resepBaru,
          ),
        );
      } else {
        m.nama = hasil.nama;
        m.harga = hasil.harga;
        m.resep = resepBaru;
      }
    });
    if (await _simpan()) {
      _pesan(m == null ? 'Menu ditambahkan' : 'Menu diperbarui');
    }
  }

  /// Soft delete: menu hanya dinonaktifkan, riwayat transaksi tetap aman.
  Future<void> nonaktifkanMenu(MenuMakanan m) async {
    final ya = await tanyaHapusDialog(
      context,
      judul: 'Hapus menu?',
      isi: '"${m.nama}" tidak akan tampil di kasir lagi. '
          'Riwayat transaksi lama tetap tersimpan.',
    );
    if (ya != true || !mounted) return;
    setState(m.nonaktifkan);
    if (await _simpan()) _pesan('"${m.nama}" dihapus dari menu');
  }

  Future<void> aktifkanMenu(MenuMakanan m) async {
    setState(m.aktifkanKembali);
    if (await _simpan()) _pesan('"${m.nama}" diaktifkan kembali');
  }

  // ---------- UI ----------
  /// Satu baris per bahan resep; beri tanda kalau bahannya bermasalah.
  Widget _subtitle(MenuMakanan m) {
    final tema = Theme.of(context);
    final merah = TextStyle(color: tema.colorScheme.error);
    final bisa = m.bisaDibuat(daftarBahan);
    final sisa = m.porsiMaksimal(daftarBahan);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rupiah(m.harga)),
        for (final r in m.resep)
          Builder(builder: (_) {
            final b = cariBahan(r.bahanId);
            final bermasalah = b == null || !b.aktif;
            final nama = r.tampilNama(daftarBahan);
            final satuan = r.tampilSatuan(daftarBahan);
            return Text(
              '• $nama: ${fmt(r.jumlah)} $satuan'
              '${bermasalah ? ' (bahan dihapus)' : ''}',
              style: bermasalah ? merah : null,
            );
          }),
        const SizedBox(height: 4),
        if (!m.aktif)
          const Text('Nonaktif')
        else if (m.punyaResep && !bisa)
          Text('Stok habis / bahan kurang', style: merah)
        else if (sisa != null)
          Text('Sisa $sisa porsi'),
      ],
    );
  }

  Widget _kosong() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu,
                size: 64, color: Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            const Text('Belum ada menu'),
            const SizedBox(height: 4),
            const Text(
              'Tambahkan menu beserta resepnya supaya stok bahan\n'
              'otomatis berkurang saat ada penjualan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => formMenu(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah menu'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pengaman: halaman ini khusus owner.
    if (!_owner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menu & Resep')),
        body: const Center(
          child: Text('Hanya owner yang bisa mengelola menu'),
        ),
      );
    }

    final daftar = _tampil;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu & Resep'),
        actions: [
          if (_jumlahNonaktif > 0)
            IconButton(
              tooltip: tampilNonaktif
                  ? 'Sembunyikan menu nonaktif'
                  : 'Tampilkan menu nonaktif ($_jumlahNonaktif)',
              icon: Icon(tampilNonaktif
                  ? Icons.visibility_off_outlined
                  : Icons.inventory_2_outlined),
              onPressed: () =>
                  setState(() => tampilNonaktif = !tampilNonaktif),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => formMenu(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah menu'),
      ),
      body: memuat
          ? const Center(child: CircularProgressIndicator())
          : daftar.isEmpty
              ? _kosong()
              : RefreshIndicator(
                  onRefresh: muat,
                  child: ListView.separated(
                    // Ruang bawah supaya item terakhir tidak tertutup FAB.
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: daftar.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final m = daftar[i];
                      return Opacity(
                        opacity: m.aktif ? 1 : 0.5,
                        child: ListTile(
                          isThreeLine: m.resep.isNotEmpty,
                          leading: const Icon(Icons.restaurant_menu),
                          title: Text(m.nama),
                          subtitle: _subtitle(m),
                          trailing: m.aktif
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Ubah ${m.nama}',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => formMenu(m),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus ${m.nama}',
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => nonaktifkanMenu(m),
                                    ),
                                  ],
                                )
                              : IconButton(
                                  tooltip: 'Aktifkan ${m.nama}',
                                  icon: const Icon(Icons.restore),
                                  onPressed: () => aktifkanMenu(m),
                                ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
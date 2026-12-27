import 'dart:convert';

import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/kategori.dart';
import '../../models/transaksi.dart';
import '../../services/auth_service.dart';
import '../../services/foto.dart';
import '../../services/penyimpanan_kategori.dart';
import '../../services/penyimpanan_menu.dart';
import '../../services/penyimpanan_stok.dart';
import '../../utils/format.dart';
import '../../utils/tanggal.dart';
import '../../widgets/dialog_hapus.dart';
import '../../widgets/form_bahan.dart';
import '../../widgets/form_transaksi.dart';
import '../../widgets/panel_detail_bahan.dart';
import '../auth/kelola_akun.dart';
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
  bool tampilNonaktif = false;
  final TextEditingController cariCtrl = TextEditingController();

  bool get _owner => AuthService.instance.isOwner;

  static const _labelFilter = {
    'semua': 'Semua',
    'menipis': 'Menipis',
    'habis': 'Habis',
    'kedaluwarsa': 'Kedaluwarsa',
  };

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

  Future<bool> simpan() async {
    try {
      await simpanStok(
        daftarBahan: daftarBahan,
        riwayat: riwayat,
        nextId: nextId,
      );
      return true;
    } catch (_) {
      _pesan('Gagal menyimpan, coba lagi');
      return false;
    }
  }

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
      await simpan();
    } catch (e) {
      _pesan('Foto tidak bisa diambil');
    }
  }

  // ---------- Pencarian + filter ----------
  int get _jumlahNonaktif => daftarBahan.where((b) => !b.aktif).length;

  List<Bahan> get tampil {
    final kata = cari.trim().toLowerCase();
    return daftarBahan.where((b) {
      // Bahan yang sudah dihapus disembunyikan, kecuali diminta.
      if (!b.aktif && !tampilNonaktif) return false;
      if (kata.isNotEmpty) {
        final namaKat = cariKategori(b.kategoriId)?.nama.toLowerCase() ?? '';
        if (!b.nama.toLowerCase().contains(kata) && !namaKat.contains(kata)) {
          return false;
        }
      }
      switch (filter) {
        case 'menipis':
          return b.menipis || b.habis;
        case 'habis':
          return b.habis;
        case 'kedaluwarsa':
          return b.sudahKedaluwarsa || b.hampirKedaluwarsa();
        default:
          return true;
      }
    }).toList();
  }

  // ---------- Tambah & ubah (owner) ----------
  Future<void> formTambah() async {
    if (!_owner) return;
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
    if (await simpan()) _pesan('Bahan "${hasil.nama}" ditambahkan');
  }

  Future<void> formUbah(Bahan b) async {
    if (!_owner) return;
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
    if (await simpan()) _pesan('Bahan diperbarui');
  }

  // ---------- Catat stok masuk/keluar ----------
  Future<void> catat(Bahan b, String jenis, double jml) async {
    if (jml <= 0 || !b.aktif) return;
    if (jenis == 'keluar' && !b.stokCukup(jml)) {
      _pesan(
        'Stok tidak cukup (tersedia ${fmt(b.jumlah)}, diminta ${fmt(jml)})',
      );
      return;
    }
    setState(() {
      b.jumlah += jenis == 'masuk' ? jml : -jml;
      if (b.jumlah < 0) b.jumlah = 0; // jaga dari selisih desimal
      riwayat.insert(
        0,
        Transaksi(b.id, b.nama, jenis, jml, DateTime.now(), satuan: b.satuan),
      );
    });
    await simpan();
  }

  // ---------- Hapus = nonaktifkan (soft delete) ----------
  /// Bahan TIDAK dibuang dari daftar dan riwayatnya TIDAK dihapus.
  Future<void> hapusBahan(Bahan b) async {
    setState(() {
      b.nonaktifkan();
      if (dipilih == b) dipilih = null;
    });
    if (await simpan()) _pesan('"${b.nama}" dihapus. Riwayat tetap tersimpan');
  }

  Future<void> aktifkanBahan(Bahan b) async {
    setState(b.aktifkanKembali);
    if (await simpan()) _pesan('"${b.nama}" diaktifkan kembali');
  }

  Future<bool> tanyaHapus(Bahan b) async {
    // Beri tahu kalau bahan ini dipakai resep menu aktif.
    var pesanMenu = '';
    try {
      final menu = await muatMenu();
      final dipakai = menu
          .where((m) => m.aktif && m.resep.any((r) => r.bahanId == b.id))
          .map((m) => m.nama)
          .toList();
      if (dipakai.isNotEmpty) {
        pesanMenu =
            '\n\nBahan ini dipakai di resep: ${dipakai.join(', ')}. '
            'Menu tersebut tidak akan bisa dijual sampai resepnya diganti.';
      }
    } catch (_) {}
    if (!mounted) return false;
    return tanyaHapusDialog(
      context,
      judul: 'Hapus bahan?',
      isi:
          'Bahan "${b.nama}" tidak akan tampil di daftar lagi. '
          'Riwayat transaksinya tetap tersimpan.$pesanMenu',
    );
  }

  Future<void> konfirmasiHapus(Bahan b) async {
    if (await tanyaHapus(b) && mounted) await hapusBahan(b);
  }

  Future<void> formTransaksi(Bahan b) async {
    if (!b.aktif) {
      _pesan('Bahan ini sudah dihapus. Aktifkan kembali untuk mencatat stok');
      return;
    }
    final hasil = await tampilkanFormTransaksi(context, b);
    if (hasil == null || !mounted) return;
    await catat(b, hasil.jenis, hasil.jumlah);
  }

  Future<void> keluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Kamu akan kembali ke halaman login.'),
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

  Widget panelDetail() {
    final b = dipilih;
    if (b == null || !daftarBahan.contains(b) || !b.aktif) {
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

  // ---------- Tampilan ----------
  Widget _labelStatus(Bahan b) {
    if (!b.aktif) return const Text('Dihapus', style: TextStyle(fontSize: 12));
    if (b.habis) {
      return const Text(
        'Stok habis',
        style: TextStyle(fontSize: 12, color: Colors.red),
      );
    }
    if (b.menipis) {
      return const Text(
        'Stok menipis',
        style: TextStyle(fontSize: 12, color: Colors.orange),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _kosong() {
    final adaPencarian = cari.trim().isNotEmpty;
    final adaFilter = filter != 'semua';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Theme.of(context).disabledColor,
            ),
            const SizedBox(height: 12),
            Text(
              adaPencarian
                  ? 'Tidak ditemukan untuk "$cari"'
                  : adaFilter
                  ? 'Tidak ada bahan untuk filter ini'
                  : 'Belum ada bahan',
            ),
            if (!adaPencarian && !adaFilter && _owner) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: formTambah,
                icon: const Icon(Icons.add),
                label: const Text('Tambah bahan'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _itemBahan(Bahan b, bool lebar) {
    final k = cariKategori(b.kategoriId);
    final warnaJumlah = !b.aktif
        ? null
        : b.habis
        ? Colors.red
        : b.menipis
        ? Colors.orange
        : null;

    Widget? aksi;
    if (!b.aktif) {
      if (_owner) {
        aksi = IconButton(
          tooltip: 'Aktifkan ${b.nama}',
          icon: const Icon(Icons.restore),
          onPressed: () => aktifkanBahan(b),
        );
      }
    } else if (_owner) {
      aksi = PopupMenuButton<String>(
        tooltip: 'Aksi ${b.nama}',
        onSelected: (v) {
          if (v == 'ubah') formUbah(b);
          if (v == 'hapus') konfirmasiHapus(b);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'ubah', child: Text('Ubah')),
          PopupMenuItem(value: 'hapus', child: Text('Hapus')),
        ],
      );
    }

    final tile = Opacity(
      opacity: b.aktif ? 1 : 0.5,
      child: ListTile(
        selected: lebar && dipilih == b,
        leading: GestureDetector(
          onTap: b.aktif ? () => ambilFoto(b) : null,
          child: b.foto != null
              ? CircleAvatar(
                  backgroundImage: MemoryImage(base64Decode(b.foto!)),
                )
              : CircleAvatar(
                  backgroundColor: k?.warna ?? Colors.grey,
                  child: const Icon(Icons.add_a_photo, size: 18),
                ),
        ),
        title: Text(b.nama),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k?.nama ?? 'Tanpa kategori'),
            _labelStatus(b),
            if (b.kedaluwarsa != null)
              Text(
                'Kedaluwarsa ${tanggal(b.kedaluwarsa!)} (${sisaHari(b.kedaluwarsa!)})',
                style: TextStyle(
                  fontSize: 12,
                  color: selisihHari(b.kedaluwarsa!) <= 7 ? Colors.red : null,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${fmt(b.jumlah)} ${b.satuan}',
              style: TextStyle(fontWeight: FontWeight.bold, color: warnaJumlah),
            ),
            ?aksi,
          ],
        ),
        onTap: () {
          if (lebar && b.aktif) {
            setState(() => dipilih = b);
          } else {
            formTransaksi(b);
          }
        },
      ),
    );

    // Geser untuk hapus: hanya owner dan hanya bahan aktif.
    if (!_owner || !b.aktif) return tile;
    return Dismissible(
      key: ValueKey(b.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => tanyaHapus(b),
      onDismissed: (_) => hapusBahan(b),
      child: tile,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (memuat) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final data = tampil;
    final pengguna = AuthService.instance.pengguna;
    return Scaffold(
      appBar: AppBar(
        title: const Text('DapurCerdas'),
        actions: [
          if (_owner && _jumlahNonaktif > 0)
            IconButton(
              tooltip: tampilNonaktif
                  ? 'Sembunyikan bahan dihapus'
                  : 'Tampilkan bahan dihapus ($_jumlahNonaktif)',
              icon: Icon(
                tampilNonaktif
                    ? Icons.visibility_off_outlined
                    : Icons.inventory_outlined,
              ),
              onPressed: () => setState(() => tampilNonaktif = !tampilNonaktif),
            ),
          IconButton(
            tooltip: 'Riwayat transaksi',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                // Kirim SEMUA bahan (termasuk nonaktif) agar riwayat akurat.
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
            UserAccountsDrawerHeader(
              accountName: Text(pengguna?.nama ?? 'DapurCerdas'),
              accountEmail: Text(pengguna?.labelPeran ?? ''),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.person),
              ),
            ),
            if (_owner)
              ListTile(
                leading: const Icon(Icons.manage_accounts),
                title: const Text('Kelola Akun'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const KelolaAkun()),
                  );
                },
              ),
            if (_owner)
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text('Menu & Resep'),
                onTap: () async {
                  Navigator.pop(context);
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HalamanMenu()),
                  );
                  if (mounted) muat();
                },
              ),
            ListTile(
              leading: const Icon(Icons.point_of_sale),
              title: const Text('Kasir'),
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HalamanKasir()),
                );
                // Penjualan di kasir memotong stok; muat ulang.
                if (mounted) muat();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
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
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () {
                Navigator.pop(context);
                keluar();
              },
            ),
          ],
        ),
      ),
      // Tambah bahan: owner saja.
      floatingActionButton: _owner
          ? FloatingActionButton.extended(
              onPressed: formTambah,
              icon: const Icon(Icons.add),
              label: const Text('Bahan'),
            )
          : null,
      // Tab Keuangan: owner saja. NavigationBar butuh minimal 2 tujuan,
      // jadi untuk karyawan bar disembunyikan.
      bottomNavigationBar: _owner
          ? NavigationBar(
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
            )
          : null,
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
                      for (final f in _labelFilter.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f.value),
                            selected: filter == f.key,
                            onSelected: (_) => setState(() => filter = f.key),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: data.isEmpty
                    ? _kosong()
                    : RefreshIndicator(
                        onRefresh: muat,
                        child: ListView.builder(
                          // Ruang bawah supaya item terakhir tidak tertutup FAB.
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: data.length,
                          itemBuilder: (context, i) =>
                              _itemBahan(data[i], lebar),
                        ),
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

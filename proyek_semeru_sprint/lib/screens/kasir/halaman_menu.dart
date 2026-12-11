import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/menu_makanan.dart';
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

  @override
  void initState() {
    super.initState();
    muat();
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

  Bahan? cariBahan(int id) {
    for (final b in daftarBahan) {
      if (b.id == id) return b;
    }
    return null;
  }

  Future<void> formMenu([MenuMakanan? m]) async {
    // Muat ulang bahan agar pilihan resep selalu mutakhir.
    final stok = await muatStok();
    if (!mounted) return;
    setState(() => daftarBahan = stok.daftarBahan);
    final hasil = await tampilkanFormMenu(
      context,
      awal: m,
      daftarBahan: daftarBahan,
    );
    if (hasil == null || !mounted) return;
    setState(() {
      if (m == null) {
        daftarMenu.add(
          MenuMakanan(
            id: DateTime.now().millisecondsSinceEpoch,
            nama: hasil.nama,
            harga: hasil.harga,
            resep: hasil.resep,
          ),
        );
      } else {
        m.nama = hasil.nama;
        m.harga = hasil.harga;
        m.resep = hasil.resep;
      }
    });
    simpanMenu(daftarMenu);
  }

  Future<void> hapusMenu(MenuMakanan m) async {
    final ya = await tanyaHapusDialog(
      context,
      judul: 'Hapus menu?',
      isi: '"${m.nama}" akan dihapus.',
    );
    if (ya != true) return;
    setState(() => daftarMenu.removeWhere((e) => e.id == m.id));
    simpanMenu(daftarMenu);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menu & Resep')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => formMenu(),
        child: const Icon(Icons.add),
      ),
      body: memuat
          ? const Center(child: CircularProgressIndicator())
          : daftarMenu.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Belum ada menu'),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => formMenu(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah menu'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: daftarMenu.length,
              itemBuilder: (context, i) {
                final m = daftarMenu[i];
                return ListTile(
                  leading: const Icon(Icons.restaurant_menu),
                  title: Text(m.nama),
                  subtitle: Text(
                    m.resep.isEmpty
                        ? rupiah(m.harga)
                        : [
                            rupiah(m.harga),
                            for (final r in m.resep)
                              if (cariBahan(r.bahanId) case final b?)
                                '• ${b.nama}: ${fmt(r.jumlah)} ${b.satuan}'
                              else
                                '• Bahan resep tidak ditemukan',
                          ].join('\n'),
                  ),
                  trailing: Row(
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
                        onPressed: () => hapusMenu(m),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

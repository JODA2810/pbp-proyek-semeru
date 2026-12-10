import 'package:flutter/material.dart';

import '../../models/menu_makanan.dart';
import '../../services/penyimpanan_menu.dart';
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
  bool memuat = true;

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
      memuat = false;
    });
  }

  Future<void> formMenu([MenuMakanan? m]) async {
    final hasil = await tampilkanFormMenu(context, awal: m);
    if (hasil == null || !mounted) return;
    setState(() {
      if (m == null) {
        daftarMenu.add(
          MenuMakanan(
            id: DateTime.now().millisecondsSinceEpoch,
            nama: hasil.nama,
            harga: hasil.harga,
          ),
        );
      } else {
        m.nama = hasil.nama;
        m.harga = hasil.harga;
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
                        : '${rupiah(m.harga)} • ${m.resep.length} bahan resep',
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

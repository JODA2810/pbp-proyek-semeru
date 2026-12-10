import 'package:flutter/material.dart';

import '../models/menu_makanan.dart';
import '../utils/format.dart';

/// Daftar menu kasir dengan kolom pencarian (pemisahan dari
/// `daftarMenuWidget()` lama di HalamanKasir).
class DaftarMenuKasir extends StatelessWidget {
  final List<MenuMakanan> daftarMenu;
  final Map<int, int> keranjang;
  final TextEditingController cariCtrl;
  final String cari;
  final ValueChanged<String> onCariChanged;
  final VoidCallback onBersihkanCari;
  final ValueChanged<MenuMakanan> onPilihMenu;
  final VoidCallback onKelolaMenu;
  const DaftarMenuKasir({
    super.key,
    required this.daftarMenu,
    required this.keranjang,
    required this.cariCtrl,
    required this.cari,
    required this.onCariChanged,
    required this.onBersihkanCari,
    required this.onPilihMenu,
    required this.onKelolaMenu,
  });

  @override
  Widget build(BuildContext context) {
    final kata = cari.trim().toLowerCase();
    final tampil = daftarMenu
        .where((m) => kata.isEmpty || m.nama.toLowerCase().contains(kata))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(
            controller: cariCtrl,
            onChanged: onCariChanged,
            decoration: InputDecoration(
              hintText: 'Cari menu',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: cari.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.clear),
                      onPressed: onBersihkanCari,
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: daftarMenu.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Belum ada menu'),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: onKelolaMenu,
                        icon: const Icon(Icons.restaurant_menu),
                        label: const Text('Tambah menu'),
                      ),
                    ],
                  ),
                )
              : tampil.isEmpty
              ? Center(child: Text('Tidak ditemukan untuk "$cari"'))
              : ListView.builder(
                  itemCount: tampil.length,
                  itemBuilder: (context, i) {
                    final m = tampil[i];
                    final q = keranjang[m.id] ?? 0;
                    return ListTile(
                      leading: const Icon(Icons.restaurant_menu),
                      title: Text(m.nama),
                      subtitle: Text(rupiah(m.harga)),
                      trailing: q > 0
                          ? Chip(label: Text('x$q'))
                          : const Icon(Icons.add_circle_outline),
                      onTap: () => onPilihMenu(m),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Panel keranjang kasir (pemisahan dari `keranjangWidget()` lama).
class KeranjangWidget extends StatelessWidget {
  final List<(MenuMakanan, int)> items;
  final int total;
  final bool memproses;
  final VoidCallback onBayar;
  final VoidCallback onKosongkan;
  final ValueChanged<MenuMakanan> onTambah;
  final ValueChanged<MenuMakanan> onKurang;
  const KeranjangWidget({
    super.key,
    required this.items,
    required this.total,
    required this.memproses,
    required this.onBayar,
    required this.onKosongkan,
    required this.onTambah,
    required this.onKurang,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Keranjang',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text('Keranjang kosong\nTap menu untuk menambah'),
                )
              : ListView(
                  children: [
                    for (final e in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.$1.nama),
                                  Text(
                                    rupiah(e.$1.harga),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Kurangi ${e.$1.nama}',
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => onKurang(e.$1),
                            ),
                            SizedBox(
                              width: 32,
                              child: Center(
                                child: Text(
                                  '${e.$2}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tambah ${e.$1.nama}',
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => onTambah(e.$1),
                            ),
                            SizedBox(
                              width: 90,
                              child: Text(
                                rupiah(e.$1.harga * e.$2),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              const Text(
                'Total',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                rupiah(total),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: items.isEmpty ? null : Colors.green,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: ElevatedButton.icon(
            onPressed: items.isEmpty || memproses ? null : onBayar,
            icon: const Icon(Icons.point_of_sale),
            label: Text(memproses ? 'Menyimpan...' : 'Bayar'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: OutlinedButton(
            onPressed: items.isEmpty || memproses ? null : onKosongkan,
            child: const Text('Kosongkan keranjang'),
          ),
        ),
      ],
    );
  }
}

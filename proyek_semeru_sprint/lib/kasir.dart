import 'dart:convert';

import 'keuangan.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------- Model ----------
class ResepItem {
  final int bahanId;
  final double jumlah;

  const ResepItem({required this.bahanId, required this.jumlah});

  Map<String, dynamic> toJson() => {'bahanId': bahanId, 'jumlah': jumlah};

  factory ResepItem.fromJson(Map<String, dynamic> j) => ResepItem(
    bahanId: j['bahanId'] as int,
    jumlah: (j['jumlah'] as num).toDouble(),
  );
}

class MenuMakanan {
  int id;
  String nama;
  int harga; // rupiah, bilangan bulat
  List<ResepItem> resep;

  MenuMakanan({
    required this.id,
    required this.nama,
    required this.harga,
    this.resep = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'resep': resep.map((e) => e.toJson()).toList(),
  };

  factory MenuMakanan.fromJson(Map<String, dynamic> j) => MenuMakanan(
    id: j['id'] as int,
    nama: j['nama'] as String,
    harga: j['harga'] as int,
    resep: j['resep'] == null
        ? const []
        : (j['resep'] as List)
              .map((e) => ResepItem.fromJson(e as Map<String, dynamic>))
              .toList(),
  );
}

const kunciMenu = 'menu';

Future<List<MenuMakanan>> muatMenu() async {
  final p = await SharedPreferences.getInstance();
  final teks = p.getString(kunciMenu);
  if (teks == null) return [];
  return (jsonDecode(teks) as List)
      .map((e) => MenuMakanan.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> simpanMenu(List<MenuMakanan> daftar) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(
    kunciMenu,
    jsonEncode(daftar.map((e) => e.toJson()).toList()),
  );
}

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
    final nama = TextEditingController(text: m?.nama ?? '');
    final harga = TextEditingController(text: m == null ? '' : '${m.harga}');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(m == null ? 'Tambah menu' : 'Ubah menu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama menu'),
              ),
              TextField(
                controller: harga,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Harga jual (Rp)',
                  prefixText: 'Rp ',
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
          ElevatedButton(
            onPressed: () {
              final h = int.tryParse(harga.text) ?? 0;
              if (nama.text.trim().isEmpty || h <= 0) return;
              setState(() {
                if (m == null) {
                  daftarMenu.add(
                    MenuMakanan(
                      id: DateTime.now().millisecondsSinceEpoch,
                      nama: nama.text.trim(),
                      harga: h,
                    ),
                  );
                } else {
                  m.nama = nama.text.trim();
                  m.harga = h;
                }
              });
              simpanMenu(daftarMenu);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> hapusMenu(MenuMakanan m) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('"${m.nama}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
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

    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bayar?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in items)
                Text('${e.$1.nama} x${e.$2} — ${rupiah(e.$1.harga * e.$2)}'),
              const SizedBox(height: 8),
              Text(
                'Total: ${rupiah(t)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bayar'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;

    setState(() => memproses = true);
    try {
      final ket =
          'Penjualan kasir: ${items.map((e) => '${e.$1.nama} x${e.$2}').join(', ')}';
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

  Widget daftarMenuWidget() {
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
            onChanged: (v) => setState(() => cari = v),
            decoration: InputDecoration(
              hintText: 'Cari menu',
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
        Expanded(
          child: daftarMenu.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Belum ada menu'),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: bukaKelolaMenu,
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
                      onTap: () => tambah(m),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget keranjangWidget() {
    final items = itemKeranjang;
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
                              onPressed: () => kurang(e.$1),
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
                              onPressed: () => tambah(e.$1),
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
                  color: itemKeranjang.isEmpty ? null : Colors.green,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: ElevatedButton.icon(
            onPressed: itemKeranjang.isEmpty || memproses ? null : bayar,
            icon: const Icon(Icons.point_of_sale),
            label: Text(memproses ? 'Menyimpan...' : 'Bayar'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: OutlinedButton(
            onPressed: itemKeranjang.isEmpty || memproses
                ? null
                : () => setState(() => keranjang.clear()),
            child: const Text('Kosongkan keranjang'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      Expanded(flex: 3, child: daftarMenuWidget()),
                      const Divider(height: 1),
                      Expanded(flex: 2, child: keranjangWidget()),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: daftarMenuWidget()),
                    const VerticalDivider(width: 1),
                    Expanded(child: keranjangWidget()),
                  ],
                );
              },
            ),
    );
  }
}

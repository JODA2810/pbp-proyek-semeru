import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------- Format rupiah: 1500000 -> Rp 1.500.000 ----------
String rupiah(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}Rp $buf';
}

// ---------- Model ----------
class Catatan {
  final int id;
  final String jenis; // 'masuk' = pemasukan, 'keluar' = pengeluaran
  final int jumlah; // rupiah, bilangan bulat
  final String keterangan;
  final DateTime tanggal;

  Catatan({
    required this.id,
    required this.jenis,
    required this.jumlah,
    required this.keterangan,
    required this.tanggal,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'jenis': jenis,
    'jumlah': jumlah,
    'keterangan': keterangan,
    'tanggal': tanggal.toIso8601String(),
  };

  factory Catatan.fromJson(Map<String, dynamic> j) => Catatan(
    id: j['id'] as int,
    jenis: j['jenis'] as String,
    jumlah: j['jumlah'] as int,
    keterangan: j['keterangan'] as String,
    tanggal: DateTime.parse(j['tanggal'] as String),
  );
}

// Tambah catatan langsung ke penyimpanan keuangan (dipakai kasir saat bayar).
// HalamanKeuangan membaca ulang data ini setiap kali dibuka.
Future<void> tambahCatatanKeuangan(
  String jenis,
  int jumlah,
  String keterangan,
) async {
  final p = await SharedPreferences.getInstance();
  final teks = p.getString('keuangan');
  final daftar = teks == null
      ? <Catatan>[]
      : (jsonDecode(teks) as List)
            .map((e) => Catatan.fromJson(e as Map<String, dynamic>))
            .toList();
  var id = DateTime.now().millisecondsSinceEpoch;
  while (daftar.any((c) => c.id == id)) {
    id++;
  }
  daftar.add(
    Catatan(
      id: id,
      jenis: jenis,
      jumlah: jumlah,
      keterangan: keterangan,
      tanggal: DateTime.now(),
    ),
  );
  await p.setString(
    'keuangan',
    jsonEncode(daftar.map((e) => e.toJson()).toList()),
  );
}

// ---------- Halaman keuangan ----------
class HalamanKeuangan extends StatefulWidget {
  const HalamanKeuangan({super.key});

  @override
  State<HalamanKeuangan> createState() => _HalamanKeuanganState();
}

class _HalamanKeuanganState extends State<HalamanKeuangan> {
  static const kunci = 'keuangan';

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
    final p = await SharedPreferences.getInstance();
    final teks = p.getString(kunci);
    final hasil = teks == null
        ? <Catatan>[]
        : (jsonDecode(teks) as List)
              .map((e) => Catatan.fromJson(e as Map<String, dynamic>))
              .toList();
    if (!mounted) return;
    setState(() {
      catatan = hasil;
      memuat = false;
    });
  }

  Future<void> simpan() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      kunci,
      jsonEncode(catatan.map((e) => e.toJson()).toList()),
    );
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
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                final j = int.tryParse(jumlah.text) ?? 0;
                if (j <= 0 || ket.text.trim().isEmpty) return;
                setState(() {
                  catatan.add(
                    Catatan(
                      id: DateTime.now().millisecondsSinceEpoch,
                      jenis: jenis,
                      jumlah: j,
                      keterangan: ket.text.trim(),
                      tanggal: DateTime.now(),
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

  Future<bool> tanyaHapus(Catatan c) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${c.keterangan}" (${rupiah(c.jumlah)}) akan dihapus.'),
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
    return ya == true;
  }

  void hapus(Catatan c) {
    setState(() => catatan.removeWhere((e) => e.id == c.id));
    simpan();
  }

  // ---------- Tampilan ----------
  Widget kartuRingkasan() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saldo'),
            Text(
              rupiah(saldo),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: saldo < 0 ? Colors.red : null,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pemasukan\n${rupiah(totalMasuk)}',
                    style: const TextStyle(color: Colors.green),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pengeluaran\n${rupiah(totalKeluar)}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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
              (medium || expanded) ? ringkasanBaris() : kartuRingkasan(),
              filterChips(),
              Expanded(
                child: data.isEmpty
                    ? const Center(child: Text('Belum ada catatan'))
                    : expanded
                    ? tabel(data)
                    : daftar(data),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget kotak(String judul, String isi, Color? warna) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.all(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul),
              Text(
                isi,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget ringkasanBaris() {
    return Row(
      children: [
        kotak('Saldo', rupiah(saldo), saldo < 0 ? Colors.red : null),
        kotak('Pemasukan', rupiah(totalMasuk), Colors.green),
        kotak('Pengeluaran', rupiah(totalKeluar), Colors.red),
      ],
    );
  }

  Widget filterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final f in ['semua', 'pemasukan', 'pengeluaran'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: filter == f,
                onSelected: (_) => setState(() => filter = f),
              ),
            ),
        ],
      ),
    );
  }

  Widget daftar(List<Catatan> data) {
    return ListView.builder(
      itemCount: data.length,
      itemBuilder: (context, i) {
        final c = data[i];
        final masuk = c.jenis == 'masuk';
        return Dismissible(
          key: ValueKey(c.id),
          background: Container(color: Colors.red),
          confirmDismiss: (_) => tanyaHapus(c),
          onDismissed: (_) => hapus(c),
          child: ListTile(
            leading: Icon(
              masuk ? Icons.arrow_downward : Icons.arrow_upward,
              color: masuk ? Colors.green : Colors.red,
            ),
            title: Text(c.keterangan),
            subtitle: Text(c.tanggal.toString().substring(0, 10)),
            trailing: Text(
              '${masuk ? '+' : '-'}${rupiah(c.jumlah)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: masuk ? Colors.green : Colors.red,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget tabel(List<Catatan> data) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Tanggal')),
            DataColumn(label: Text('Keterangan')),
            DataColumn(label: Text('Jenis')),
            DataColumn(label: Text('Jumlah'), numeric: true),
            DataColumn(label: Text('')),
          ],
          rows: [
            for (final c in data)
              DataRow(
                cells: [
                  DataCell(Text(c.tanggal.toString().substring(0, 10))),
                  DataCell(Text(c.keterangan)),
                  DataCell(
                    Text(c.jenis == 'masuk' ? 'Pemasukan' : 'Pengeluaran'),
                  ),
                  DataCell(
                    Text(
                      rupiah(c.jumlah),
                      style: TextStyle(
                        color: c.jenis == 'masuk' ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                  DataCell(
                    IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await tanyaHapus(c)) hapus(c);
                      },
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

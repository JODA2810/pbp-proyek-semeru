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
      body: Column(
        children: [
          kartuRingkasan(),
          Padding(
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
          ),
          Expanded(
            child: data.isEmpty
                ? const Center(child: Text('Belum ada catatan'))
                : ListView.builder(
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
                  ),
          ),
        ],
      ),
    );
  }
}

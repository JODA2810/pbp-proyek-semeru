import 'dart:convert';

import 'kasir.dart';
import 'keuangan.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const DapurCerdasApp());
}

String fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

// ---------- Model ----------
class Kategori {
  final int id;
  final String nama;
  final Color warna;
  const Kategori(this.id, this.nama, this.warna);
}

String tanggal(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

int selisihHari(DateTime d) {
  final n = DateTime.now();
  return DateTime(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime(n.year, n.month, n.day)).inDays;
}

String sisaHari(DateTime d) {
  final h = selisihHari(d);
  if (h < 0) return 'sudah kedaluwarsa ${-h} hari lalu';
  if (h == 0) return 'kedaluwarsa hari ini';
  return '$h hari lagi';
}

class Bahan {
  int id;
  String nama;
  String satuan;
  double jumlah;
  double batasMinimum;
  DateTime? kedaluwarsa;
  int? kategoriId;
  String? foto;

  Bahan({
    required this.id,
    required this.nama,
    required this.satuan,
    this.jumlah = 0,
    this.batasMinimum = 0,
    this.kedaluwarsa,
    this.kategoriId,
    this.foto,
  });

  bool get menipis => jumlah <= batasMinimum;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'satuan': satuan,
    'jumlah': jumlah,
    'batasMinimum': batasMinimum,
    'kedaluwarsa': kedaluwarsa?.toIso8601String(),
    'kategoriId': kategoriId,
    'foto': foto,
  };

  factory Bahan.fromJson(Map<String, dynamic> j) => Bahan(
    id: j['id'] as int,
    nama: j['nama'] as String,
    satuan: j['satuan'] as String,
    jumlah: (j['jumlah'] as num).toDouble(),
    batasMinimum: (j['batasMinimum'] as num).toDouble(),
    kedaluwarsa: j['kedaluwarsa'] == null
        ? null
        : DateTime.parse(j['kedaluwarsa'] as String),
    kategoriId: j['kategoriId'] as int?,
    foto: j['foto'] as String?,
  );
}

class Transaksi {
  final int bahanId;
  final String namaBahan;
  final String jenis;
  final double jumlah;
  final DateTime tanggal;
  Transaksi(
    this.bahanId,
    this.namaBahan,
    this.jenis,
    this.jumlah,
    this.tanggal,
  );

  Map<String, dynamic> toJson() => {
    'bahanId': bahanId,
    'namaBahan': namaBahan,
    'jenis': jenis,
    'jumlah': jumlah,
    'tanggal': tanggal.toIso8601String(),
  };

  factory Transaksi.fromJson(Map<String, dynamic> j) => Transaksi(
    j['bahanId'] as int,
    j['namaBahan'] as String,
    j['jenis'] as String,
    (j['jumlah'] as num).toDouble(),
    DateTime.parse(j['tanggal'] as String),
  );
}

// ---------- Aplikasi ----------
class DapurCerdasApp extends StatelessWidget {
  const DapurCerdasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'DapurCerdas', home: HalamanStok());
  }
}

// ---------- Layar kosong (skeleton) ----------
class LayarKosong extends StatelessWidget {
  final String judul;
  const LayarKosong(this.judul, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(child: Text('$judul (isi menyusul di sprint 2)')),
    );
  }
}

// ---------- Halaman riwayat ----------
class HalamanRiwayat extends StatelessWidget {
  final List<Transaksi> riwayat;
  const HalamanRiwayat(this.riwayat, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat transaksi')),
      body: riwayat.isEmpty
          ? const Center(child: Text('Belum ada transaksi'))
          : ListView(
              children: [
                for (final t in riwayat)
                  ListTile(
                    leading: Icon(
                      t.jenis == 'masuk'
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                      color: t.jenis == 'masuk' ? Colors.green : Colors.red,
                    ),
                    title: Text(t.namaBahan),
                    subtitle: Text(t.tanggal.toString().substring(0, 10)),
                    trailing: Text(
                      '${t.jenis == 'masuk' ? '+' : '-'}${fmt(t.jumlah)}',
                    ),
                  ),
              ],
            ),
    );
  }
}

// ---------- Halaman stok ----------
class HalamanStok extends StatefulWidget {
  const HalamanStok({super.key});

  @override
  State<HalamanStok> createState() => _HalamanStokState();
}

class _HalamanStokState extends State<HalamanStok> {
  final List<Kategori> kategori = const [
    Kategori(1, 'Saus', Color(0xFFE53935)),
    Kategori(2, 'Protein', Color(0xFF8D6E63)),
    Kategori(3, 'Bumbu', Color(0xFFFB8C00)),
    Kategori(4, 'Kemasan', Color(0xFF1E88E5)),
  ];

  List<Bahan> daftarBahan = [];
  List<Transaksi> riwayat = [];
  int nextId = 4;
  String filter = 'semua';
  String cari = '';
  Bahan? dipilih;
  bool memuat = true;
  final TextEditingController cariCtrl = TextEditingController();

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

  // ---------- Penyimpanan lokal ----------
  List<Bahan> dataContoh() => [
    Bahan(
      id: 1,
      nama: 'Saus tomat',
      satuan: 'liter',
      jumlah: 12,
      batasMinimum: 5,
      kategoriId: 1,
      kedaluwarsa: DateTime.now().add(const Duration(days: 90)),
    ),
    Bahan(
      id: 2,
      nama: 'Sosis',
      satuan: 'pcs',
      jumlah: 8,
      batasMinimum: 20,
      kategoriId: 2,
      kedaluwarsa: DateTime.now().add(const Duration(days: 3)),
    ),
    Bahan(
      id: 3,
      nama: 'Cup 8 oz',
      satuan: 'pcs',
      jumlah: 100,
      batasMinimum: 50,
      kategoriId: 4,
      kedaluwarsa: DateTime.now().add(const Duration(days: 365)),
    ),
  ];

  Future<void> muat() async {
    final p = await SharedPreferences.getInstance();
    final b = p.getString('bahan');
    final r = p.getString('riwayat');
    final hasilBahan = b == null
        ? dataContoh()
        : (jsonDecode(b) as List)
              .map((e) => Bahan.fromJson(e as Map<String, dynamic>))
              .toList();
    final hasilRiwayat = r == null
        ? <Transaksi>[]
        : (jsonDecode(r) as List)
              .map((e) => Transaksi.fromJson(e as Map<String, dynamic>))
              .toList();
    if (!mounted) return;
    setState(() {
      daftarBahan = hasilBahan;
      riwayat = hasilRiwayat;
      nextId = p.getInt('nextId') ?? 4;
      memuat = false;
    });
  }

  Future<void> simpan() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'bahan',
      jsonEncode(daftarBahan.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      'riwayat',
      jsonEncode(riwayat.map((e) => e.toJson()).toList()),
    );
    await p.setInt('nextId', nextId);
  }

  Kategori? cariKategori(int? id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return null;
  }

  // Fitur perangkat: kamera hanya di Android/iOS. Platform lain memakai
  // pemilih berkas sebagai fallback.
  bool get adaKamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> ambilFoto(Bahan b) async {
    try {
      final f = await ImagePicker().pickImage(
        source: adaKamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 60,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      setState(() => b.foto = base64Encode(bytes));
      simpan();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto tidak bisa diambil')));
    }
  }

  // ---------- Pencarian + filter ----------
  List<Bahan> get tampil {
    final sekarang = DateTime.now();
    final kata = cari.trim().toLowerCase();
    return daftarBahan.where((b) {
      if (kata.isNotEmpty) {
        final namaKat = cariKategori(b.kategoriId)?.nama.toLowerCase() ?? '';
        if (!b.nama.toLowerCase().contains(kata) && !namaKat.contains(kata)) {
          return false;
        }
      }
      switch (filter) {
        case 'menipis':
          return b.menipis;
        case 'kedaluwarsa':
          return b.kedaluwarsa != null &&
              b.kedaluwarsa!.difference(sekarang).inHours <= 7 * 24;
        default:
          return true;
      }
    }).toList();
  }

  Future<void> formTambah() async {
    final nama = TextEditingController();
    final satuan = TextEditingController();
    final jumlah = TextEditingController(text: '0');
    final batas = TextEditingController(text: '0');
    int? kat;
    DateTime? tgl;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Tambah bahan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nama,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
                TextField(
                  controller: satuan,
                  decoration: const InputDecoration(
                    labelText: 'Satuan (kg/liter/pcs)',
                  ),
                ),
                TextField(
                  controller: jumlah,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah awal'),
                ),
                TextField(
                  controller: batas,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Batas minimum'),
                ),
                DropdownButtonFormField<int>(
                  hint: const Text('Kategori'),
                  items: [
                    for (final k in kategori)
                      DropdownMenuItem(value: k.id, child: Text(k.nama)),
                  ],
                  onChanged: (v) => kat = v,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(
                    tgl == null
                        ? 'Tanggal kedaluwarsa (wajib diisi)'
                        : 'Kedaluwarsa: ${tanggal(tgl!)}',
                  ),
                  trailing: tgl == null
                      ? null
                      : IconButton(
                          tooltip: 'Hapus tanggal',
                          icon: const Icon(Icons.clear),
                          onPressed: () => setDialog(() => tgl = null),
                        ),
                  onTap: () async {
                    final pilih = await showDatePicker(
                      context: ctx,
                      initialDate:
                          tgl ?? DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (pilih != null) setDialog(() => tgl = pilih);
                  },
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
                final j = double.tryParse(jumlah.text) ?? -1;
                final m = double.tryParse(batas.text) ?? -1;
                if (nama.text.trim().isEmpty ||
                    satuan.text.trim().isEmpty ||
                    j < 0 ||
                    m < 0) {
                  return;
                }
                if (tgl == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tanggal kedaluwarsa wajib diisi'),
                    ),
                  );
                  return;
                }
                setState(() {
                  daftarBahan.add(
                    Bahan(
                      id: nextId++,
                      nama: nama.text.trim(),
                      satuan: satuan.text.trim(),
                      jumlah: j,
                      batasMinimum: m,
                      kategoriId: kat,
                      kedaluwarsa: tgl,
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

  Future<void> formUbah(Bahan b) async {
    final nama = TextEditingController(text: b.nama);
    final satuan = TextEditingController(text: b.satuan);
    final jumlah = TextEditingController(text: fmt(b.jumlah));
    final batas = TextEditingController(text: fmt(b.batasMinimum));
    int? kat = b.kategoriId;
    DateTime? tgl = b.kedaluwarsa;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Ubah bahan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nama,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
                TextField(
                  controller: satuan,
                  decoration: const InputDecoration(labelText: 'Satuan'),
                ),
                TextField(
                  controller: jumlah,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                ),
                TextField(
                  controller: batas,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Batas minimum'),
                ),
                DropdownButtonFormField<int>(
                  initialValue: kat,
                  hint: const Text('Kategori'),
                  items: [
                    for (final k in kategori)
                      DropdownMenuItem(value: k.id, child: Text(k.nama)),
                  ],
                  onChanged: (v) => kat = v,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(
                    tgl == null
                        ? 'Tanggal kedaluwarsa (wajib diisi)'
                        : 'Kedaluwarsa: ${tanggal(tgl!)}',
                  ),
                  trailing: tgl == null
                      ? null
                      : IconButton(
                          tooltip: 'Hapus tanggal',
                          icon: const Icon(Icons.clear),
                          onPressed: () => setDialog(() => tgl = null),
                        ),
                  onTap: () async {
                    final pilih = await showDatePicker(
                      context: ctx,
                      initialDate:
                          tgl ?? DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (pilih != null) setDialog(() => tgl = pilih);
                  },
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
                final j = double.tryParse(jumlah.text) ?? -1;
                final m = double.tryParse(batas.text) ?? -1;
                if (nama.text.trim().isEmpty ||
                    satuan.text.trim().isEmpty ||
                    j < 0 ||
                    m < 0) {
                  return;
                }
                if (tgl == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tanggal kedaluwarsa wajib diisi'),
                    ),
                  );
                  return;
                }
                setState(() {
                  b.nama = nama.text.trim();
                  b.satuan = satuan.text.trim();
                  b.jumlah = j;
                  b.batasMinimum = m;
                  b.kategoriId = kat;
                  b.kedaluwarsa = tgl;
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

  void catat(Bahan b, String jenis, double jml) {
    if (jml <= 0) return;
    if (jenis == 'keluar' && jml > b.jumlah) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stok tidak cukup (tersedia ${fmt(b.jumlah)}, diminta ${fmt(jml)})',
          ),
        ),
      );
      return;
    }
    setState(() {
      b.jumlah += jenis == 'masuk' ? jml : -jml;
      riwayat.insert(0, Transaksi(b.id, b.nama, jenis, jml, DateTime.now()));
    });
    simpan();
  }

  void hapusBahan(Bahan b) {
    setState(() {
      daftarBahan.remove(b);
      riwayat.removeWhere((t) => t.bahanId == b.id);
      if (dipilih == b) dipilih = null;
    });
    simpan();
  }

  Future<bool> tanyaHapus(Bahan b) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus bahan?'),
        content: Text(
          'Bahan "${b.nama}" dan riwayat transaksinya akan dihapus.',
        ),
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

  Future<void> konfirmasiHapus(Bahan b) async {
    if (await tanyaHapus(b) && mounted) hapusBahan(b);
  }

  void formTransaksi(Bahan b) {
    final jml = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(b.nama),
        content: TextField(
          controller: jml,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Jumlah (${b.satuan})'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              catat(b, 'keluar', double.tryParse(jml.text) ?? 0);
            },
            child: const Text('Keluar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              catat(b, 'masuk', double.tryParse(jml.text) ?? 0);
            },
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
  }

  Widget panelDetail() {
    final b = dipilih;
    if (b == null || !daftarBahan.contains(b)) {
      return const Center(child: Text('Pilih bahan di sebelah kiri'));
    }
    final k = cariKategori(b.kategoriId);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.nama, style: Theme.of(context).textTheme.headlineSmall),
          Text(k?.nama ?? 'Tanpa kategori'),
          const SizedBox(height: 16),
          Text('Stok: ${fmt(b.jumlah)} ${b.satuan}'),
          Text('Batas minimum: ${fmt(b.batasMinimum)} ${b.satuan}'),
          Text(b.menipis ? 'Status: menipis' : 'Status: aman'),
          if (b.kedaluwarsa != null)
            Text(
              'Kedaluwarsa: ${tanggal(b.kedaluwarsa!)} (${sisaHari(b.kedaluwarsa!)})',
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => formTransaksi(b),
            child: const Text('Catat stok masuk/keluar'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => formUbah(b),
            child: const Text('Ubah data bahan'),
          ),
          const SizedBox(height: 8),
          if (b.foto != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Image.memory(base64Decode(b.foto!), height: 160),
            ),
          OutlinedButton.icon(
            onPressed: () => ambilFoto(b),
            icon: const Icon(Icons.photo_camera),
            label: Text(
              adaKamera ? 'Foto bahan (kamera)' : 'Unggah foto bahan (berkas)',
            ),
          ),
        ],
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
      appBar: AppBar(
        title: const Text('DapurCerdas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => HalamanRiwayat(riwayat)),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('DapurCerdas')),
            ListTile(
              title: const Text('Menu & Resep'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HalamanMenu()),
                );
              },
            ),
            ListTile(
              title: const Text('Kasir'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HalamanKasir()),
                );
              },
            ),
            ListTile(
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
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: formTambah,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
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
      ),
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
                      for (final f in ['semua', 'menipis', 'kedaluwarsa'])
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
              ),
              Expanded(
                child: data.isEmpty
                    ? Center(
                        child: Text(
                          cari.trim().isEmpty
                              ? 'Tidak ada bahan'
                              : 'Tidak ditemukan untuk "$cari"',
                        ),
                      )
                    : ListView.builder(
                        itemCount: data.length,
                        itemBuilder: (context, i) {
                          final b = data[i];
                          final k = cariKategori(b.kategoriId);
                          return Dismissible(
                            key: ValueKey(b.id),
                            background: Container(color: Colors.red),
                            confirmDismiss: (_) => tanyaHapus(b),
                            onDismissed: (_) => hapusBahan(b),
                            child: ListTile(
                              selected: lebar && dipilih == b,
                              leading: GestureDetector(
                                onTap: () => ambilFoto(b),
                                child: b.foto != null
                                    ? CircleAvatar(
                                        backgroundImage: MemoryImage(
                                          base64Decode(b.foto!),
                                        ),
                                      )
                                    : CircleAvatar(
                                        backgroundColor:
                                            k?.warna ?? Colors.grey,
                                        child: const Icon(
                                          Icons.add_a_photo,
                                          size: 18,
                                        ),
                                      ),
                              ),
                              title: Text(b.nama),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k?.nama ?? 'Tanpa kategori'),
                                  if (b.kedaluwarsa != null)
                                    Text(
                                      'Kedaluwarsa ${tanggal(b.kedaluwarsa!)} (${sisaHari(b.kedaluwarsa!)})',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: selisihHari(b.kedaluwarsa!) <= 7
                                            ? Colors.red
                                            : null,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${fmt(b.jumlah)} ${b.satuan}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: b.menipis ? Colors.red : null,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Ubah ${b.nama}',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => formUbah(b),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus ${b.nama}',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => konfirmasiHapus(b),
                                  ),
                                ],
                              ),
                              onTap: () {
                                if (lebar) {
                                  setState(() => dipilih = b);
                                } else {
                                  formTransaksi(b);
                                }
                              },
                            ),
                          );
                        },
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

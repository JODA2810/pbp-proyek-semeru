import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

// Alamat backend DapurCerdas. Saat menjalankan: flutter run --dart-define=API=https://alamat-backend
const alamatApi = String.fromEnvironment(
  'API',
  defaultValue: 'http://localhost:8000',
);

// Diganti MockClient di test, supaya test tidak memakai server sungguhan.
http.Client klien = http.Client();

// Server gratis bisa tidur; lebih dari ini dianggap gagal dan pengguna diminta coba lagi.
const batasWaktu = Duration(seconds: 20);

class GagalApi implements Exception {
  GagalApi(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

String pesanGagal(Object e) {
  if (e is GagalApi) return e.pesan;
  if (e is TimeoutException) return 'Server belum menjawab. Coba lagi.';
  return 'Server tidak bisa dihubungi. Periksa koneksi.';
}

Future<dynamic> _ambil(String path) async {
  final r = await klien.get(Uri.parse('$alamatApi$path')).timeout(batasWaktu);
  if (r.statusCode == 404) throw GagalApi('Data tidak ditemukan di server');
  if (r.statusCode != 200) throw GagalApi('Server menjawab ${r.statusCode}');
  return jsonDecode(utf8.decode(r.bodyBytes));
}

class Menu {
  const Menu({required this.id, required this.nama, required this.harga});

  factory Menu.fromJson(Map<String, dynamic> j) => Menu(
    id: j['id'] as int,
    nama: j['nama'] as String,
    harga: j['harga'] as int,
  );

  final int id;
  final String nama;
  final int harga;
}

class Resep {
  const Resep({
    required this.namaBahan,
    required this.satuan,
    required this.takaran,
  });

  factory Resep.fromJson(Map<String, dynamic> j) => Resep(
    namaBahan: j['nama_bahan'] as String,
    satuan: j['satuan'] as String,
    takaran: (j['takaran'] as num).toDouble(),
  );

  final String namaBahan;
  final String satuan;
  final double takaran;
}

class DetailMenu {
  const DetailMenu(this.menu, this.resep);
  final Menu menu;
  final List<Resep> resep;
}

Future<List<Menu>> ambilMenu() async => [
  for (final j in await _ambil('/menu') as List)
    Menu.fromJson(j as Map<String, dynamic>),
];

Future<DetailMenu> ambilDetailMenu(int id) async {
  final j = await _ambil('/menu/$id') as Map<String, dynamic>;
  return DetailMenu(Menu.fromJson(j), [
    for (final r in j['resep'] as List)
      Resep.fromJson(r as Map<String, dynamic>),
  ]);
}

// 18000 menjadi "Rp18.000".
String rupiah(int nilai) {
  final s = nilai.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp$b';
}

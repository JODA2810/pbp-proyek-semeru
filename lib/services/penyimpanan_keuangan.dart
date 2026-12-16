import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/catatan.dart';

const kunciKeuangan = 'keuangan';

Future<List<Catatan>> muatKeuangan() async {
  final p = await SharedPreferences.getInstance();
  final teks = p.getString(kunciKeuangan);
  if (teks == null) return [];
  return (jsonDecode(teks) as List)
      .map((e) => Catatan.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> simpanKeuangan(List<Catatan> daftar) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(
    kunciKeuangan,
    jsonEncode(daftar.map((e) => e.toJson()).toList()),
  );
}

// Tambah catatan langsung ke penyimpanan keuangan (dipakai kasir saat bayar).
// HalamanKeuangan membaca ulang data ini setiap kali dibuka.
Future<void> tambahCatatanKeuangan(
  String jenis,
  int jumlah,
  String keterangan,
) async {
  final daftar = await muatKeuangan();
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
  await simpanKeuangan(daftar);
}

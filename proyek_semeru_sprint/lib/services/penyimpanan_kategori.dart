import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/kategori.dart';

const kunciKategori = 'kategori';

/// Muat daftar kategori dari penyimpanan lokal. Belum pernah disimpan
/// berarti pemakaian pertama: kembalikan kategori seed bawaan.
Future<List<Kategori>> muatKategori() async {
  final p = await SharedPreferences.getInstance();
  final teks = p.getString(kunciKategori);
  if (teks == null) return List.of(daftarKategori);
  return (jsonDecode(teks) as List)
      .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> simpanKategori(List<Kategori> daftar) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(
    kunciKategori,
    jsonEncode(daftar.map((e) => e.toJson()).toList()),
  );
}

/// Id baru untuk kategori tambahan: satu lebih dari id terbesar yang ada.
int idKategoriBerikutnya(List<Kategori> daftar) {
  var maks = 0;
  for (final k in daftar) {
    if (k.id > maks) maks = k.id;
  }
  return maks + 1;
}

import 'package:flutter/material.dart';

class Kategori {
  final int id;
  final String nama;
  final Color warna;
  const Kategori(this.id, this.nama, this.warna);

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'warna': warna.toARGB32(),
  };

  factory Kategori.fromJson(Map<String, dynamic> j) =>
      Kategori(j['id'] as int, j['nama'] as String, Color(j['warna'] as int));
}

/// Kategori bawaan (seed) untuk pemakaian pertama kali; setelah itu daftar
/// kategori dimuat dari penyimpanan lokal dan bisa ditambah dari form bahan.
const daftarKategori = <Kategori>[
  Kategori(1, 'Saus', Color(0xFFE53935)),
  Kategori(2, 'Protein', Color(0xFF8D6E63)),
  Kategori(3, 'Bumbu', Color(0xFFFB8C00)),
  Kategori(4, 'Kemasan', Color(0xFF1E88E5)),
];

/// Palet warna untuk kategori baru yang dibuat dari form bahan.
const paletWarnaKategori = <Color>[
  Color(0xFF43A047),
  Color(0xFF00897B),
  Color(0xFF3949AB),
  Color(0xFF8E24AA),
  Color(0xFFD81B60),
  Color(0xFF6D4C41),
  Color(0xFF546E7A),
  Color(0xFF7CB342),
];

/// Warna bawaan kategori baru: pilihan palet pertama yang belum dipakai,
/// atau bergilir menurut [jumlah] bila semua sudah terpakai.
Color warnaKategoriBerikutnya(List<Kategori> yangAda) {
  final terpakai = {for (final k in yangAda) k.warna.toARGB32()};
  for (final c in paletWarnaKategori) {
    if (!terpakai.contains(c.toARGB32())) return c;
  }
  return paletWarnaKategori[yangAda.length % paletWarnaKategori.length];
}

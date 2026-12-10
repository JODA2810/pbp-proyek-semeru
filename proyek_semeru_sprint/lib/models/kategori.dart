import 'package:flutter/material.dart';

class Kategori {
  final int id;
  final String nama;
  final Color warna;
  const Kategori(this.id, this.nama, this.warna);
}

/// Daftar kategori tetap (sebelumnya berada di state HalamanStok).
const daftarKategori = <Kategori>[
  Kategori(1, 'Saus', Color(0xFFE53935)),
  Kategori(2, 'Protein', Color(0xFF8D6E63)),
  Kategori(3, 'Bumbu', Color(0xFFFB8C00)),
  Kategori(4, 'Kemasan', Color(0xFF1E88E5)),
];

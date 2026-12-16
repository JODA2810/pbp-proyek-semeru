import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bahan.dart';
import '../models/transaksi.dart';

/// Hasil muat stok dari penyimpanan lokal.
class HasilStok {
  final List<Bahan> daftarBahan;
  final List<Transaksi> riwayat;
  final int nextId;
  const HasilStok({
    required this.daftarBahan,
    required this.riwayat,
    required this.nextId,
  });
}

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

Future<HasilStok> muatStok() async {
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
  return HasilStok(
    daftarBahan: hasilBahan,
    riwayat: hasilRiwayat,
    nextId: p.getInt('nextId') ?? 4,
  );
}

Future<void> simpanStok({
  required List<Bahan> daftarBahan,
  required List<Transaksi> riwayat,
  required int nextId,
}) async {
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

import '../models/bahan.dart';
import '../models/menu_makanan.dart';
import '../models/transaksi.dart';
import '../utils/format.dart';

/// Total kebutuhan tiap bahan untuk satu transaksi kasir.
/// [items]: pasangan (menu, jumlah beli). Bahan yang sama dari beberapa
/// menu / resep diakumulasikan menjadi satu kebutuhan.
Map<int, double> hitungKebutuhan(Iterable<(MenuMakanan, int)> items) {
  final hasil = <int, double>{};
  for (final (menu, qty) in items) {
    for (final r in menu.resep) {
      hasil[r.bahanId] = (hasil[r.bahanId] ?? 0) + r.jumlah * qty;
    }
  }
  return hasil;
}

/// Periksa apakah [items] boleh dipotong dari stok [daftarBahan].
/// Mengembalikan pesan kesalahan untuk ditampilkan, atau null bila aman.
/// Diperiksa semua sebelum apa pun dipotong (semua-atau-tidak-sama-sekali).
String? validasiPotongStok(
  List<(MenuMakanan, int)> items,
  List<Bahan> daftarBahan,
) {
  for (final (menu, _) in items) {
    if (menu.resep.isEmpty) {
      return 'Menu "${menu.nama}" belum punya resep';
    }
  }
  final byId = {for (final b in daftarBahan) b.id: b};
  for (final e in hitungKebutuhan(items).entries) {
    final b = byId[e.key];
    if (b == null) {
      return 'Bahan resep(id ${e.key}) tidak ditemukan di stok';
    }
    if (b.jumlah < e.value) {
      return 'Stok ${b.nama} tidak cukup '
          '(tersedia ${fmt(b.jumlah)} ${b.satuan}, '
          'butuh ${fmt(e.value)} ${b.satuan})';
    }
  }
  return null;
}

/// Potong stok [daftarBahan] sesuai resep untuk [items] (pastikan sudah
/// lolos [validasiPotongStok]) dan kembalikan daftar transaksi keluarnya,
/// satu per bahan dengan jumlah teragregasi.
List<Transaksi> potongStokResep(
  List<(MenuMakanan, int)> items,
  List<Bahan> daftarBahan, {
  required DateTime tanggal,
  String keterangan = '',
}) {
  final byId = {for (final b in daftarBahan) b.id: b};
  final hasil = <Transaksi>[];
  for (final e in hitungKebutuhan(items).entries) {
    final b = byId[e.key];
    if (b == null) continue;
    b.jumlah -= e.value;
    hasil.add(
      Transaksi(
        b.id,
        b.nama,
        'keluar',
        e.value,
        tanggal,
        keterangan: keterangan,
        satuan: b.satuan,
      ),
    );
  }
  return hasil;
}

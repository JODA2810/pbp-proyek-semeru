import 'bahan.dart';

class ResepItem {
  final int bahanId;
  final double jumlah;

  /// Snapshot nama & satuan bahan saat resep disimpan. Dipakai sebagai
  /// cadangan tampilan kalau bahannya sudah dihapus/dinonaktifkan.
  final String? namaBahan;
  final String? satuan;

  const ResepItem({
    required this.bahanId,
    required this.jumlah,
    this.namaBahan,
    this.satuan,
  });

  /// Buat ResepItem sekaligus mengambil snapshot dari [bahan].
  factory ResepItem.dariBahan(Bahan bahan, double jumlah) => ResepItem(
    bahanId: bahan.id,
    jumlah: jumlah,
    namaBahan: bahan.nama,
    satuan: bahan.satuan,
  );

  /// Cari bahan asli di [daftar]. Null kalau sudah benar-benar terhapus.
  Bahan? cariBahan(List<Bahan> daftar) {
    for (final b in daftar) {
      if (b.id == bahanId) return b;
    }
    return null;
  }

  /// Bahan masih ada, aktif, dan stoknya cukup untuk resep ini
  /// dikalikan [porsi].
  bool bisaDibuat(List<Bahan> daftar, {int porsi = 1}) {
    final b = cariBahan(daftar);
    if (b == null || !b.aktif) return false;
    return b.stokCukup(jumlah * porsi);
  }

  /// Nama untuk ditampilkan di UI: pakai data terbaru kalau ada,
  /// kalau tidak pakai snapshot.
  String tampilNama(List<Bahan> daftar) =>
      cariBahan(daftar)?.nama ?? namaBahan ?? 'Bahan #$bahanId';

  String tampilSatuan(List<Bahan> daftar) =>
      cariBahan(daftar)?.satuan ?? satuan ?? '';

  ResepItem copyWith({double? jumlah}) => ResepItem(
    bahanId: bahanId,
    jumlah: jumlah ?? this.jumlah,
    namaBahan: namaBahan,
    satuan: satuan,
  );

  Map<String, dynamic> toJson() => {
    'bahanId': bahanId,
    'jumlah': jumlah,
    'namaBahan': namaBahan,
    'satuan': satuan,
  };

  factory ResepItem.fromJson(Map<String, dynamic> j) => ResepItem(
    bahanId: j['bahanId'] as int,
    jumlah: (j['jumlah'] as num?)?.toDouble() ?? 0,
    // Data lama belum punya snapshot, jadi boleh null.
    namaBahan: j['namaBahan'] as String?,
    satuan: j['satuan'] as String?,
  );
}
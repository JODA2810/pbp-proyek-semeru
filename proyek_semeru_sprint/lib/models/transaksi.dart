/// Jenis perubahan stok.
class JenisTransaksi {
  static const masuk = 'masuk';
  static const keluar = 'keluar';
  const JenisTransaksi._();
}

/// Satu catatan perubahan stok.
///
/// Nama dan satuan bahan disimpan sebagai SNAPSHOT (teks) saat transaksi
/// dicatat, jadi riwayat tetap terbaca walau bahannya dinonaktifkan atau
/// dihapus. [bahanId] hanya rujukan opsional, jangan dipakai untuk
/// menampilkan nama.
class Transaksi {
  final int bahanId;
  final String namaBahan;
  final String jenis;
  final double jumlah;
  final DateTime tanggal;

  /// Sumber perubahan (mis. 'Penjualan kasir: Es Kopi x2'); kosong untuk catat manual.
  final String keterangan;

  /// Satuan bahan saat transaksi dicatat; kosong pada data lama.
  final String satuan;

  Transaksi(
    this.bahanId,
    this.namaBahan,
    this.jenis,
    this.jumlah,
    this.tanggal, {
    this.keterangan = '',
    this.satuan = '',
  });

  bool get masuk => jenis == JenisTransaksi.masuk;
  bool get keluar => jenis == JenisTransaksi.keluar;

  /// Transaksi otomatis dari kasir (bukan catat manual).
  bool get dariKasir => keterangan.startsWith('Penjualan kasir');

  Map<String, dynamic> toJson() => {
    'bahanId': bahanId,
    'namaBahan': namaBahan,
    'jenis': jenis,
    'jumlah': jumlah,
    'tanggal': tanggal.toIso8601String(),
    'keterangan': keterangan,
    'satuan': satuan,
  };

  factory Transaksi.fromJson(Map<String, dynamic> j) => Transaksi(
    (j['bahanId'] as num?)?.toInt() ?? 0,
    (j['namaBahan'] as String?) ?? 'Bahan #${j['bahanId'] ?? '?'}',
    (j['jenis'] as String?) ?? JenisTransaksi.keluar,
    (j['jumlah'] as num?)?.toDouble() ?? 0,
    // tryParse: tanggal rusak tidak membuat seluruh riwayat gagal dimuat.
    DateTime.tryParse((j['tanggal'] as String?) ?? '') ?? DateTime.now(),
    keterangan: j['keterangan'] as String? ?? '',
    satuan: j['satuan'] as String? ?? '',
  );
}
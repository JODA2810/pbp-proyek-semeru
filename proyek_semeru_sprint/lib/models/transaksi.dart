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
    j['bahanId'] as int,
    j['namaBahan'] as String,
    j['jenis'] as String,
    (j['jumlah'] as num).toDouble(),
    DateTime.parse(j['tanggal'] as String),
    keterangan: j['keterangan'] as String? ?? '',
    satuan: j['satuan'] as String? ?? '',
  );
}

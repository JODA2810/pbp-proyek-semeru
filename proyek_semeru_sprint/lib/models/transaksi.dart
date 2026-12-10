class Transaksi {
  final int bahanId;
  final String namaBahan;
  final String jenis;
  final double jumlah;
  final DateTime tanggal;
  Transaksi(
    this.bahanId,
    this.namaBahan,
    this.jenis,
    this.jumlah,
    this.tanggal,
  );

  Map<String, dynamic> toJson() => {
    'bahanId': bahanId,
    'namaBahan': namaBahan,
    'jenis': jenis,
    'jumlah': jumlah,
    'tanggal': tanggal.toIso8601String(),
  };

  factory Transaksi.fromJson(Map<String, dynamic> j) => Transaksi(
    j['bahanId'] as int,
    j['namaBahan'] as String,
    j['jenis'] as String,
    (j['jumlah'] as num).toDouble(),
    DateTime.parse(j['tanggal'] as String),
  );
}

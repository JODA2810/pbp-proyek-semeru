class Catatan {
  final int id;
  final String jenis; // 'masuk' = pemasukan, 'keluar' = pengeluaran
  final int jumlah; // rupiah, bilangan bulat
  final String keterangan;
  final DateTime tanggal;

  Catatan({
    required this.id,
    required this.jenis,
    required this.jumlah,
    required this.keterangan,
    required this.tanggal,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'jenis': jenis,
    'jumlah': jumlah,
    'keterangan': keterangan,
    'tanggal': tanggal.toIso8601String(),
  };

  factory Catatan.fromJson(Map<String, dynamic> j) => Catatan(
    id: j['id'] as int,
    jenis: j['jenis'] as String,
    jumlah: j['jumlah'] as int,
    keterangan: j['keterangan'] as String,
    tanggal: DateTime.parse(j['tanggal'] as String),
  );
}

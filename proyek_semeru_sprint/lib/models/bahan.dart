/// Pilihan satuan bawaan untuk dropdown form bahan. Satuan di luar daftar
/// ini tetap bisa disimpan lewat opsi 'Lainnya…' (teks bebas).
const daftarSatuan = [
  'kg',
  'gram',
  'liter',
  'ml',
  'pcs',
  'buah',
  'bungkus',
  'botol',
  'kaleng',
  'pack',
  'dus',
  'sendok',
];

class Bahan {
  int id;
  String nama;
  String satuan;
  double jumlah;
  double batasMinimum;
  DateTime? kedaluwarsa;
  int? kategoriId;
  String? foto;

  Bahan({
    required this.id,
    required this.nama,
    required this.satuan,
    this.jumlah = 0,
    this.batasMinimum = 0,
    this.kedaluwarsa,
    this.kategoriId,
    this.foto,
  });

  bool get menipis => jumlah <= batasMinimum;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'satuan': satuan,
    'jumlah': jumlah,
    'batasMinimum': batasMinimum,
    'kedaluwarsa': kedaluwarsa?.toIso8601String(),
    'kategoriId': kategoriId,
    'foto': foto,
  };

  factory Bahan.fromJson(Map<String, dynamic> j) => Bahan(
    id: j['id'] as int,
    nama: j['nama'] as String,
    // Data lama yang satuan-nya masih 'pak' dinormalisasi ke 'pack'.
    satuan: (j['satuan'] as String) == 'pak' ? 'pack' : j['satuan'] as String,
    jumlah: (j['jumlah'] as num).toDouble(),
    batasMinimum: (j['batasMinimum'] as num).toDouble(),
    kedaluwarsa: j['kedaluwarsa'] == null
        ? null
        : DateTime.parse(j['kedaluwarsa'] as String),
    kategoriId: j['kategoriId'] as int?,
    foto: j['foto'] as String?,
  );
}

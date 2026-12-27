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

/// Toleransi untuk perbandingan double (menghindari error 0.1 + 0.2 != 0.3).
const _epsilon = 1e-9;

class Bahan {
  int id;
  String nama;
  String satuan;
  double jumlah;
  double batasMinimum;
  DateTime? kedaluwarsa;
  int? kategoriId;
  String? foto;

  /// false = bahan sudah "dihapus" (soft delete). Datanya tetap tersimpan
  /// supaya riwayat stok, resep lama, dan transaksi tidak rusak.
  bool aktif;

  /// Kapan bahan dinonaktifkan (null kalau masih aktif).
  DateTime? dihapusPada;

  Bahan({
    required this.id,
    required this.nama,
    required this.satuan,
    this.jumlah = 0,
    this.batasMinimum = 0,
    this.kedaluwarsa,
    this.kategoriId,
    this.foto,
    this.aktif = true,
    this.dihapusPada,
  });

  // ---------- Status stok ----------

  /// Stok benar-benar habis.
  bool get habis => jumlah <= _epsilon;

  /// Stok di bawah/sama dengan batas minimum, tapi belum habis.
  bool get menipis => !habis && jumlah <= batasMinimum;

  /// Apakah stok cukup untuk memenuhi [dibutuhkan] (dalam satuan bahan ini).
  bool stokCukup(double dibutuhkan) => jumlah + _epsilon >= dibutuhkan;

  // ---------- Kedaluwarsa ----------

  bool get sudahKedaluwarsa {
    if (kedaluwarsa == null) return false;
    final hariIni = DateTime.now();
    final batas = DateTime(
      kedaluwarsa!.year,
      kedaluwarsa!.month,
      kedaluwarsa!.day,
    );
    return batas.isBefore(DateTime(hariIni.year, hariIni.month, hariIni.day));
  }

  /// Kedaluwarsa dalam [hari] hari ke depan (default 7) dan belum lewat.
  bool hampirKedaluwarsa({int hari = 7}) {
    if (kedaluwarsa == null || sudahKedaluwarsa) return false;
    return kedaluwarsa!.difference(DateTime.now()).inDays <= hari;
  }

  // ---------- Soft delete ----------

  /// Tandai bahan sebagai dihapus tanpa menghilangkan datanya.
  void nonaktifkan() {
    aktif = false;
    dihapusPada = DateTime.now();
  }

  /// Kembalikan bahan yang sebelumnya dinonaktifkan.
  void aktifkanKembali() {
    aktif = true;
    dihapusPada = null;
  }

  // ---------- JSON ----------

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'satuan': satuan,
    'jumlah': jumlah,
    'batasMinimum': batasMinimum,
    'kedaluwarsa': kedaluwarsa?.toIso8601String(),
    'kategoriId': kategoriId,
    'foto': foto,
    'aktif': aktif,
    'dihapusPada': dihapusPada?.toIso8601String(),
  };

  factory Bahan.fromJson(Map<String, dynamic> j) {
    final satuanMentah = (j['satuan'] as String?) ?? 'pcs';
    return Bahan(
      id: j['id'] as int,
      nama: j['nama'] as String,
      // Data lama yang satuan-nya masih 'pak' dinormalisasi ke 'pack'.
      satuan: satuanMentah == 'pak' ? 'pack' : satuanMentah,
      jumlah: (j['jumlah'] as num?)?.toDouble() ?? 0,
      batasMinimum: (j['batasMinimum'] as num?)?.toDouble() ?? 0,
      kedaluwarsa: j['kedaluwarsa'] == null
          ? null
          : DateTime.tryParse(j['kedaluwarsa'] as String),
      kategoriId: j['kategoriId'] as int?,
      foto: j['foto'] as String?,
      // Data lama belum punya field 'aktif', anggap masih aktif.
      aktif: (j['aktif'] as bool?) ?? true,
      dihapusPada: j['dihapusPada'] == null
          ? null
          : DateTime.tryParse(j['dihapusPada'] as String),
    );
  }
}
import 'bahan.dart';
import 'resep_item.dart';

class MenuMakanan {
  int id;
  String nama;
  int harga; // rupiah, bilangan bulat
  List<ResepItem> resep;

  /// false = menu sudah "dihapus" (soft delete). Datanya tetap ada supaya
  /// riwayat transaksi lama tidak kehilangan rujukan.
  bool aktif;

  MenuMakanan({
    required this.id,
    required this.nama,
    required this.harga,
    this.resep = const [],
    this.aktif = true,
  });

  // ---------- Ketersediaan stok ----------

  /// Menu tanpa resep dianggap selalu bisa dibuat (tidak memakai bahan).
  bool get punyaResep => resep.isNotEmpty;

  /// Apakah menu ini bisa dibuat [porsi] kali dengan stok saat ini.
  /// Semua bahan di resep harus ada, aktif, dan cukup.
  bool bisaDibuat(List<Bahan> daftarBahan, {int porsi = 1}) {
    if (!aktif) return false;
    return resep.every((r) => r.bisaDibuat(daftarBahan, porsi: porsi));
  }

  /// Berapa porsi maksimal yang masih bisa dibuat dari stok saat ini.
  /// Null kalau menu tidak punya resep (tidak dibatasi stok).
  int? porsiMaksimal(List<Bahan> daftarBahan) {
    if (resep.isEmpty) return null;
    int? hasil;
    for (final r in resep) {
      final b = r.cariBahan(daftarBahan);
      if (b == null || !b.aktif || r.jumlah <= 0) return 0;
      final porsi = (b.jumlah / r.jumlah + 1e-9).floor();
      if (hasil == null || porsi < hasil) hasil = porsi;
    }
    return hasil;
  }

  /// Daftar nama bahan yang kurang untuk membuat [porsi] porsi.
  /// Berguna untuk pesan seperti "Bahan kurang: Telur, Tepung".
  List<String> bahanKurang(List<Bahan> daftarBahan, {int porsi = 1}) => [
    for (final r in resep)
      if (!r.bisaDibuat(daftarBahan, porsi: porsi)) r.tampilNama(daftarBahan),
  ];

  // ---------- Soft delete ----------

  void nonaktifkan() => aktif = false;
  void aktifkanKembali() => aktif = true;

  MenuMakanan copyWith({
    String? nama,
    int? harga,
    List<ResepItem>? resep,
    bool? aktif,
  }) => MenuMakanan(
    id: id,
    nama: nama ?? this.nama,
    harga: harga ?? this.harga,
    resep: resep ?? this.resep,
    aktif: aktif ?? this.aktif,
  );

  // ---------- JSON ----------

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'resep': resep.map((e) => e.toJson()).toList(),
    'aktif': aktif,
  };

  factory MenuMakanan.fromJson(Map<String, dynamic> j) => MenuMakanan(
    id: j['id'] as int,
    nama: j['nama'] as String,
    harga: (j['harga'] as num).toInt(),
    resep: j['resep'] == null
        ? const []
        : (j['resep'] as List)
              .map((e) => ResepItem.fromJson(e as Map<String, dynamic>))
              .toList(),
    // Data lama belum punya field 'aktif', anggap masih aktif.
    aktif: (j['aktif'] as bool?) ?? true,
  );
}
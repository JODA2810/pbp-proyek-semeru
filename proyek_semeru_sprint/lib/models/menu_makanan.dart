import 'resep_item.dart';

class MenuMakanan {
  int id;
  String nama;
  int harga; // rupiah, bilangan bulat
  List<ResepItem> resep;

  MenuMakanan({
    required this.id,
    required this.nama,
    required this.harga,
    this.resep = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'resep': resep.map((e) => e.toJson()).toList(),
  };

  factory MenuMakanan.fromJson(Map<String, dynamic> j) => MenuMakanan(
    id: j['id'] as int,
    nama: j['nama'] as String,
    harga: j['harga'] as int,
    resep: j['resep'] == null
        ? const []
        : (j['resep'] as List)
              .map((e) => ResepItem.fromJson(e as Map<String, dynamic>))
              .toList(),
  );
}

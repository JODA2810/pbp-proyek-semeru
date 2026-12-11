import 'package:flutter/material.dart';

import '../../models/bahan.dart';
import '../../models/transaksi.dart';
import '../../utils/format.dart';
import '../../utils/tanggal.dart';

/// Satu baris agregat dalam satu tanggal: total perubahan satu bahan
/// dengan satu jenis (masuk/keluar) pada hari itu.
class BarisRiwayat {
  final int bahanId;
  final String namaBahan;
  final String jenis;
  final double jumlah;
  final String satuan;
  final List<String> keterangan;
  const BarisRiwayat({
    required this.bahanId,
    required this.namaBahan,
    required this.jenis,
    required this.jumlah,
    required this.satuan,
    required this.keterangan,
  });
}

/// Semua perubahan stok pada satu tanggal.
class GrupRiwayatTanggal {
  final DateTime tanggal;
  final List<BarisRiwayat> baris;
  const GrupRiwayatTanggal({required this.tanggal, required this.baris});
}

/// Kelompokkan [riwayat] per tanggal (terbaru di atas). Dalam satu hari,
/// transaksi bahan+jenis yang sama dijumlahkan, misalnya pengurangan
/// bahan dari beberapa penjualan hari itu menjadi satu total.
/// [daftarBahan] dipakai sebagai cadangan satuan untuk data lama
/// yang belum menyimpan satuan pada transaksinya.
List<GrupRiwayatTanggal> kelompokkanRiwayat(
  List<Transaksi> riwayat, {
  List<Bahan> daftarBahan = const [],
}) {
  final satuanById = {for (final b in daftarBahan) b.id: b.satuan};
  final perTanggal = <DateTime, Map<String, BarisRiwayat>>{};
  final urutan = <DateTime, List<String>>{};

  for (final t in riwayat) {
    final hari = DateTime(t.tanggal.year, t.tanggal.month, t.tanggal.day);
    final perBahan = perTanggal.putIfAbsent(hari, () => {});
    final urut = urutan.putIfAbsent(hari, () => []);
    final kunci = '${t.bahanId}|${t.jenis}';
    final lama = perBahan[kunci];
    if (lama == null) {
      urut.add(kunci);
      perBahan[kunci] = BarisRiwayat(
        bahanId: t.bahanId,
        namaBahan: t.namaBahan,
        jenis: t.jenis,
        jumlah: t.jumlah,
        satuan: t.satuan.isNotEmpty ? t.satuan : (satuanById[t.bahanId] ?? ''),
        keterangan: t.keterangan.isEmpty ? const [] : [t.keterangan],
      );
    } else {
      perBahan[kunci] = BarisRiwayat(
        bahanId: lama.bahanId,
        namaBahan: lama.namaBahan,
        jenis: lama.jenis,
        jumlah: lama.jumlah + t.jumlah,
        satuan: lama.satuan.isNotEmpty
            ? lama.satuan
            : t.satuan.isNotEmpty
            ? t.satuan
            : (satuanById[t.bahanId] ?? ''),
        keterangan:
            t.keterangan.isEmpty || lama.keterangan.contains(t.keterangan)
            ? lama.keterangan
            : [...lama.keterangan, t.keterangan],
      );
    }
  }

  final tanggalUrut = perTanggal.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final hari in tanggalUrut)
      GrupRiwayatTanggal(
        tanggal: hari,
        baris: [for (final k in urutan[hari]!) perTanggal[hari]![k]!],
      ),
  ];
}

class HalamanRiwayat extends StatelessWidget {
  final List<Transaksi> riwayat;
  final List<Bahan> daftarBahan;
  const HalamanRiwayat(this.riwayat, {super.key, this.daftarBahan = const []});

  @override
  Widget build(BuildContext context) {
    final grup = kelompokkanRiwayat(riwayat, daftarBahan: daftarBahan);
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat transaksi')),
      body: grup.isEmpty
          ? const Center(child: Text('Belum ada transaksi'))
          : ListView(
              children: [
                for (final g in grup) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      tanggal(g.tanggal),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  for (final b in g.baris)
                    ListTile(
                      leading: Icon(
                        b.jenis == 'masuk'
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        color: b.jenis == 'masuk' ? Colors.green : Colors.red,
                      ),
                      title: Text(b.namaBahan),
                      subtitle: b.keterangan.isEmpty
                          ? null
                          : Text(b.keterangan.join(', ')),
                      trailing: Text(
                        '${b.jenis == 'masuk' ? '+' : '-'}${fmt(b.jumlah)}'
                        '${b.satuan.isEmpty ? '' : ' ${b.satuan}'}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: b.jenis == 'masuk' ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

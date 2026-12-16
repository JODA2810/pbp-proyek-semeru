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

class HalamanRiwayat extends StatefulWidget {
  final List<Transaksi> riwayat;
  final List<Bahan> daftarBahan;
  const HalamanRiwayat(this.riwayat, {super.key, this.daftarBahan = const []});

  @override
  State<HalamanRiwayat> createState() => _HalamanRiwayatState();
}

class _HalamanRiwayatState extends State<HalamanRiwayat> {
  final _cariCtrl = TextEditingController();
  String _cari = '';
  String _filter = 'semua'; // semua | masuk | keluar

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

  /// Id bahan yang masih ada dan aktif. Kosong kalau daftar bahan
  /// tidak dikirim, dalam kasus itu penanda "dihapus" tidak ditampilkan.
  late final Set<int> _bahanAktif = {
    for (final b in widget.daftarBahan)
      if (b.aktif) b.id,
  };

  bool _dihapus(BarisRiwayat b) =>
      widget.daftarBahan.isNotEmpty && !_bahanAktif.contains(b.bahanId);

  /// Gabungkan header tanggal dan baris jadi satu list datar
  /// supaya bisa dipakai ListView.builder (lebih ringan untuk data banyak).
  List<Object> _susunItem() {
    final kata = _cari.trim().toLowerCase();
    final disaring = widget.riwayat.where((t) {
      if (_filter != 'semua' && t.jenis != _filter) return false;
      if (kata.isNotEmpty && !t.namaBahan.toLowerCase().contains(kata)) {
        return false;
      }
      return true;
    }).toList();

    final grup = kelompokkanRiwayat(disaring, daftarBahan: widget.daftarBahan);
    return [
      for (final g in grup) ...[g, ...g.baris],
    ];
  }

  Widget _filterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: _cariCtrl,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama bahan',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: _cari.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Bersihkan',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _cariCtrl.clear();
                        setState(() => _cari = '');
                      },
                    ),
            ),
            onChanged: (v) => setState(() => _cari = v),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'semua', label: Text('Semua')),
                ButtonSegment(value: 'masuk', label: Text('Masuk')),
                ButtonSegment(value: 'keluar', label: Text('Keluar')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kosong() {
    final difilter = _filter != 'semua' || _cari.trim().isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64, color: Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            Text(difilter ? 'Tidak ada hasil' : 'Belum ada transaksi'),
            const SizedBox(height: 4),
            Text(
              difilter
                  ? 'Coba ubah kata kunci atau filter.'
                  : 'Perubahan stok dari penjualan dan\npenambahan bahan akan muncul di sini.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _baris(BarisRiwayat b) {
    final masuk = b.jenis == 'masuk';
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final warna = masuk
        ? (gelap ? Colors.greenAccent.shade200 : Colors.green.shade700)
        : (gelap ? Colors.redAccent.shade100 : Colors.red.shade700);
    final dihapus = _dihapus(b);

    return ListTile(
      leading: Icon(
        masuk ? Icons.arrow_downward : Icons.arrow_upward,
        color: warna,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(b.namaBahan, overflow: TextOverflow.ellipsis),
          ),
          if (dihapus) ...[
            const SizedBox(width: 8),
            Text(
              'Bahan dihapus',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ],
      ),
      subtitle: b.keterangan.isEmpty
          ? null
          : Text(
              b.keterangan.join(', '),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: Text(
        '${masuk ? '+' : '-'}${fmt(b.jumlah)}'
        '${b.satuan.isEmpty ? '' : ' ${b.satuan}'}',
        style: TextStyle(fontWeight: FontWeight.bold, color: warna),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _susunItem();
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat transaksi')),
      body: Column(
        children: [
          if (widget.riwayat.isNotEmpty) _filterBar(),
          Expanded(
            child: item.isEmpty
                ? _kosong()
                : ListView.builder(
                    itemCount: item.length,
                    itemBuilder: (context, i) {
                      final x = item[i];
                      if (x is GrupRiwayatTanggal) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text(
                            tanggal(x.tanggal),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        );
                      }
                      return _baris(x as BarisRiwayat);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../models/catatan.dart';
import '../utils/format.dart';
import '../utils/tanggal.dart';

/// Kartu ringkasan keuangan (tata letak sempit).
class KartuRingkasan extends StatelessWidget {
  final int saldo;
  final int totalMasuk;
  final int totalKeluar;
  const KartuRingkasan({
    super.key,
    required this.saldo,
    required this.totalMasuk,
    required this.totalKeluar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saldo'),
            Text(
              rupiah(saldo),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: saldo < 0 ? Colors.red : null,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pemasukan\n${rupiah(totalMasuk)}',
                    style: const TextStyle(color: Colors.green),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pengeluaran\n${rupiah(totalKeluar)}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan keuangan dalam satu baris (tata letak sedang/lebar).
class RingkasanBaris extends StatelessWidget {
  final int saldo;
  final int totalMasuk;
  final int totalKeluar;
  const RingkasanBaris({
    super.key,
    required this.saldo,
    required this.totalMasuk,
    required this.totalKeluar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Kotak('Saldo', rupiah(saldo), saldo < 0 ? Colors.red : null),
        _Kotak('Pemasukan', rupiah(totalMasuk), Colors.green),
        _Kotak('Pengeluaran', rupiah(totalKeluar), Colors.red),
      ],
    );
  }
}

class _Kotak extends StatelessWidget {
  final String judul;
  final String isi;
  final Color? warna;
  const _Kotak(this.judul, this.isi, this.warna);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.all(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul),
              Text(
                isi,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip filter keuangan: semua/pemasukan/pengeluaran.
class FilterChipsKeuangan extends StatelessWidget {
  final String filter;
  final ValueChanged<String> onPilih;
  const FilterChipsKeuangan({
    super.key,
    required this.filter,
    required this.onPilih,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final f in ['semua', 'pemasukan', 'pengeluaran'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: filter == f,
                onSelected: (_) => onPilih(f),
              ),
            ),
        ],
      ),
    );
  }
}

/// Daftar catatan keuangan (tata letak sempit/sedang), geser untuk hapus.
class DaftarCatatan extends StatelessWidget {
  final List<Catatan> data;
  final Future<bool> Function(Catatan) onKonfirmasiHapus;
  final void Function(Catatan) onHapus;
  const DaftarCatatan({
    super.key,
    required this.data,
    required this.onKonfirmasiHapus,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: data.length,
      itemBuilder: (context, i) {
        final c = data[i];
        final masuk = c.jenis == 'masuk';
        return Dismissible(
          key: ValueKey(c.id),
          background: Container(color: Colors.red),
          confirmDismiss: (_) => onKonfirmasiHapus(c),
          onDismissed: (_) => onHapus(c),
          child: ListTile(
            leading: Icon(
              masuk ? Icons.arrow_downward : Icons.arrow_upward,
              color: masuk ? Colors.green : Colors.red,
            ),
            title: Text(c.keterangan),
            subtitle: Text(tanggalJam(c.tanggal)),
            trailing: Text(
              '${masuk ? '+' : '-'}${rupiah(c.jumlah)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: masuk ? Colors.green : Colors.red,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tabel catatan keuangan (tata letak lebar ≥840).
class TabelCatatan extends StatelessWidget {
  final List<Catatan> data;
  final Future<bool> Function(Catatan) onKonfirmasiHapus;
  final void Function(Catatan) onHapus;
  const TabelCatatan({
    super.key,
    required this.data,
    required this.onKonfirmasiHapus,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Tanggal & Jam')),
            DataColumn(label: Text('Keterangan')),
            DataColumn(label: Text('Jenis')),
            DataColumn(label: Text('Jumlah'), numeric: true),
            DataColumn(label: Text('')),
          ],
          rows: [
            for (final c in data)
              DataRow(
                cells: [
                  DataCell(Text(tanggalJam(c.tanggal))),
                  DataCell(Text(c.keterangan)),
                  DataCell(
                    Text(c.jenis == 'masuk' ? 'Pemasukan' : 'Pengeluaran'),
                  ),
                  DataCell(
                    Text(
                      rupiah(c.jumlah),
                      style: TextStyle(
                        color: c.jenis == 'masuk' ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                  DataCell(
                    IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await onKonfirmasiHapus(c)) onHapus(c);
                      },
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

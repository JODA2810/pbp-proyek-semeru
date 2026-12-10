import 'package:flutter/material.dart';

import '../../models/transaksi.dart';
import '../../utils/format.dart';

class HalamanRiwayat extends StatelessWidget {
  final List<Transaksi> riwayat;
  const HalamanRiwayat(this.riwayat, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat transaksi')),
      body: riwayat.isEmpty
          ? const Center(child: Text('Belum ada transaksi'))
          : ListView(
              children: [
                for (final t in riwayat)
                  ListTile(
                    leading: Icon(
                      t.jenis == 'masuk'
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                      color: t.jenis == 'masuk' ? Colors.green : Colors.red,
                    ),
                    title: Text(t.namaBahan),
                    subtitle: Text(t.tanggal.toString().substring(0, 10)),
                    trailing: Text(
                      '${t.jenis == 'masuk' ? '+' : '-'}${fmt(t.jumlah)}',
                    ),
                  ),
              ],
            ),
    );
  }
}

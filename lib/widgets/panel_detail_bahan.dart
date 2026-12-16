import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/bahan.dart';
import '../models/kategori.dart';
import '../services/foto.dart';
import '../utils/format.dart';
import '../utils/tanggal.dart';

/// Panel detail bahan di sisi kanan (tata letak lebar ≥600).
class PanelDetailBahan extends StatelessWidget {
  final Bahan bahan;
  final Kategori? kategori;
  final VoidCallback onCatat;
  final VoidCallback onUbah;
  final VoidCallback onFoto;
  const PanelDetailBahan({
    super.key,
    required this.bahan,
    required this.kategori,
    required this.onCatat,
    required this.onUbah,
    required this.onFoto,
  });

  @override
  Widget build(BuildContext context) {
    final b = bahan;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.nama, style: Theme.of(context).textTheme.headlineSmall),
          Text(kategori?.nama ?? 'Tanpa kategori'),
          const SizedBox(height: 16),
          Text('Stok: ${fmt(b.jumlah)} ${b.satuan}'),
          Text('Batas minimum: ${fmt(b.batasMinimum)} ${b.satuan}'),
          Text(b.menipis ? 'Status: menipis' : 'Status: aman'),
          if (b.kedaluwarsa != null)
            Text(
              'Kedaluwarsa: ${tanggal(b.kedaluwarsa!)} (${sisaHari(b.kedaluwarsa!)})',
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onCatat,
            child: const Text('Catat stok masuk/keluar'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onUbah,
            child: const Text('Ubah data bahan'),
          ),
          const SizedBox(height: 8),
          if (b.foto != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Image.memory(base64Decode(b.foto!), height: 160),
            ),
          OutlinedButton.icon(
            onPressed: onFoto,
            icon: const Icon(Icons.photo_camera),
            label: Text(
              adaKamera ? 'Foto bahan (kamera)' : 'Unggah foto bahan (berkas)',
            ),
          ),
        ],
      ),
    );
  }
}

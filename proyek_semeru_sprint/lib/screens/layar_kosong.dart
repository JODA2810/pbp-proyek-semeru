import 'package:flutter/material.dart';

/// Layar placeholder untuk fitur yang belum dikerjakan.
/// Parameter [ikon] dan [keterangan] opsional.
class LayarKosong extends StatelessWidget {
  final String judul;
  final IconData ikon;
  final String? keterangan;

  const LayarKosong(
    this.judul, {
    super.key,
    this.ikon = Icons.construction_outlined,
    this.keterangan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 64, color: tema.disabledColor),
              const SizedBox(height: 16),
              Text(
                '$judul belum tersedia',
                textAlign: TextAlign.center,
                style: tema.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                keterangan ?? 'Fitur ini sedang dalam pengerjaan.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              if (Navigator.canPop(context)) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Kembali'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../models/pengguna.dart';
import '../../services/auth_service.dart';

/// Kelola akun pengguna (khusus owner): tambah akun, nonaktifkan akun,
/// dan ganti password akun mana pun.
class KelolaAkun extends StatelessWidget {
  const KelolaAkun({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Akun')),
      body: ListenableBuilder(
        listenable: AuthService.instance,
        builder: (context, _) {
          final daftar = AuthService.instance.daftarPengguna;
          if (daftar.isEmpty) {
            return const Center(child: Text('Belum ada akun'));
          }
          return ListView.builder(
            itemCount: daftar.length,
            itemBuilder: (context, i) {
              final p = daftar[i];
              final diriSendiri = p.id == AuthService.instance.pengguna?.id;
              return ListTile(
                leading: CircleAvatar(
                  child: Icon(
                    p.isOwner ? Icons.admin_panel_settings : Icons.person,
                  ),
                ),
                title: Text(p.nama),
                subtitle: Text(
                  '@${p.username} • ${p.labelPeran}'
                  '${p.aktif ? '' : ' • Nonaktif'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Ganti password ${p.nama}',
                      icon: const Icon(Icons.lock_reset),
                      onPressed: () => _gantiPassword(context, p),
                    ),
                    if (p.aktif && !diriSendiri)
                      IconButton(
                        tooltip: 'Nonaktifkan ${p.nama}',
                        icon: const Icon(Icons.block),
                        onPressed: () => _nonaktifkan(context, p),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _tambah(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah akun'),
      ),
    );
  }

  Future<void> _tambah(BuildContext context) async {
    final namaCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    Peran peran = Peran.karyawan;
    String? error;
    bool memproses = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Tambah akun'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: namaCtrl,
                  enabled: !memproses,
                  decoration: const InputDecoration(labelText: 'Nama lengkap'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: userCtrl,
                  enabled: !memproses,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Username'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  enabled: !memproses,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password (minimal 6 karakter)',
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                SegmentedButton<Peran>(
                  segments: const [
                    ButtonSegment(
                      value: Peran.karyawan,
                      label: Text('Karyawan'),
                    ),
                    ButtonSegment(value: Peran.owner, label: Text('Owner')),
                  ],
                  selected: {peran},
                  onSelectionChanged: memproses
                      ? null
                      : (s) => setDialog(() => peran = s.first),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: memproses ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: memproses
                  ? null
                  : () async {
                      setDialog(() {
                        memproses = true;
                        error = null;
                      });
                      final err = await AuthService.instance.tambahPengguna(
                        nama: namaCtrl.text,
                        username: userCtrl.text,
                        password: passCtrl.text,
                        peran: peran,
                      );
                      if (!ctx.mounted) return;
                      if (err == null) {
                        Navigator.pop(ctx);
                      } else {
                        setDialog(() {
                          memproses = false;
                          error = err;
                        });
                      }
                    },
              child: memproses
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    namaCtrl.dispose();
    userCtrl.dispose();
    passCtrl.dispose();
  }

  Future<void> _nonaktifkan(BuildContext context, Pengguna p) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nonaktifkan akun?'),
        content: Text(
          'Akun "${p.nama}" (@${p.username}) tidak akan bisa login lagi. '
          'Data akun tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    final err = await AuthService.instance.nonaktifkanPengguna(p.id);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _gantiPassword(BuildContext context, Pengguna p) async {
    final passCtrl = TextEditingController();
    String? error;
    bool memproses = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('Ganti password ${p.nama}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: passCtrl,
                  enabled: !memproses,
                  obscureText: true,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Password baru (minimal 6 karakter)',
                  ),
                  textInputAction: TextInputAction.done,
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: memproses ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: memproses
                  ? null
                  : () async {
                      setDialog(() {
                        memproses = true;
                        error = null;
                      });
                      final err = await AuthService.instance
                          .gantiPasswordPengguna(p.id, passCtrl.text);
                      if (!ctx.mounted) return;
                      if (err == null) {
                        Navigator.pop(ctx);
                      } else {
                        setDialog(() {
                          memproses = false;
                          error = err;
                        });
                      }
                    },
              child: memproses
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
  }
}

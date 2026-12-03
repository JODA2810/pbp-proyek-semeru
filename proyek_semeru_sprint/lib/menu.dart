import 'package:flutter/material.dart';

import 'api.dart';

// Kartu #7: menu dan resep dari backend DapurCerdas.
// Lebar 600 ke atas: daftar menu di kiri, resep di kanan (sama dengan layar stok).
class HalamanMenu extends StatefulWidget {
  const HalamanMenu({super.key});

  @override
  State<HalamanMenu> createState() => _HalamanMenuState();
}

class _HalamanMenuState extends State<HalamanMenu> {
  List<Menu>? _menu; // null = sedang memuat
  String? _galat;
  int? _terpilihId;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _galat = null;
      _menu = null;
    });
    try {
      final menu = await ambilMenu();
      if (mounted) setState(() => _menu = menu);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGagal(e));
    }
  }

  Widget _daftar(List<Menu> menu, {required bool lebar}) => ListView(
    children: [
      for (final m in menu)
        ListTile(
          selected: lebar && m.id == _terpilihId,
          title: Text(m.nama),
          trailing: Text(rupiah(m.harga)),
          onTap: lebar
              ? () => setState(() => _terpilihId = m.id)
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: Text(m.nama)),
                      body: PanelResep(menuId: m.id),
                    ),
                  ),
                ),
        ),
    ],
  );

  Widget _isi() {
    final menu = _menu;
    if (_galat != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_galat!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (menu == null) return const Center(child: CircularProgressIndicator());
    if (menu.isEmpty) return const Center(child: Text('Belum ada menu.'));
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 600) return _daftar(menu, lebar: false);
        final id = _terpilihId;
        return Row(
          children: [
            SizedBox(width: 320, child: _daftar(menu, lebar: true)),
            const VerticalDivider(width: 1),
            Expanded(
              child: id == null
                  ? const Center(child: Text('Pilih menu di sebelah kiri'))
                  : PanelResep(key: ValueKey(id), menuId: id),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu & Resep'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _muat,
          ),
        ],
      ),
      body: _isi(),
    );
  }
}

// Harga dan bahan resep satu menu, dimuat dari GET /menu/{id}.
class PanelResep extends StatefulWidget {
  const PanelResep({super.key, required this.menuId});

  final int menuId;

  @override
  State<PanelResep> createState() => _PanelResepState();
}

class _PanelResepState extends State<PanelResep> {
  DetailMenu? _detail;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final d = await ambilDetailMenu(widget.menuId);
      if (mounted) setState(() => _detail = d);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGagal(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    if (_galat != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_galat!),
            TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (d == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(d.menu.nama, style: Theme.of(context).textTheme.titleLarge),
        Text(rupiah(d.menu.harga)),
        const SizedBox(height: 16),
        Text('Resep', style: Theme.of(context).textTheme.titleMedium),
        if (d.resep.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Resep belum diisi.'),
          )
        else
          for (final r in d.resep)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(r.namaBahan),
              trailing: Text('${_angka(r.takaran)} ${r.satuan}'),
            ),
      ],
    );
  }
}

// 1.0 menjadi "1", 0.15 tetap "0.15".
String _angka(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

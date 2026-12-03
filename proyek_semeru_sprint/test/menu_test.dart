// Kartu #7: menu dan resep dari backend, diuji dengan server palsu (MockClient).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyek_semeru_sprint/api.dart';
import 'package:proyek_semeru_sprint/menu.dart';

final _menu = [
  {'id': 1, 'nama': 'Es Kopi Susu', 'harga': 18000},
  {'id': 2, 'nama': 'Kopi Hitam', 'harga': 12000},
];

final _resep = {
  1: [
    {'nama_bahan': 'Biji kopi', 'satuan': 'kg', 'takaran': 0.02},
    {'nama_bahan': 'Cup 12 oz', 'satuan': 'pcs', 'takaran': 1.0},
  ],
  2: [
    {'nama_bahan': 'Biji kopi', 'satuan': 'kg', 'takaran': 0.015},
  ],
};

var _serverMati = false;

Future<http.Response> _server(http.Request req) async {
  if (_serverMati) throw http.ClientException('mati');
  http.Response balas(Object isi, [int kode = 200]) =>
      http.Response(jsonEncode(isi), kode);
  final p = req.url.pathSegments;
  if (p.length == 1 && p[0] == 'menu') return balas(_menu);
  if (p.length == 2 && p[0] == 'menu') {
    final id = int.parse(p[1]);
    final m = _menu.where((m) => m['id'] == id);
    if (m.isEmpty) return balas({'detail': 'Menu tidak ditemukan'}, 404);
    return balas({...m.first, 'resep': _resep[id]});
  }
  return balas({'detail': 'tidak ada'}, 404);
}

Future<void> _buka(WidgetTester tester, double lebar) async {
  tester.view.physicalSize = Size(lebar, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: HalamanMenu()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    klien = MockClient(_server);
    _serverMati = false;
  });

  test('rupiah memberi titik ribuan', () {
    expect(rupiah(18000), 'Rp18.000');
    expect(rupiah(500), 'Rp500');
    expect(rupiah(1250000), 'Rp1.250.000');
  });

  testWidgets(
    'lebar 1000: menu dari server, ketuk menampilkan resep di kanan',
    (tester) async {
      await _buka(tester, 1000);
      expect(find.text('Es Kopi Susu'), findsOneWidget);
      expect(find.text('Rp18.000'), findsOneWidget);
      expect(find.text('Pilih menu di sebelah kiri'), findsOneWidget);

      await tester.tap(find.text('Es Kopi Susu'));
      await tester.pumpAndSettle();
      expect(find.text('Biji kopi'), findsOneWidget);
      expect(find.text('1 pcs'), findsOneWidget);

      await tester.tap(find.text('Kopi Hitam'));
      await tester.pumpAndSettle();
      expect(find.text('0.015 kg'), findsOneWidget);
      expect(find.text('Cup 12 oz'), findsNothing);
    },
  );

  testWidgets('lebar 400: ketuk menu membuka halaman resep', (tester) async {
    await _buka(tester, 400);
    expect(find.text('Pilih menu di sebelah kiri'), findsNothing);
    await tester.tap(find.text('Es Kopi Susu'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Biji kopi'), findsOneWidget);
  });

  testWidgets('server mati: pesan dan tombol Coba lagi', (tester) async {
    _serverMati = true;
    await _buka(tester, 400);
    expect(
      find.text('Server tidak bisa dihubungi. Periksa koneksi.'),
      findsOneWidget,
    );
    _serverMati = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Es Kopi Susu'), findsOneWidget);
  });
}

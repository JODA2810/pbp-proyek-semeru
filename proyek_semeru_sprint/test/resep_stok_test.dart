import 'package:flutter_test/flutter_test.dart';
import 'package:proyek_semeru_sprint/models/bahan.dart';
import 'package:proyek_semeru_sprint/models/menu_makanan.dart';
import 'package:proyek_semeru_sprint/models/resep_item.dart';
import 'package:proyek_semeru_sprint/models/transaksi.dart';
import 'package:proyek_semeru_sprint/screens/stok/halaman_riwayat.dart';
import 'package:proyek_semeru_sprint/services/potong_stok_resep.dart';

Bahan susu({double jumlah = 10}) =>
    Bahan(id: 1, nama: 'Susu', satuan: 'liter', jumlah: jumlah);

MenuMakanan esKopi() => MenuMakanan(
  id: 10,
  nama: 'Es Kopi Susu',
  harga: 18000,
  resep: [ResepItem(bahanId: 1, jumlah: 0.5)],
);

void main() {
  group('hitungKebutuhan', () {
    test('mengagregasikan bahan yang sama dari beberapa menu', () {
      final menu2 = MenuMakanan(
        id: 11,
        nama: 'Susu Cokelat',
        harga: 15000,
        resep: [ResepItem(bahanId: 1, jumlah: 0.25)],
      );
      final hasil = hitungKebutuhan([(esKopi(), 2), (menu2, 4)]);
      // 2 x 0,5 + 4 x 0,25 = 2 liter
      expect(hasil, {1: 2.0});
    });
  });

  group('validasiPotongStok', () {
    test('stok cukup -> null', () {
      expect(validasiPotongStok([(esKopi(), 4)], [susu()]), isNull);
    });

    test('menu tanpa resep -> diblokir', () {
      final menu = MenuMakanan(id: 12, nama: 'Kerupuk', harga: 5000);
      expect(
        validasiPotongStok([(menu, 1)], [susu()]),
        contains('belum punya resep'),
      );
    });

    test('stok kurang -> diblokir', () {
      expect(
        validasiPotongStok([(esKopi(), 5)], [susu(jumlah: 1)]),
        contains('tidak cukup'),
      );
    });

    test('bahan resep hilang dari stok -> diblokir', () {
      expect(
        validasiPotongStok([(esKopi(), 1)], []),
        contains('tidak ditemukan'),
      );
    });
  });

  group('potongStokResep', () {
    test('stok berkurang dan transaksi keluar tercatat', () {
      final bahan = [susu()];
      final trx = potongStokResep(
        [(esKopi(), 4)],
        bahan,
        tanggal: DateTime(2026, 12, 11),
        keterangan: 'Penjualan kasir: Es Kopi Susu x4',
      );
      expect(bahan.single.jumlah, 8);
      expect(trx, hasLength(1));
      expect(trx.single.jenis, 'keluar');
      expect(trx.single.jumlah, 2);
      expect(trx.single.satuan, 'liter');
      expect(trx.single.keterangan, contains('Es Kopi Susu x4'));
    });
  });

  group('kelompokkanRiwayat', () {
    test('per tanggal, bahan+jenis sama dijumlahkan', () {
      final riwayat = [
        Transaksi(
          1,
          'Susu',
          'keluar',
          1,
          DateTime(2026, 12, 11, 9),
          satuan: 'liter',
          keterangan: 'Penjualan A',
        ),
        Transaksi(
          1,
          'Susu',
          'keluar',
          0.5,
          DateTime(2026, 12, 11, 15),
          satuan: 'liter',
          keterangan: 'Penjualan B',
        ),
        Transaksi(
          1,
          'Susu',
          'masuk',
          5,
          DateTime(2026, 12, 10, 8),
          satuan: 'liter',
        ),
      ];
      final grup = kelompokkanRiwayat(riwayat);
      expect(grup, hasLength(2));
      expect(grup.first.tanggal, DateTime(2026, 12, 11));
      expect(grup.first.baris.single.jumlah, 1.5);
      expect(
        grup.first.baris.single.keterangan,
        containsAll(['Penjualan A', 'Penjualan B']),
      );
      expect(grup.last.baris.single.jenis, 'masuk');
    });

    test('data lama tanpa satuan memakai satuan bahan', () {
      final riwayat = [
        Transaksi(1, 'Susu', 'keluar', 2, DateTime(2026, 12, 11)),
      ];
      final grup = kelompokkanRiwayat(riwayat, daftarBahan: [susu()]);
      expect(grup.single.baris.single.satuan, 'liter');
    });
  });

  group('Transaksi JSON', () {
    test('data lama tanpa keterangan/satuan tetap termuat', () {
      final t = Transaksi.fromJson({
        'bahanId': 1,
        'namaBahan': 'Susu',
        'jenis': 'keluar',
        'jumlah': 2,
        'tanggal': '2026-12-11T09:00:00.000',
      });
      expect(t.keterangan, '');
      expect(t.satuan, '');
    });

    test('round-trip mempertahankan keterangan & satuan', () {
      final asli = Transaksi(
        1,
        'Susu',
        'keluar',
        2,
        DateTime(2026, 12, 11),
        keterangan: 'Penjualan kasir',
        satuan: 'liter',
      );
      final hasil = Transaksi.fromJson(asli.toJson());
      expect(hasil.keterangan, 'Penjualan kasir');
      expect(hasil.satuan, 'liter');
    });
  });
}

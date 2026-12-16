import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyek_semeru_sprint/models/bahan.dart';
import 'package:proyek_semeru_sprint/models/kategori.dart';
import 'package:proyek_semeru_sprint/services/penyimpanan_kategori.dart';
import 'package:proyek_semeru_sprint/utils/format.dart';
import 'package:proyek_semeru_sprint/utils/tanggal.dart';
import 'package:shared_preferences/shared_preferences.dart';

TextEditingValue nilai(String teks, int kursor) => TextEditingValue(
  text: teks,
  selection: TextSelection.collapsed(offset: kursor),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PemformatRibuan', () {
    const f = PemformatRibuan();

    test('100000 menjadi 100.000 dengan kursor di akhir', () {
      final hasil = f.formatEditUpdate(
        const TextEditingValue(text: ''),
        nilai('100000', 6),
      );
      expect(hasil.text, '100.000');
      expect(hasil.selection.end, 7);
    });

    test('teks kosong menjadi kosong', () {
      final hasil = f.formatEditUpdate(nilai('1', 1), nilai('', 0));
      expect(hasil.text, '');
    });

    test('menghapus titik: titik tergambar lagi, kursor sebelum titik', () {
      // Kursor semula setelah '.' pada '100.000', backspace menghapus titik.
      final hasil = f.formatEditUpdate(nilai('100.000', 4), nilai('100000', 3));
      expect(hasil.text, '100.000');
      expect(hasil.selection.end, 3);
    });

    test('formatAngkaRibuan & parseRupiah saling balik', () {
      expect(formatAngkaRibuan(100000), '100.000');
      expect(formatAngkaRibuan(1500000), '1.500.000');
      expect(formatAngkaRibuan(0), '0');
      expect(parseRupiah('100.000'), 100000);
      expect(parseRupiah('1.500.000'), 1500000);
      expect(parseRupiah(''), 0);
      expect(rupiah(100000), 'Rp 100.000');
    });
  });

  group('tanggalJam & gabungTanggalJam', () {
    test('menampilkan tanggal dan jam:menit', () {
      expect(
        tanggalJam(DateTime(2026, 12, 11, 14, 30, 45)),
        '11/12/2026 14:30',
      );
      expect(tanggalJam(DateTime(2026, 1, 2, 9, 5)), '02/01/2026 09:05');
    });

    test('tanggal dari picker (00:00) digabung jam sekarang', () {
      final hasil = gabungTanggalJam(
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 11, 14, 30, 15),
      );
      expect(hasil, DateTime(2026, 12, 10, 14, 30, 15));
    });
  });

  group('satuan pack', () {
    test("daftar satuan memakai 'pack', bukan 'pak'", () {
      expect(daftarSatuan, contains('pack'));
      expect(daftarSatuan, isNot(contains('pak')));
    });

    test("fromJson menormalisasi satuan lama 'pak' menjadi 'pack'", () {
      final b = Bahan.fromJson({
        'id': 9,
        'nama': 'Mie instan',
        'satuan': 'pak',
        'jumlah': 3,
        'batasMinimum': 1,
      });
      expect(b.satuan, 'pack');
    });
  });

  group('penyimpanan kategori', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('JSON kategori round-trip termasuk warna', () {
      const asli = Kategori(7, 'Sayur', Color(0xFF43A047));
      final hasil = Kategori.fromJson(asli.toJson());
      expect(hasil.id, 7);
      expect(hasil.nama, 'Sayur');
      expect(hasil.warna, asli.warna);
    });

    test('pertama kali memakai seed, lalu yang tersimpan', () async {
      final awal = await muatKategori();
      expect(awal.map((k) => k.id), [1, 2, 3, 4]);
      expect(awal.map((k) => k.nama), ['Saus', 'Protein', 'Bumbu', 'Kemasan']);

      final baru = Kategori(
        idKategoriBerikutnya(awal),
        'Sayur',
        warnaKategoriBerikutnya(awal),
      );
      expect(baru.id, 5);
      await simpanKategori([...awal, baru]);

      final dimuat = await muatKategori();
      expect(dimuat, hasLength(5));
      expect(dimuat.last.nama, 'Sayur');
    });
  });
}

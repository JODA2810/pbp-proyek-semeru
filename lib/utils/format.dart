import 'package:flutter/services.dart';

/// Format angka stok: 12.0 -> '12', 2.5 -> '2.5'.
String fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

/// Kelompokkan angka per ribuan dengan '.': 100000 -> '100.000'.
String formatAngkaRibuan(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}$buf';
}

/// Format rupiah: 1500000 -> Rp 1.500.000.
String rupiah(int v) => 'Rp ${formatAngkaRibuan(v)}';

/// Baca angka rupiah dari teks berformat: '100.000' -> 100000.
int parseRupiah(String teks) {
  final digits = teks.replaceAll(RegExp(r'\D'), '');
  return int.tryParse(digits) ?? 0;
}

/// Formatter kolom uang: mengetik 100000 tampil sebagai 100.000.
/// Hanya digit yang dipertahankan; titik ribuan digambar ulang di setiap
/// perubahan dan posisi kursor dipetakan berdasarkan jumlah digit
/// di sebelah kirinya, sehingga menghapus melewati titik tetap wajar
/// (titik tergambar lagi, backspace berikutnya menghapus digit).
class PemformatRibuan extends TextInputFormatter {
  const PemformatRibuan();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final terformat = formatAngkaRibuan(int.parse(digits));

    final sampaiKursor = newValue.text.substring(
      0,
      newValue.selection.end.clamp(0, newValue.text.length),
    );
    final jumlahDigit = sampaiKursor.replaceAll(RegExp(r'\D'), '').length;

    int posisi;
    if (jumlahDigit <= 0) {
      posisi = 0;
    } else if (jumlahDigit >= digits.length) {
      posisi = terformat.length;
    } else {
      posisi = terformat.length;
      var terlihat = 0;
      for (int i = 0; i < terformat.length; i++) {
        if (RegExp(r'\d').hasMatch(terformat[i])) {
          terlihat++;
          if (terlihat == jumlahDigit) {
            posisi = i + 1;
            break;
          }
        }
      }
    }
    return TextEditingValue(
      text: terformat,
      selection: TextSelection.collapsed(offset: posisi),
    );
  }
}

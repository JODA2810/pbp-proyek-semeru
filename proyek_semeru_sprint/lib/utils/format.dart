/// Format angka stok: 12.0 -> '12', 2.5 -> '2.5'.
String fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

/// Format rupiah: 1500000 -> Rp 1.500.000.
String rupiah(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}Rp $buf';
}

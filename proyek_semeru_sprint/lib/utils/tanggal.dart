String tanggal(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

int selisihHari(DateTime d) {
  final n = DateTime.now();
  return DateTime(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime(n.year, n.month, n.day)).inDays;
}

String sisaHari(DateTime d) {
  final h = selisihHari(d);
  if (h < 0) return 'sudah kedaluwarsa ${-h} hari lalu';
  if (h == 0) return 'kedaluwarsa hari ini';
  return '$h hari lagi';
}

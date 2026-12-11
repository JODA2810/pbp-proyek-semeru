String tanggal(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Tanggal + jam: 11/12/2026 14:30. Detik tidak ditampilkan.
String tanggalJam(DateTime d) =>
    '${tanggal(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Gabungkan tanggal [tanggal] (mis. dari date picker yang selalu
/// bermula 00:00) dengan jam dari [jamReferensi] — dipakai dengan
/// `DateTime.now()` supaya jam catatan selalu jam sekarang, tanpa pemilih jam.
DateTime gabungTanggalJam(DateTime tanggal, DateTime jamReferensi) => DateTime(
  tanggal.year,
  tanggal.month,
  tanggal.day,
  jamReferensi.hour,
  jamReferensi.minute,
  jamReferensi.second,
);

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

class ResepItem {
  final int bahanId;
  final double jumlah;

  const ResepItem({required this.bahanId, required this.jumlah});

  Map<String, dynamic> toJson() => {'bahanId': bahanId, 'jumlah': jumlah};

  factory ResepItem.fromJson(Map<String, dynamic> j) => ResepItem(
    bahanId: j['bahanId'] as int,
    jumlah: (j['jumlah'] as num).toDouble(),
  );
}

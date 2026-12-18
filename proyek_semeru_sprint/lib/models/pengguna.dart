import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

enum Peran { owner, karyawan }

class Pengguna {
  final int id;
  final String nama;
  final String username; // disimpan huruf kecil
  final Peran peran;
  final String salt;
  final String passwordHash;
  final bool aktif;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.username,
    required this.peran,
    required this.salt,
    required this.passwordHash,
    this.aktif = true,
  });

  bool get isOwner => peran == Peran.owner;
  String get labelPeran => isOwner ? 'Owner' : 'Karyawan';

  // ---------- Password ----------
  static String buatSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  bool cocokPassword(String password) =>
      hash(password, salt) == passwordHash;

  factory Pengguna.baru({
    required int id,
    required String nama,
    required String username,
    required String password,
    required Peran peran,
  }) {
    final salt = buatSalt();
    return Pengguna(
      id: id,
      nama: nama.trim(),
      username: username.trim().toLowerCase(),
      peran: peran,
      salt: salt,
      passwordHash: hash(password, salt),
    );
  }

  Pengguna copyWith({
    String? nama,
    String? salt,
    String? passwordHash,
    bool? aktif,
  }) =>
      Pengguna(
        id: id,
        nama: nama ?? this.nama,
        username: username,
        peran: peran,
        salt: salt ?? this.salt,
        passwordHash: passwordHash ?? this.passwordHash,
        aktif: aktif ?? this.aktif,
      );

  // ---------- JSON ----------
  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'username': username,
        'peran': peran.name,
        'salt': salt,
        'passwordHash': passwordHash,
        'aktif': aktif,
      };

  factory Pengguna.fromJson(Map<String, dynamic> j) => Pengguna(
        id: j['id'] as int,
        nama: j['nama'] as String,
        username: j['username'] as String,
        peran: j['peran'] == 'owner' ? Peran.owner : Peran.karyawan,
        salt: j['salt'] as String,
        passwordHash: j['passwordHash'] as String,
        aktif: (j['aktif'] as bool?) ?? true,
      );
}
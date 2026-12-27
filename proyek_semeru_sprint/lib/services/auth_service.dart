import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pengguna.dart';

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kPengguna = 'auth_pengguna';
  static const _kSesi = 'auth_sesi_id';

  List<Pengguna> _daftar = [];
  Pengguna? _aktif;

  Pengguna? get pengguna => _aktif;
  bool get sudahLogin => _aktif != null;
  bool get isOwner => _aktif?.isOwner ?? false;
  List<Pengguna> get daftarPengguna => List.unmodifiable(_daftar);

  // ---------- Inisialisasi ----------
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final mentah = prefs.getString(_kPengguna);

    if (mentah != null) {
      try {
        _daftar = (jsonDecode(mentah) as List)
            .map((e) => Pengguna.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _daftar = [];
      }
    }

    // Pertama kali dipakai: buat akun awal.
    // PENTING: password ini harus segera diganti.
    if (_daftar.isEmpty) {
      _daftar = [
        Pengguna.baru(
          id: 1,
          nama: 'Owner',
          username: 'owner',
          password: 'owner123',
          peran: Peran.owner,
        ),
        Pengguna.baru(
          id: 2,
          nama: 'Karyawan',
          username: 'karyawan',
          password: 'karyawan123',
          peran: Peran.karyawan,
        ),
      ];
      await _simpan();
    }

    // Pulihkan sesi terakhir.
    final idSesi = prefs.getInt(_kSesi);
    if (idSesi != null) {
      for (final p in _daftar) {
        if (p.id == idSesi && p.aktif) _aktif = p;
      }
    }
  }

  // ---------- Login / logout ----------
  /// Mengembalikan null kalau berhasil, atau teks pesan error.
  Future<String?> login(String username, String password) async {
    final u = username.trim().toLowerCase();
    if (u.isEmpty || password.isEmpty) {
      return 'Username dan password wajib diisi';
    }

    Pengguna? ketemu;
    for (final p in _daftar) {
      if (p.username == u) ketemu = p;
    }
    // Pesan sengaja sama supaya username tidak bisa ditebak.
    if (ketemu == null || !ketemu.cocokPassword(password)) {
      return 'Username atau password salah';
    }
    if (!ketemu.aktif) return 'Akun ini sudah dinonaktifkan';

    _aktif = ketemu;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSesi, ketemu.id);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _aktif = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSesi);
    notifyListeners();
  }

  // ---------- Kelola akun (khusus owner) ----------
  Future<String?> tambahPengguna({
    required String nama,
    required String username,
    required String password,
    Peran peran = Peran.karyawan,
  }) async {
    if (!isOwner) return 'Hanya owner yang bisa menambah akun';
    if (nama.trim().isEmpty || username.trim().isEmpty) {
      return 'Nama dan username wajib diisi';
    }
    if (password.length < 6) return 'Password minimal 6 karakter';
    final u = username.trim().toLowerCase();
    if (_daftar.any((p) => p.username == u)) {
      return 'Username sudah dipakai';
    }

    final idBaru = _daftar.fold<int>(0, (m, p) => p.id > m ? p.id : m) + 1;
    _daftar.add(
      Pengguna.baru(
        id: idBaru,
        nama: nama,
        username: u,
        password: password,
        peran: peran,
      ),
    );
    await _simpan();
    notifyListeners();
    return null;
  }

  /// Nonaktifkan akun (bukan hapus), supaya data lama tetap utuh.
  Future<String?> nonaktifkanPengguna(int id) async {
    if (!isOwner) return 'Hanya owner yang bisa menonaktifkan akun';
    if (id == _aktif?.id) return 'Tidak bisa menonaktifkan akun sendiri';
    final i = _daftar.indexWhere((p) => p.id == id);
    if (i < 0) return 'Akun tidak ditemukan';
    _daftar[i] = _daftar[i].copyWith(aktif: false);
    await _simpan();
    notifyListeners();
    return null;
  }

  Future<String?> gantiPassword(String lama, String baru) async {
    final p = _aktif;
    if (p == null) return 'Belum login';
    if (!p.cocokPassword(lama)) return 'Password lama salah';
    return _setPassword(p.id, baru);
  }

  /// Ganti password akun mana pun (khusus owner, untuk akun yang lupa).
  Future<String?> gantiPasswordPengguna(int id, String baru) async {
    if (!isOwner) return 'Hanya owner yang bisa mengganti password akun lain';
    return _setPassword(id, baru);
  }

  Future<String?> _setPassword(int id, String baru) async {
    if (baru.length < 6) return 'Password baru minimal 6 karakter';
    final i = _daftar.indexWhere((x) => x.id == id);
    if (i < 0) return 'Akun tidak ditemukan';

    final salt = Pengguna.buatSalt();
    final diperbarui = _daftar[i].copyWith(
      salt: salt,
      passwordHash: Pengguna.hash(baru, salt),
    );
    _daftar[i] = diperbarui;
    if (_aktif?.id == id) _aktif = diperbarui;
    await _simpan();
    notifyListeners();
    return null;
  }

  Future<void> _simpan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kPengguna,
      jsonEncode(_daftar.map((p) => p.toJson()).toList()),
    );
  }
}

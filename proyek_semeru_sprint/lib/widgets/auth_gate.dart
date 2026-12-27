import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import '../screens/auth/halaman_login.dart';
import '../services/auth_service.dart';

/// Belum login → tampilkan login. Sudah login → tampilkan [builder].
/// Otomatis berpindah saat login/logout.
class AuthGate extends StatelessWidget {
  final Widget Function(Pengguna pengguna) builder;

  const AuthGate({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final p = AuthService.instance.pengguna;
        return p == null ? const HalamanLogin() : builder(p);
      },
    );
  }
}
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/menu_makanan.dart';

const kunciMenu = 'menu';

Future<List<MenuMakanan>> muatMenu() async {
  final p = await SharedPreferences.getInstance();
  final teks = p.getString(kunciMenu);
  if (teks == null) return [];
  return (jsonDecode(teks) as List)
      .map((e) => MenuMakanan.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> simpanMenu(List<MenuMakanan> daftar) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(
    kunciMenu,
    jsonEncode(daftar.map((e) => e.toJson()).toList()),
  );
}

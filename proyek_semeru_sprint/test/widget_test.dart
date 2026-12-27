import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyek_semeru_sprint/main.dart';
import 'package:proyek_semeru_sprint/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // AuthGate menahan halaman utama sampai login; masuk sebagai owner.
    await AuthService.instance.init();
    await AuthService.instance.login('owner', 'owner123');
  });

  tearDown(() async {
    await AuthService.instance.logout();
  });

  testWidgets('lebar 400: satu kolom, tanpa panel detail', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const DapurCerdasApp());
    await t.pumpAndSettle();
    expect(find.text('Saus tomat'), findsOneWidget);
    expect(find.text('Pilih bahan di sebelah kiri'), findsNothing);
  });

  testWidgets('lebar 1000: daftar dan panel detail berdampingan', (t) async {
    t.view.physicalSize = const Size(1000, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const DapurCerdasApp());
    await t.pumpAndSettle();
    expect(find.text('Saus tomat'), findsOneWidget);
    expect(find.text('Pilih bahan di sebelah kiri'), findsOneWidget);
  });
}

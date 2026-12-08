import 'package:dibuang_sayang_mobile/core/app_routes.dart';
import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRequest extends CookieRequest {
  _FakeRequest(this.role);

  final String role;
  bool loggedOut = false;

  Map<String, dynamic> get _user => {'username': 'budi', 'role': role};

  @override
  Future<dynamic> login(String url, dynamic data) async {
    loggedIn = true;
    jsonData = _user;
    return _user;
  }

  @override
  Future<dynamic> logout(String url) async {
    loggedIn = false;
    loggedOut = true;
    return {'status': true};
  }

  @override
  Future<dynamic> get(String url) async => url.endsWith('/me/') ? _user : [];
}

Widget _app(CookieRequest request) {
  return MultiProvider(
    providers: [
      Provider<CookieRequest>.value(value: request),
      ChangeNotifierProvider(create: (_) => OrderProvider()),
    ],
    child: const MaterialApp(onGenerateRoute: AppRoutes.onGenerateRoute),
  );
}

void main() {
  testWidgets('akun mitra ditolak di tab Konsumen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final request = _FakeRequest('partner');
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'budi');
    await tester.enterText(find.byType(TextFormField).last, 'rahasia123');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(request.loggedOut, isTrue);
    expect(find.text('Akun ini terdaftar sebagai Mitra. Pilih tab Mitra.'), findsOneWidget);
    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });

  testWidgets('Ingat saya langsung masuk ke beranda', (tester) async {
    SharedPreferences.setMockInitialValues({'remember_me': true});
    await tester.pumpWidget(_app(_FakeRequest('buyer')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('tanpa Ingat saya tetap di halaman masuk', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(_app(_FakeRequest('buyer')));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });
}

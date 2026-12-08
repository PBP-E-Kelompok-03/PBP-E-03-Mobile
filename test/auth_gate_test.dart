import 'package:dibuang_sayang_mobile/providers/order_provider.dart';
import 'package:dibuang_sayang_mobile/screens/login.dart';
import 'package:dibuang_sayang_mobile/widgets/auth_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class _FakeRequest extends CookieRequest {
  _FakeRequest(this.me);

  final Map<String, dynamic> me;

  @override
  Future<dynamic> get(String url) async => me;
}

Future<void> _pump(WidgetTester tester, CookieRequest request) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CookieRequest>.value(value: request),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: const MaterialApp(home: AuthGate(child: Text('isi home'))),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('restores role from server when session data is empty', (tester) async {
    final request = _FakeRequest({'id': 1, 'username': 'a', 'role': 'buyer'});
    await _pump(tester, request);
    expect(find.text('isi home'), findsOneWidget);
    expect(request.jsonData['role'], 'buyer');
  });

  testWidgets('shows login when there is no valid session', (tester) async {
    await _pump(tester, _FakeRequest({'error': 'Belum login.'}));
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('isi home'), findsNothing);
  });
}

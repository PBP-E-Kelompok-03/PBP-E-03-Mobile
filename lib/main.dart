import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'providers/order_provider.dart';
import 'screens/login.dart';
import 'services/order_cache.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CookieRequest>(create: (_) => CookieRequest()),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider(cache: PrefsOrderCache())),
      ],
      child: MaterialApp(
        title: 'Dibuang Sayang',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme:
              ColorScheme.fromSeed(seedColor: kGreen, secondary: kOrange),
          scaffoldBackgroundColor: kBackground,
          appBarTheme: const AppBarTheme(
              backgroundColor: kGreen, foregroundColor: Colors.white),
          useMaterial3: true,
        ),
        home: const LoginPage(),
      ),
    );
  }
}

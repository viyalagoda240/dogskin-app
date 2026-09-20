import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/repository.dart';
import 'core/token_storage.dart';
import 'ml/classifier.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = TokenStorage();
  final api = ApiClient(storage);

  runApp(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      Provider<Repository>(create: (_) => Repository(api)),
      Provider<SkinClassifier>(create: (_) => SkinClassifier(), dispose: (_, c) => c.dispose()),
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(api, storage)..bootstrap()),
    ],
    child: const DogSkinApp(),
  ));
}

class DogSkinApp extends StatelessWidget {
  const DogSkinApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C7B));
    return MaterialApp(
      title: 'DogSkin',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: const AuthGate(),
    );
  }
}

/// Shows splash -> login or home, depending on the login state.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthStatus? _last;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // when the user logs out from a deep screen, close all pushed screens
    if (_last == AuthStatus.authenticated && auth.status == AuthStatus.unauthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => navigatorKey.currentState?.popUntil((r) => r.isFirst));
    }
    _last = auth.status;

    switch (auth.status) {
      case AuthStatus.authenticated:
        return const HomeShell();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.unknown:
        return Scaffold(
          body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.pets, size: 72, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('DogSkin', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              if (auth.startupError == null)
                const CircularProgressIndicator()
              else ...[
                Padding(padding: const EdgeInsets.symmetric(horizontal: 32), child: Text(auth.startupError!, textAlign: TextAlign.center)),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: auth.bootstrap, child: const Text('Try again')),
              ],
            ]),
          ),
        );
    }
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'account_model.dart';
import 'add_transaction_page.dart';
import 'admin_dashboard_page.dart';
import 'app_settings_page.dart';
import 'category_page.dart';
import 'chart_page.dart';
import 'database_helper.dart';
import 'edit_transaction_page.dart';
import 'firebase_options.dart';
import 'home_page.dart';
import 'login_page.dart';
import 'profile_info_page.dart';
import 'profile_page.dart';
import 'transaction_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const HematKuApp());
}

class HematKuApp extends StatefulWidget {
  const HematKuApp({super.key});

  @override
  State<HematKuApp> createState() => _HematKuAppState();
}

class _HematKuAppState extends State<HematKuApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  AccountModel? _account;
  Object? _startupError;
  bool _isCheckingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (!mounted) return;

    setState(() {
      _isCheckingSession = true;
      _startupError = null;
    });

    try {
      final account = await DatabaseHelper.instance.getActiveAccount();

      if (!mounted) return;

      setState(() {
        _account = account;
        _isCheckingSession = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _startupError = error.toString().replaceFirst('Bad state: ', '');
        _isCheckingSession = false;
      });
    }
  }

  void _onAuthenticated(AccountModel account) {
    if (!mounted) return;

    setState(() {
      _account = account;
      _startupError = null;
    });
  }

  void _onAuthenticatedFromLoginRoute(AccountModel account) {
    _onAuthenticated(account);

    _navigatorKey.currentState?.pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _onAccountUpdated(AccountModel account) {
    if (!mounted) return;

    setState(() {
      _account = account;
    });
  }

  Future<void> _onSignOut() async {
    try {
      await DatabaseHelper.instance.logout();

      if (!mounted) return;

      setState(() {
        _account = null;
      });

      _navigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(_navigatorKey.currentContext!).showSnackBar(
        SnackBar(content: Text('Gagal keluar dari akun: $error')),
      );
    }
  }

  Widget _startupScreen() {
    if (_isCheckingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_startupError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                const Text(
                  'Data akun gagal dimuat.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(_startupError.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _restoreSession,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final account = _account;
    if (account == null) {
      return LoginPage(onAuthenticated: _onAuthenticatedFromLoginRoute);
    }

    if (account.isAdmin) {
      return AdminDashboardPage(
        account: account,
        onAccountUpdated: _onAccountUpdated,
        onSignOut: _onSignOut,
      );
    }

    return const HomePage();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'HematKu',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF245B4A)),
        scaffoldBackgroundColor: const Color(0xFFF7F8F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF245B4A),
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: _startupScreen(),
      routes: {
        '/transaction': (context) => const TransactionPage(),
        '/chart': (context) => const ChartPage(),
        '/add-transaction': (context) => const AddTransactionPage(),
        '/category': (context) => const CategoryPage(),
        '/edit-transaction': (context) => const EditTransactionPage(),
        '/profile': (context) {
          final account = _account;

          if (account == null) {
            return LoginPage(onAuthenticated: _onAuthenticatedFromLoginRoute);
          }

          return ProfilePage(
            account: account,
            onAccountUpdated: _onAccountUpdated,
          );
        },
        '/profile-info': (context) {
          final account = _account;

          if (account == null) {
            return LoginPage(onAuthenticated: _onAuthenticatedFromLoginRoute);
          }

          return ProfileInfoPage(account: account);
        },
        '/settings': (context) {
          final account = _account;

          if (account == null) {
            return LoginPage(onAuthenticated: _onAuthenticatedFromLoginRoute);
          }

          return AppSettingsPage(
            account: account,
            onAccountUpdated: _onAccountUpdated,
            onSignOut: _onSignOut,
          );
        },
        '/login': (context) =>
            LoginPage(onAuthenticated: _onAuthenticatedFromLoginRoute),
      },
    );
  }
}

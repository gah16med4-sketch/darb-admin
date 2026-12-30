
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/admin_login_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/merchant_orders_screen.dart';
import 'screens/set_password_screen.dart';

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

class DarbAdminApp extends StatefulWidget {
  const DarbAdminApp({super.key});

  @override
  State<DarbAdminApp> createState() => _DarbAdminAppState();
}

class _DarbAdminAppState extends State<DarbAdminApp> {
  StreamSubscription<AuthState>? authSubscription;

  bool passwordRecovery = false;

  @override
  void initState() {
    super.initState();

    authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          if (!mounted) return;

          setState(() {
            passwordRecovery = true;
          });

          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const SetPasswordScreen(),
            ),
            (route) => false,
          );
        }
      },
      onError: (error) {
        debugPrint('Auth state error: $error');
      },
    );
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    super.dispose();
  }

  Future<Widget> getStartScreen() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      return const AdminLoginScreen();
    }

    try {
      final profile = await client
          .from('profiles')
          .select('role, store_id')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        await client.auth.signOut();
        return const AdminLoginScreen();
      }

      final role = profile['role']?.toString();

      if (role == 'admin') {
        return const AdminDashboardScreen();
      }

      if (role == 'merchant' && profile['store_id'] != null) {
        return const MerchantOrdersScreen();
      }

      await client.auth.signOut();
      return const AdminLoginScreen();
    } catch (e) {
      debugPrint('Start screen error: $e');
      return const AdminLoginScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'درب الإدارة',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange,
        ),
        useMaterial3: true,
      ),
      home: passwordRecovery
          ? const SetPasswordScreen()
          : FutureBuilder<Widget>(
              future: getStartScreen(),
              builder: (context, snapshot) {
                if (snapshot.connectionState !=
                    ConnectionState.done) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError || !snapshot.hasData) {
                  return const AdminLoginScreen();
                }

                return snapshot.data!;
              },
            ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mahguiafcsmrqtsxrdwl.supabase.co',
    anonKey: 'sb_publishable_LHlfSznZ_ROZ0fxx1F0-Zg_OBXbh5DU',
    authOptions: const FlutterAuthClientOptions(
      detectSessionInUri: true,
    ),
  );

  runApp(const DarbAdminApp());
}

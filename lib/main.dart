
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/admin_login_screen.dart';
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
          : const AdminLoginScreen(),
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
